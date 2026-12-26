pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        maven {
            url = uri("@MAVEN@")
            content { includeGroup("com.pagaconquickpay") }
        }
    }
}
rootProject.name = "tienda"
include(":app")
