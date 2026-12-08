plugins {
    id("com.android.application")
    id("com.google.gms.google-services") // 👈 IMPORTANTE PARA FIREBASE
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.ecomove_proyecto"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.ecomove_proyecto"
        minSdk = flutter.minSdkVersion // 👈 NECESARIO PARA FIREBASE Y MAPAS
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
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
