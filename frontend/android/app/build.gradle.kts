import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Lê o --dart-define=API_URL=... que o Flutter repassa ao Gradle (em base64).
val apiUrl: String =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.map { String(Base64.getDecoder().decode(it)) }
        ?.firstOrNull { it.startsWith("API_URL=") }
        ?.removePrefix("API_URL=")
        ?: ""

android {
    namespace = "com.example.frontend"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "br.com.academiaapp"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // HTTP sem criptografia só é liberado quando a API não é HTTPS
        // (emulador com 10.0.2.2 ou demo na rede local). Com HTTPS, fica bloqueado.
        manifestPlaceholders["usaHttp"] = (!apiUrl.startsWith("https://")).toString()
    }

    buildTypes {
        release {
            // Assinado com a chave de debug: suficiente para instalar o APK na banca.
            // Para publicar na Play Store seria preciso uma chave própria.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
