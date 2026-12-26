plugins {
    id("com.android.library")
    `maven-publish`
}

group = "com.pagaconquickpay"
version = providers.gradleProperty("quickpayVersion").getOrElse("0.1.0")

android {
    namespace = "com.pagaconquickpay.checkout"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
        consumerProguardFiles("consumer-rules.pro")
        // Sin esto AGP 9 le exige a la app el compileSdk de este build (36); androidx.browser pide 34.
        aarMetadata { minCompileSdk = 34 }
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
    // Apps con Kotlin 2.0 o más nuevo: sin esto, el .aar sale con metadatos de la versión de Kotlin
    // de este build y una app con un Kotlin anterior no compila contra él.
    coreLibrariesVersion = "2.0.21"
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
        languageVersion = org.jetbrains.kotlin.gradle.dsl.KotlinVersion.KOTLIN_2_0
        apiVersion = org.jetbrains.kotlin.gradle.dsl.KotlinVersion.KOTLIN_2_0
    }
}

dependencies {
    implementation("androidx.browser:browser:1.8.0")
    // api: PagarConQuickPay extiende ActivityResultContract, así que la app la necesita para compilar.
    api("androidx.activity:activity:1.9.0")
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
            pom {
                name = "QuickPay Checkout"
                description = "Abre la página de pago de QuickPay en Custom Tabs y devuelve cómo terminó."
                url = "https://github.com/pagaconquickpay/quickpay-sdk-movil"
                licenses { license { name = "MIT"; url = "https://opensource.org/license/mit" } }
            }
        }
    }
    // El CI publica aquí y sube la carpeta a la rama `maven` del repositorio (ver .github/workflows).
    repositories {
        maven {
            name = "carpeta"
            url = uri(providers.gradleProperty("quickpayMaven").getOrElse(layout.buildDirectory.dir("maven").get().asFile.path))
        }
    }
}
