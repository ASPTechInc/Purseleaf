// SPDX-FileCopyrightText: 2026-2027 ASPTechnologies Incorporation
// SPDX-License-Identifier: MIT

import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing details, kept out of Git. See android/app/keystore.properties.example.
val keystoreProperties = Properties().apply {
    val propertiesFile = file("keystore.properties")
    if (propertiesFile.exists()) {
        propertiesFile.inputStream().use { load(it) }
    }
}

// The one switch for the GitHub updater: flutter build apk --dart-define=GITHUB_UPDATES=true
// It is off by default, so F-Droid and other application stores get a build without the updater's code or
// permissions. Flutter passes its --dart-define values on as a list of Base64 strings.
val githubUpdates = (findProperty("dart-defines") as String?).orEmpty()
    .split(",")
    .filter { it.isNotEmpty() }
    .any { String(Base64.getDecoder().decode(it)) == "GITHUB_UPDATES=true" }

android {
    namespace = "com.asptech.purseleaf"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.asptech.purseleaf"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Both come from the version line in pubspec.yaml
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    sourceSets {
        getByName("main") {
            kotlin.directories.add("src/${if (githubUpdates) "githubUpdates" else "noUpdates"}/kotlin")
        }
        if (githubUpdates) {
            for (buildType in listOf("debug", "profile", "release")) {
                getByName(buildType).manifest.srcFile("src/githubUpdates/AndroidManifest.xml")
            }
        }
    }

    // Omit Google's encrypted dependency metadata blob, which F-Droid rejects
    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
    }

    signingConfigs {
        if (keystoreProperties.containsKey("storeFile")) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without a release keystore, sign with the debug key so the APK still installs
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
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
