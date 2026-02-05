buildscript {
    // ★ ここでKotlinのバージョンを定義します (1.9.24以上推奨)
    val kotlin_version by extra("1.9.24")
    
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        // Android Gradle Pluginのバージョン
        // ※もしエラーが出る場合は、この数字(8.3.0)を元の設定に合わせて調整が必要な場合があります
        classpath("com.android.tools.build:gradle:8.7.0")
        
        // Kotlin Gradle Plugin (これが重要です)
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlin_version")
    }
}

// --- 以下は元のコードと同じです ---

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}