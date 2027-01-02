plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeystore = file("release.jks")
val releaseStorePassword = providers.environmentVariable("LUMENPASS_ANDROID_STORE_PASSWORD").orNull
val releaseKeyAlias = providers.environmentVariable("LUMENPASS_ANDROID_KEY_ALIAS").orElse("upload").get()
val releaseKeyPassword = providers.environmentVariable("LUMENPASS_ANDROID_KEY_PASSWORD").orNull
val hasReleaseSigning = releaseKeystore.exists() &&
    !releaseStorePassword.isNullOrBlank() &&
    !releaseKeyPassword.isNullOrBlank()

android {
    namespace = "com.tranit.lumenpass.android"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = releaseKeystore
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    defaultConfig {
        applicationId = "com.tranit.lumenpass.android"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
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

dependencies {
    implementation("androidx.security:security-crypto:1.1.0-alpha06")
    implementation("androidx.autofill:autofill:1.1.0")

    // Force a newer espresso-core (>= 3.6) so its manifest no longer shares the
    // `androidx.test.espresso` namespace with espresso-idling-resource, which
    // breaks the debug manifest merger under AGP 8+.
    debugImplementation("androidx.test.espresso:espresso-core:3.6.1")
}
