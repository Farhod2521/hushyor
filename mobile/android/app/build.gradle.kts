plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "uz.hushyor.hushyor"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "uz.hushyor.hushyor"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "app"
    productFlavors {
        create("parent") {
            dimension = "app"
            applicationId = "uz.hushyor.app"
        }
    }

    buildTypes {
        release {
            // TODO: release imzo konfiguratsiyasi M7'da qo'shiladi
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Farzand qurilmasida fonda sinxronlash (HUSHYOR.md §11.2 work/).
    implementation("androidx.work:work-runtime-ktx:2.10.1")
    // Farzand joylashuvi (HUSHYOR.md §11.7).
    implementation("com.google.android.gms:play-services-location:21.3.0")
    testImplementation("junit:junit:4.13.2")
    // Android'dagi org.json unit testda bo'sh stub: haqiqiysi kerak.
    testImplementation("org.json:json:20240303")
}
