import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

/*
 * Release signing için key.properties dosyası
 * Konum: android/key.properties
 */
val signingProperties = Properties()
val signingPropertiesFile = rootProject.file("key.properties")

if (signingPropertiesFile.exists()) {
    FileInputStream(signingPropertiesFile).use {
        signingProperties.load(it)
    }
}

android {
    namespace = "com.karaosman.bibliotheca"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    signingConfigs {
        create("release") {

            val storeFilePath = signingProperties.getProperty("storeFile")

            if (storeFilePath != null) {
                storeFile = rootProject.file(storeFilePath)
            }

            storePassword = signingProperties.getProperty("storePassword")
            keyAlias = signingProperties.getProperty("keyAlias")
            keyPassword = signingProperties.getProperty("keyPassword")
        }
    }

    defaultConfig {
        applicationId = "com.karaosman.bibliotheca"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // TEST / DEBUG ADMOB APP ID
        manifestPlaceholders["ADMOB_APP_ID_PLACEHOLDER"] =
            "ca-app-pub-3940256099942544~3347511713"
    }

    buildTypes {
        release {
            // GERÇEK ADMOB APP ID
            manifestPlaceholders["ADMOB_APP_ID_PLACEHOLDER"] =
                "ca-app-pub-6890807918605748~8569616543"

            signingConfig = signingConfigs.getByName("release")

            isMinifyEnabled = true

            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

flutter {
    source = "../.."
}
