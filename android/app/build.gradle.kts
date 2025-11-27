import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

val signingProperties = Properties()
val signingPropertiesFile = project.rootProject.file("key.properties")
if (signingPropertiesFile.exists()) {
    FileInputStream(signingPropertiesFile).use { signingProperties.load(it) }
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
            storeFile = signingPropertiesFile.exists()
                .let { if (it) file(signingProperties.getProperty("storeFile")) else null }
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

        // DEBUG İÇİN TEST APP ID (Google Default)
        manifestPlaceholders["ADMOB_APP_ID_PLACEHOLDER"] = "ca-app-pub-3940256099942544~3347511713"
    }

    buildTypes {
        release {
            // RELEASE İÇİN SİZİN GERÇEK APP ID'NİZ
            manifestPlaceholders["ADMOB_APP_ID_PLACEHOLDER"] = "ca-app-pub-6890807918605748~8569616543"

            signingConfig = signingConfigs.getByName("release")
        }
    }
}

flutter {
    source = "../.."
}
