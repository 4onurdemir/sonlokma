import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release imzası: android/key.properties (git'e girmez) → storeFile, storePassword, keyPassword, keyAlias.
// Dosya yoksa derleme kırılmaz; release debug anahtarıyla imzalanır (YAYINLANMAZ: güncelleme zinciri imzaya bağlı).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use(keystoreProperties::load)
} else {
    logger.warn("UYARI: android/key.properties yok; release derlemesi DEBUG anahtarıyla imzalanacak, yayınlama.")
}

android {
    namespace = "dev.onurdemir.gunsonu"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // DEĞİŞMEZ: uygulama içi güncelleme aynı applicationId + aynı imza anahtarı ister.
        applicationId = "dev.onurdemir.gunsonu"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Düz HTTP release'de KAPALI. Yalnız yerel deneme için açıkça istenirse açılır: ALLOW_HTTP=1 flutter build apk ...
        manifestPlaceholders["usesCleartextTraffic"] = (System.getenv("ALLOW_HTTP") == "1").toString()
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        debug {
            // Yerel backend'e (http://10.0.2.2:8000, LAN IP) düz HTTP ile bağlanabilmek için.
            manifestPlaceholders["usesCleartextTraffic"] = "true"
        }
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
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
