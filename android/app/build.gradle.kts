import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
val releaseSigningPropertyNames =
    listOf("storePassword", "keyPassword", "keyAlias", "storeFile")
val missingReleaseSigningPropertyNames =
    releaseSigningPropertyNames.filter { name ->
        keystoreProperties.getProperty(name).isNullOrBlank()
    }
val hasReleaseSigningConfig =
    keystorePropertiesFile.exists() &&
        missingReleaseSigningPropertyNames.isEmpty()

fun requireReleaseSigningConfig() {
    if (!keystorePropertiesFile.exists()) {
        throw GradleException(
            "Release signing requires android/key.properties. Create it with storePassword, keyPassword, keyAlias, and storeFile.",
        )
    }
    if (missingReleaseSigningPropertyNames.isNotEmpty()) {
        throw GradleException(
            "android/key.properties is missing required release signing entries: ${missingReleaseSigningPropertyNames.joinToString(", ")}.",
        )
    }
}

android {
    namespace = "com.zapasuto.oneminute"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.zapasuto.oneminute"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        multiDexEnabled = true
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigningConfig) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            if (hasReleaseSigningConfig) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

tasks.configureEach {
    val isReleaseSigningTask =
        name == "assembleRelease" ||
            name == "bundleRelease" ||
            name == "packageReleaseBundle" ||
            name == "signReleaseBundle" ||
            (name.startsWith("validateSigning") && name.endsWith("Release"))

    if (isReleaseSigningTask) {
        doFirst {
            requireReleaseSigningConfig()
        }
    }
}
