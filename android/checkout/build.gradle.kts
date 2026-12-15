plugins {
    id("com.android.library")
    `maven-publish`
}

group = "com.pagaconquickpay"
version = "0.1.0"

android {
    namespace = "com.pagaconquickpay.checkout"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
        consumerProguardFiles("consumer-rules.pro")
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    publishing {
        singleVariant("release") { withSourcesJar() }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("androidx.browser:browser:1.8.0")
    implementation("androidx.activity:activity:1.9.0")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}

publishing {
    publications {
        register<MavenPublication>("release") {
            groupId = "com.pagaconquickpay"
            artifactId = "checkout"
            version = project.version.toString()
            afterEvaluate { from(components["release"]) }
        }
    }
}
