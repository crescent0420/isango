import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing key (Step 7). android/key.properties and the .jks file are
// never committed: CI writes them from GitHub secrets just before building.
// Without them (on a developer's computer) release builds use the debug key.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "ur.ac.rw.isango.isango_app"
    // flutter_local_notifications needs Android API 37 to compile against.
    // This only changes which APIs the code can see; targetSdk (behaviour)
    // and minSdk (which phones can install it) stay Flutter's defaults.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Needed by flutter_local_notifications (scheduled reminders) to
        // use newer Java date APIs on older Android versions.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // The app's permanent id on phones and in Firebase. It uses the
        // developer's own GitHub name, not ur.ac.rw (which the university owns).
        applicationId = "io.github.crescent0420.isango"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    // A release build normally runs "lint vital" checks on every plugin too.
    // That step crashes inside Android's lint tool on firebase_core
    // (NoSuchMethodError in lint's Java parser: a tool bug, not our code),
    // which stopped the v1.0.0 APK build. Debug builds never run it.
    // `flutter analyze` and the tests still check our own code in CI.
    lint {
        checkReleaseBuilds = false
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
