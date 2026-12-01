plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.mithan.mithan"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.mithan.mithan"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // One fixed release key for every build, so updates install over the old app.
    // The keystore is injected by CI (secrets); a release build without it fails on purpose.
    val ksPath: String? = System.getenv("SADAQA_KS_PATH")
    signingConfigs {
        if (ksPath != null) {
            create("sadaqa") {
                storeFile = file(ksPath)
                storePassword = System.getenv("SADAQA_KS_PASS")
                keyAlias = "sadaqa"
                keyPassword = System.getenv("SADAQA_KS_PASS")
            }
        }
    }

    buildTypes {
        release {
            if (ksPath != null) {
                signingConfig = signingConfigs.getByName("sadaqa")
            } else if (System.getenv("CI") != null) {
                throw GradleException("Release signing key missing: refusing to sign with a debug key")
            } else {
                signingConfig = signingConfigs.getByName("debug")
            }
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
