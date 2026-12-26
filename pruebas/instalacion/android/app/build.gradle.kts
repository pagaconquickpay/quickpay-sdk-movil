plugins {
    id("com.android.application") version "@AGP@"
    //KOTLIN id("org.jetbrains.kotlin.android") version "@KOTLIN@"
}

android {
    namespace = "com.ejemplo.tienda"
    compileSdk = 35
    defaultConfig {
        applicationId = "com.ejemplo.tienda"
        minSdk = 24
        targetSdk = 35
        manifestPlaceholders["quickpayEsquema"] = "quickpayprueba"
    }
    buildTypes {
        // Con R8, como sale una app a la tienda.
        release {
            isMinifyEnabled = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
            signingConfig = signingConfigs.getByName("debug")
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

dependencies {
    implementation("com.pagaconquickpay:checkout:@VERSION@")
}
