import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase is the last setup step: these two plugins switch on by themselves
// once you put google-services.json in android/app/.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}

// Values that differ per environment live in android/local.properties (never commit it):
//   admob.appId=ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY
//   meta.appId=1234567890 and meta.clientToken=abc123 (Meta for Developers > your app > Settings)
val localProps = Properties().apply {
    val f = rootProject.file("local.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
// Release signing: android/key.properties (see docs/03-RUN-AND-RELEASE.md)
val keyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "com.cliffhang.app"
    // permission_handler needs Android SDK 37 or newer to compile (this does not change which phones can install the app).
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // The package name can never change after the first Play Store release.
        applicationId = "com.cliffhang.app"
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Google's public TEST AdMob app id until the real one is set in local.properties.
        manifestPlaceholders["admobAppId"] =
            localProps.getProperty("admob.appId") ?: "ca-app-pub-3940256099942544~3347511713"
        // Meta (Facebook) SDK for ad install tracking. Off until meta.appId is set.
        val metaAppId = localProps.getProperty("meta.appId") ?: ""
        manifestPlaceholders["metaAppId"] = if (metaAppId.isEmpty()) "0" else metaAppId
        manifestPlaceholders["metaClientToken"] = localProps.getProperty("meta.clientToken") ?: "0"
        manifestPlaceholders["metaEnabled"] = if (metaAppId.isEmpty()) "false" else "true"
    }

    signingConfigs {
        if (keyProps.getProperty("storeFile") != null) {
            create("release") {
                storeFile = file(keyProps.getProperty("storeFile"))
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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
