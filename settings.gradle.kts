pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        // sherpa-onnx Android/JVM artifacts are published through JitPack.
        maven { url = uri("https://jitpack.io") }
    }
}

rootProject.name = "Comunicador"
include(":app")
