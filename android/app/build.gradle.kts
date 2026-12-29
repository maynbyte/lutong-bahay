plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}
val signed = System.getenv("LUTONG_KEYSTORE") != null
android {
    namespace = "ph.maynbyte.lutongbahay"
    compileSdk = 35
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
    defaultConfig {
        applicationId = "ph.maynbyte.lutongbahay"
        minSdk = 24
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
    signingConfigs {
        if (signed) create("production") {
            storeFile = file(System.getenv("LUTONG_KEYSTORE"))
            storePassword = System.getenv("LUTONG_STORE_PASSWORD")
            keyAlias = System.getenv("LUTONG_ALIAS")
            keyPassword = System.getenv("LUTONG_KEY_PASSWORD")
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (signed) "production" else "debug")
        }
    }
}
flutter { source = "../.." }
