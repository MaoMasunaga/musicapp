import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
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
  bool _isLoading = false;
  bool _isFollowing = true; 
  StreamSubscription<Position>? _positionStreamSubscription;

  // --- 設定 ---
  // ⚠️ セキュリティのため、本番公開時はAPIキーを隠してください
  final String _googleApiKey = "AIzaSyDFEiWpqh_T8VOdJfAVb-K1_-iYHEGV3cI"; 
  final String _mapId = "YOUR_MAP_ID"; 
  final TextEditingController _searchController = TextEditingController();
  final Set<MarkerId> _searchMarkerIds = {};

  LatLng? _currentCenterLocation;
  CameraPosition? _initialCameraPosition;

  @override
  void initState() {
    super.initState();
    _setupInitialLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    mapController?.dispose();
    _positionStreamSubscription?.cancel();
    super.dispose();
  }

  // --- 1. 位置情報セットアップ・追跡 ---

  Future<void> _setupInitialLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high
    );

    setState(() {
      _currentCenterLocation = LatLng(position.latitude, position.longitude);
      _initialCameraPosition = CameraPosition(
        target: _currentCenterLocation!,
        zoom: 16.0,
      );
      _updateVisuals(position);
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
      _updateVisuals(position);
    });
  }

  void _updateVisuals(Position position) {
    if (!mounted) return;
    final LatLng currentLatLng = LatLng(position.latitude, position.longitude);

    setState(() {
      _currentCenterLocation = currentLatLng;

      _circles.clear();
      _circles.add(Circle(
        circleId: const CircleId("current_location_highlight"),
        center: currentLatLng,
        radius: 40,
        fillColor: Colors.blue.withOpacity(0.15),
        strokeColor: Colors.blueAccent.withOpacity(0.5),
        strokeWidth: 2,
      ));
    });

    if (_isFollowing && mapController != null) {
      mapController!.animateCamera(
        CameraUpdate.newLatLng(currentLatLng),
      );
    }
  }

  // --- 2. ルート案内ロジック ---

  Future<void> _launchNavigation(LatLng destination) async {
    final String googleMapUrl = 
        "google.navigation:q=${destination.latitude},${destination.longitude}&mode=w";
    final Uri uri = Uri.parse(googleMapUrl);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      final String webUrl = 
          "https://www.google.com/maps/dir/?api=1&destination=${destination.latitude},${destination.longitude}&travelmode=walking";
      await launchUrl(Uri.parse(webUrl), mode: LaunchMode.externalApplication);
    }
  }

  // --- 3. 検索ロジック (CORSプロキシ対応版) ---

  Future<void> _searchNearby(String keyword, BitmapDescriptor icon) async {
    if (keyword.isEmpty || _currentCenterLocation == null) return;

    setState(() {
      _isLoading = true;
      _markers.removeWhere((marker) => _searchMarkerIds.contains(marker.markerId));
      _searchMarkerIds.clear();
    });

    // 💡 CORS回避用プロキシURL
    const String proxyUrl = "https://cors-anywhere.herokuapp.com/";
    // 💡 Google APIのベースURL
    final String googleApiUrl = 'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
        '?location=${_currentCenterLocation!.latitude},${_currentCenterLocation!.longitude}'
        '&radius=1500' 
        '&keyword=$keyword'
        '&language=ja'
        '&key=$_googleApiKey';

    try {
      // プロキシ経由でリクエストを送信
      final response = await http.get(Uri.parse('$proxyUrl$googleApiUrl'));
      
      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List results = data['results'];

        if (results.isEmpty) {
          _showSnackBar('"$keyword" は付近に見つかりませんでした');
        } else {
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
                  snippet: 'タップで徒歩ルート案内を開始',
                  onTap: () => _launchNavigation(LatLng(lat, lng)),
                ),
                icon: icon,
              ),
            );
          }

          setState(() => _markers.addAll(newMarkers));
          _showSnackBar('${results.length}件のスポットを表示します');
        }
      } else {
        _showSnackBar('エラーが発生しました (${response.statusCode})');
        print('Error Response: ${response.body}');
      }
    } catch (e) {
      if (mounted) _showSnackBar('通信エラーが発生しました');
      print('Network Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 4. UIパーツ ---

  Future<void> _jumpToCurrentLocation() async {
    Position position = await Geolocator.getCurrentPosition();
    setState(() => _isFollowing = true);
    mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(position.latitude, position.longitude), 17.0),
    );
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2))
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_initialCameraPosition == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF29282D),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 20),
              Text('現在地を取得中...', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('周辺ナビマップ'),
        backgroundColor: const Color(0xFF29282D),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: '例: カフェ, ロッカー...',
                hintStyle: const TextStyle(color: Colors.grey),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                filled: true,
                fillColor: const Color(0xFF3E3D42),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                suffixIcon: _isLoading 
                  ? const SizedBox(width: 20, height: 20, child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)))
                  : IconButton(
                      icon: const Icon(Icons.send, color: Colors.blueAccent),
                      onPressed: () {
                        _searchNearby(_searchController.text, BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange));
                        FocusScope.of(context).unfocus();
                      },
                    ),
              ),
              onSubmitted: (val) => _searchNearby(val, BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange)),
            ),
          ),

          SizedBox(
            height: MediaQuery.of(context).size.height * 0.45,
            child: Stack(
              children: [
                GoogleMap(
                  onMapCreated: (controller) => mapController = controller,
                  initialCameraPosition: _initialCameraPosition!,
                  markers: _markers,
                  circles: _circles,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  cloudMapId: _mapId,
                  onCameraMoveStarted: () {
                    if (_isFollowing) {
                      setState(() => _isFollowing = false);
                    }
                  },
                ),
                if (_isFollowing)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.blueAccent.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.gps_fixed, color: Colors.white, size: 14),
                          SizedBox(width: 4),
                          Text('追従中', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              children: [
                _buildListTile(
                  '現在地にズーム ＆ 追従再開', 
                  Icons.my_location, 
                  _jumpToCurrentLocation,
                  iconColor: _isFollowing ? Colors.blueAccent : Colors.grey[400],
                ),
                const Divider(color: Colors.white10, height: 1),
                _buildListTile(
                  '周辺のライブ会場', 
                  Icons.music_note, 
                  () => _searchNearby('ライブハウス', BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueMagenta))
                ),
                const Divider(color: Colors.white10, height: 1),
                _buildListTile(
                  '周辺のコインロッカー', 
                  Icons.lock, 
                  () => _searchNearby('コインロッカー', BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow))
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListTile(String title, IconData icon, VoidCallback? onTap, {Color? iconColor}) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? Colors.grey[400]),
      title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 15)),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }
}