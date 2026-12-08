import java.util.Properties

plugins {
    id("com.android.application")
    // O plugin do Flutter vem depois dos plugins do Android e do Kotlin.
    id("dev.flutter.flutter-gradle-plugin")
}

// Chave de assinatura: android/key.properties (fora do git) ou variáveis do CI.
val chave = Properties().apply {
    val arquivo = rootProject.file("key.properties")
    if (arquivo.exists()) arquivo.inputStream().use { load(it) }
}
// Vazio conta como ausente: no CI, segredo não cadastrado chega como "" (e ID vazio do AdMob fecha o app).
fun segredo(nome: String): String? = (chave.getProperty(nome) ?: System.getenv(nome))?.takeIf { it.isNotBlank() }

android {
    namespace = "com.agsterr.batalhanaval"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.agsterr.batalhanaval"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // O CI troca o versionCode a cada execução (--build-number): a Play só aceita número maior que o anterior.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // ID do app no AdMob. Sem a variável, usa o ID de teste do Google.
        manifestPlaceholders["admobAppId"] =
            segredo("ADMOB_APP_ID") ?: "ca-app-pub-3940256099942544~3347511713"
    }

    signingConfigs {
        create("release") {
            segredo("ANDROID_KEYSTORE_PATH")?.let { storeFile = file(it) }
            storePassword = segredo("ANDROID_KEYSTORE_PASSWORD")
            keyAlias = segredo("ANDROID_KEY_ALIAS")
            keyPassword = segredo("ANDROID_KEY_PASSWORD")
        }
    }

    buildTypes {
        release {
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            // Sem chave configurada, assina com a de debug (só para testar no aparelho; a Play recusa).
            signingConfig = if (segredo("ANDROID_KEYSTORE_PATH") != null) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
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
