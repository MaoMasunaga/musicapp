import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'dart:convert';
import 'dart:async';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // --- 状態管理 ---
  GoogleMapController? mapController;
  final Set<Marker> _markers = {};
  final Set<Circle> _circles = {};
  final Set<Polyline> _polylines = {};

  bool _isLoading = false;
  // 追従モード（現在地を追いかけるか）
  bool _isFollowingUser = true; 
  StreamSubscription<Position>? _positionStreamSubscription;

  // --- 設定 ---
  final String _googleApiKey = "AIzaSyBWPZW65R6zLASAvWpW5ZpNdQw7HSSmXts";
  final String _mapId = "YOUR_MAP_ID";
  final String _androidSha1 = "19:A3:94:20:3F:1E:A8:78:13:E0:C6:FB:2C:BD:5D:14:6E:8F:A0:61";

  // 入力コントローラー
  final TextEditingController _originController = TextEditingController(); // 出発地
  final TextEditingController _searchController = TextEditingController(); // 目的地

  // 座標データ
  LatLng? _currentGpsLocation; // 本当の現在地（青い丸）
  LatLng? _searchBaseLocation; // 検索・ルートの起点（デフォルトは現在地、指定があればその場所）
  String _currentOriginName = "現在地"; // 出発地の名前

  final Set<MarkerId> _searchMarkerIds = {};
  CameraPosition? _initialCameraPosition;

  @override
  void initState() {
    super.initState();
    _setupInitialLocation();
  }

  @override
  void dispose() {
    _originController.dispose();
    _searchController.dispose();
    mapController?.dispose();
    _positionStreamSubscription?.cancel();
    super.dispose();
  }

  // --- 1. 位置情報セットアップ ---

  Future<void> _setupInitialLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    setState(() {
      _currentGpsLocation = LatLng(position.latitude, position.longitude);
      // 最初は「検索起点」＝「現在地」にする
      _searchBaseLocation = _currentGpsLocation;
      
      _initialCameraPosition = CameraPosition(
        target: _currentGpsLocation!,
        zoom: 16.0,
      );
      _updateVisuals();
    });

    _startLocationTracking();
  }

  void _startLocationTracking() {
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 2,
    );

    _positionStreamSubscription = Geolocator.getPositionStream(locationSettings: locationSettings)
        .listen((Position position) {
      if (!mounted) return;
      setState(() {
        _currentGpsLocation = LatLng(position.latitude, position.longitude);
        
        // 出発地が「現在地」のままなら、起点を更新し続ける
        if (_originController.text.isEmpty) {
          _searchBaseLocation = _currentGpsLocation;
        }
        _updateVisuals();
      });

      if (_isFollowingUser && mapController != null && _originController.text.isEmpty) {
        mapController!.animateCamera(CameraUpdate.newLatLng(_currentGpsLocation!));
      }
    });
  }

  void _updateVisuals() {
    setState(() {
      _circles.clear();
      // 本当の現在地に青い丸を表示
      if (_currentGpsLocation != null) {
        _circles.add(Circle(
          circleId: const CircleId("current_location"),
          center: _currentGpsLocation!,
          radius: 40,
          fillColor: Colors.blue.withOpacity(0.15),
          strokeColor: Colors.blueAccent.withOpacity(0.5),
          strokeWidth: 2,
        ));
      }
    });
  }

  // --- 2. 場所の名前から座標を探す（ジオコーディング） ---
  // 出発地（例：東京駅）の座標を取得するために使います
  Future<LatLng?> _getCoordinatesFromAddress(String address) async {
    final String url = 'https://maps.googleapis.com/maps/api/place/textsearch/json'
        '?query=$address'
        '&language=ja'
        '&key=$_googleApiKey';

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          "X-Android-Package": "com.example.music_app",
          "X-Android-Cert": _androidSha1,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'].isNotEmpty) {
          final location = data['results'][0]['geometry']['location'];
          return LatLng(location['lat'], location['lng']);
        }
      }
    } catch (e) {
      print("Geocoding Error: $e");
    }
    return null;
  }

  // --- 3. 検索実行（出発地の解決 → 周辺検索） ---

  Future<void> _performSearch() async {
    // 目的地が空なら何もしない
    if (_searchController.text.isEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _markers.clear();
      _searchMarkerIds.clear();
      _polylines.clear();
      _isFollowingUser = false; // 検索したら追従モード解除
    });

    try {
      // 1. 出発地の解決
      // 入力があればその場所を検索、なければ現在地を使用
      if (_originController.text.isNotEmpty) {
        final originLatLng = await _getCoordinatesFromAddress(_originController.text);
        if (originLatLng != null) {
          _searchBaseLocation = originLatLng;
          _currentOriginName = _originController.text;
          
          // 出発地にピンを立てる（緑色）
          _markers.add(Marker(
            markerId: const MarkerId("custom_origin"),
            position: originLatLng,
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
            infoWindow: InfoWindow(title: "出発地: $_currentOriginName"),
          ));
        } else {
          _showSnackBar("出発地 '${_originController.text}' が見つかりませんでした");
          setState(() => _isLoading = false);
          return;
        }
      } else {
        // 入力が空なら現在地
        _searchBaseLocation = _currentGpsLocation;
        _currentOriginName = "現在地";
      }

      if (_searchBaseLocation == null) {
        _showSnackBar("位置情報が取得できません");
        return;
      }

      // 2. 周辺検索（目的地を探す）
      // 例：東京駅周辺で「東京ドーム」を探す
      await _searchNearby(_searchController.text);

    } catch (e) {
      _showSnackBar("エラーが発生しました");
    } finally {
      setState(() => _isLoading = false);
    }
  }


  // --- 4. 周辺検索ロジック（自動範囲拡大） ---

  Future<void> _searchNearby(String keyword) async {
    final List<int> searchRadii = [2000, 10000, 30000, 50000]; // 2km, 10km, 30km, 50km
    bool found = false;
    List results = [];

    for (final radius in searchRadii) {
      if (radius > 2000) _showSnackBar('${radius ~/ 1000}km圏内まで拡大中...');

      final String url = 'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
          '?location=${_searchBaseLocation!.latitude},${_searchBaseLocation!.longitude}'
          '&radius=$radius'
          '&keyword=$keyword'
          '&language=ja'
          '&key=$_googleApiKey';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          "X-Android-Package": "com.example.music_app",
          "X-Android-Cert": _androidSha1,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'].isNotEmpty) {
          results = data['results'];
          found = true;
          break;
        }
      }
      await Future.delayed(const Duration(milliseconds: 500));
    }

    if (!found) {
      _showSnackBar("'$keyword' は見つかりませんでした");
      return;
    }

    // マーカー設置
    final List<Marker> newMarkers = [];
    for (var i = 0; i < results.length && i < 15; i++) {
      final place = results[i];
      final lat = place['geometry']['location']['lat'];
      final lng = place['geometry']['location']['lng'];
      final markerId = MarkerId('search_result_$i');

      _searchMarkerIds.add(markerId);
      newMarkers.add(
        Marker(
          markerId: markerId,
          position: LatLng(lat, lng),
          infoWindow: InfoWindow(
            title: place['name'],
            snippet: '$_currentOriginName からのルートを表示',
            // ここでルート検索を実行
            onTap: () => _drawRoute(LatLng(lat, lng)),
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      );
    }

    setState(() {
      _markers.addAll(newMarkers);
    });

    // カメラを「出発地」と「見つかった最初の場所」が収まるように移動
    if (newMarkers.isNotEmpty) {
      final bounds = _boundsFromLatLngList([_searchBaseLocation!, newMarkers.first.position]);
      mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
    }

    _showSnackBar("'$_currentOriginName' 周辺で ${results.length}件 見つかりました");
  }


  // --- 5. ルート描画 ---

  Future<void> _drawRoute(LatLng destination) async {
    if (_searchBaseLocation == null) return;

    setState(() => _isLoading = true);

    try {
      PolylinePoints polylinePoints = PolylinePoints();
      
      PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(
        googleApiKey: _googleApiKey,
        request: PolylineRequest(
          // 起点を「_searchBaseLocation（指定した出発地）」にする
          origin: PointLatLng(_searchBaseLocation!.latitude, _searchBaseLocation!.longitude),
          destination: PointLatLng(destination.latitude, destination.longitude),
          mode: TravelMode.walking, // 徒歩モード（必要に応じて driving に変更可）
        ),
      );

      if (result.points.isNotEmpty) {
        List<LatLng> polylineCoordinates = result.points
            .map((point) => LatLng(point.latitude, point.longitude))
            .toList();

        setState(() {
          _polylines.clear();
          _polylines.add(Polyline(
            polylineId: const PolylineId("route"),
            color: Colors.blueAccent,
            points: polylineCoordinates,
            width: 5,
            jointType: JointType.round,
          ));
        });

        // 全体が見えるようにズーム
        final bounds = _boundsFromLatLngList([_searchBaseLocation!, destination]);
        mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
        
        _showSnackBar("$_currentOriginName からのルートを表示しました");
      } else {
        _showSnackBar("ルートが見つかりませんでした");
      }
    } catch (e) {
      print("Route Error: $e");
      _showSnackBar("ルート検索エラー");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  LatLngBounds _boundsFromLatLngList(List<LatLng> list) {
    double? x0, x1, y0, y1;
    for (LatLng latLng in list) {
      if (x0 == null) {
        x0 = x1 = latLng.latitude;
        y0 = y1 = latLng.longitude;
      } else {
        if (latLng.latitude > x1!) x1 = latLng.latitude;
        if (latLng.latitude < x0) x0 = latLng.latitude;
        if (latLng.longitude > y1!) y1 = latLng.longitude;
        if (latLng.longitude < y0!) y0 = latLng.longitude;
      }
    }
    return LatLngBounds(northeast: LatLng(x1!, y1!), southwest: LatLng(x0!, y0!));
  }

  // --- 6. UI ---

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2))
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_initialCameraPosition == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF29282D),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('ルート検索マップ'),
        backgroundColor: const Color(0xFF29282D),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // 検索エリア
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFF3E3D42),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                // 出発地 入力欄
                TextField(
                  controller: _originController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: '出発地（空欄なら現在地）',
                    labelStyle: const TextStyle(color: Colors.grey),
                    prefixIcon: const Icon(Icons.my_location, color: Colors.greenAccent),
                    fillColor: Colors.black12,
                    filled: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  ),
                ),
                const SizedBox(height: 10),
                // 目的地 入力欄
                TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: '目的地・キーワード',
                    labelStyle: const TextStyle(color: Colors.grey),
                    hintText: '例: 東京ドーム',
                    hintStyle: const TextStyle(color: Colors.white24),
                    prefixIcon: const Icon(Icons.flag, color: Colors.redAccent),
                    fillColor: Colors.black12,
                    filled: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    suffixIcon: _isLoading
                        ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                        : IconButton(
                            icon: const Icon(Icons.search, color: Colors.blueAccent),
                            onPressed: _performSearch,
                          ),
                  ),
                  onSubmitted: (_) => _performSearch(),
                ),
              ],
            ),
          ),

          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  onMapCreated: (controller) => mapController = controller,
                  initialCameraPosition: _initialCameraPosition!,
                  markers: _markers,
                  circles: _circles,
                  polylines: _polylines,
                  myLocationEnabled: true, // 現在地ボタンは消しているのでfalseでもいいが、位置精度向上のためtrue推奨
                  myLocationButtonEnabled: false,
                  onCameraMoveStarted: () {
                    // ユーザーが地図を動かしたら追従解除
                    if (_isFollowingUser) setState(() => _isFollowingUser = false);
                  },
                ),
                // 追従ボタン（現在地に戻る）
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: FloatingActionButton(
                    backgroundColor: _isFollowingUser ? Colors.blueAccent : Colors.white,
                    child: Icon(Icons.gps_fixed, color: _isFollowingUser ? Colors.white : Colors.black87),
                    onPressed: () async {
                      if (_currentGpsLocation != null) {
                        setState(() {
                          _isFollowingUser = true;
                          _originController.clear(); // 現在地に戻す＝出発地クリア
                          _searchBaseLocation = _currentGpsLocation;
                        });
                        mapController?.animateCamera(
                          CameraUpdate.newLatLngZoom(_currentGpsLocation!, 16),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}