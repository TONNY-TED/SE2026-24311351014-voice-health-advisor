pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.1.1" apply false
    id("org.jetbrains.kotlin.android") version "2.4.0" apply false
}

include(":app")

// pdfx pins its own AGP/Kotlin versions inside its buildscript. Force the
// versions this project already uses (and has cached) so Gradle never tries to
// download a second Android Gradle Plugin just for that plugin.
gradle.beforeProject {
    if (name == "pdfx") {
        buildscript.configurations.all {
            resolutionStrategy {
                force("com.android.tools.build:gradle:9.1.1")
                force("org.jetbrains.kotlin:kotlin-gradle-plugin:2.4.0")
            }
        }
        configurations.all {
            resolutionStrategy {
                force("org.jetbrains.kotlin:kotlin-stdlib:2.4.0")
            }
        }

        // pdfx pins compileSdk 35, but only SDK 36 is installed locally.
        // Run before AGP finalises the DSL and raise it to 36.
        afterEvaluate {
            val android = extensions.findByName("android")
            val setter = android?.javaClass?.methods?.firstOrNull {
                it.name == "compileSdk" &&
                    it.parameterTypes.size == 1 &&
                    it.parameterTypes[0] == Int::class.javaPrimitiveType
            }
            try {
                setter?.invoke(android, 36)
            } catch (_: Exception) {
                // Leave pdfx's own compileSdk if the override is not supported.
            }
        }
    }
}
