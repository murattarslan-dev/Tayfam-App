import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Push (FCM; istemci ADR-0019 §5): Firebase yapılandırması
    // google-services.json'dan.
    id("com.google.gms.google-services")
}

// Firebase yapılandırması repodadır (istemci ADR-0019 §5; değerler public,
// kesin kural 6). Yoksa derleme anlaşılır bir hatayla durur.
check(file("google-services.json").isFile) {
    "android/app/google-services.json yok. Firebase konsolundaki " +
        "com.murattarslan.tayfam Android uygulamasının dosyası repoya " +
        "konmalı (istemci ADR-0019 §5)."
}

// Geliştirme imzası (ADR-0012 §6): Google girişi uygulamanın imza parmak
// izine bağlıdır. CI, GitHub secret'ları varken sabit geliştirme anahtarını
// geçici bir dosyaya açar ve TAYFAM_DEV_KEYSTORE ile yolunu verir; parola ve
// takma ad da ortam değişkenleridir. Anahtar ve parolalar repoya girmez
// (CLAUDE.md kesin kural 6). Değişken yoksa (yerel derleme, fork PR'ı)
// Flutter'ın varsayılan debug anahtarı kullanılır. Bu yalnızca debug
// derlemesi içindir; sürüm imzası aşağıda.
val gelistirmeAnahtari: File? =
    System.getenv("TAYFAM_DEV_KEYSTORE")
        ?.takeIf { it.isNotBlank() }
        ?.let { File(it) }
        ?.takeIf { it.isFile }

// Sürüm (mağaza) imzası (#13, ADR-0018 §10): Play App Signing kullanılır;
// sürüm derlemesi yalnızca yükleme anahtarıyla (upload key) imzalanır.
// Kaynak sırası:
//   1. Ortam değişkenleri (CI, play-dahili.yml): TAYFAM_UPLOAD_KEYSTORE (anahtar
//      dosyasının yolu), TAYFAM_UPLOAD_KEYSTORE_PASSWORD,
//      TAYFAM_UPLOAD_KEY_ALIAS, TAYFAM_UPLOAD_KEY_PASSWORD.
//   2. android/key.properties (yerel; .gitignore'da): storeFile,
//      storePassword, keyAlias, keyPassword. Göreli storeFile android/app'e
//      göredir; mutlak yol önerilir.
// İkisi de yoksa ya da eksikse sürüm görevleri (assembleRelease,
// bundleRelease) anlaşılır bir hatayla durur; debug anahtarına asla
// düşülmez. Debug derlemesi bundan etkilenmez. Parolalar hiçbir mesaja
// yazılmaz.
val yuklemeAlanlari = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")

fun ortamDegeri(ad: String): String? = System.getenv(ad)?.takeIf { it.isNotBlank() }

val keyPropertiesDosyasi: File = rootProject.file("key.properties")

val yuklemeKaynagi: String? =
    when {
        ortamDegeri("TAYFAM_UPLOAD_KEYSTORE") != null -> "TAYFAM_UPLOAD_* ortam değişkenleri"
        keyPropertiesDosyasi.isFile -> "android/key.properties"
        else -> null
    }

val yuklemeImzasi: Map<String, String?> =
    when {
        ortamDegeri("TAYFAM_UPLOAD_KEYSTORE") != null ->
            mapOf(
                "storeFile" to ortamDegeri("TAYFAM_UPLOAD_KEYSTORE"),
                "storePassword" to ortamDegeri("TAYFAM_UPLOAD_KEYSTORE_PASSWORD"),
                "keyAlias" to ortamDegeri("TAYFAM_UPLOAD_KEY_ALIAS"),
                "keyPassword" to ortamDegeri("TAYFAM_UPLOAD_KEY_PASSWORD"),
            )
        keyPropertiesDosyasi.isFile -> {
            val ozellikler = Properties()
            keyPropertiesDosyasi.inputStream().use { ozellikler.load(it) }
            yuklemeAlanlari.associateWith { ad ->
                ozellikler.getProperty(ad)?.takeIf { it.isNotBlank() }
            }
        }
        else -> emptyMap()
    }

val yuklemeImzasiHatasi: String? =
    run {
        val kaynak =
            yuklemeKaynagi
                ?: return@run "Sürüm imzası yok: yükleme anahtarı ne " +
                    "TAYFAM_UPLOAD_* ortam değişkenlerinde ne android/key.properties " +
                    "dosyasında. Sürüm derlemesi debug anahtarıyla imzalanmaz (#13). " +
                    "Geliştirme için debug derlemesini kullan (flutter build apk --debug)."
        val eksikler = yuklemeAlanlari.filter { yuklemeImzasi[it] == null }
        if (eksikler.isNotEmpty()) {
            return@run "Sürüm imzası eksik ($kaynak): ${eksikler.joinToString()} boş."
        }
        if (!file(yuklemeImzasi.getValue("storeFile")!!).isFile) {
            return@run "Sürüm imza anahtarı dosyası bulunamadı ($kaynak, storeFile)."
        }
        null
    }

// AdMob uygulama kimliği (istemci ADR-0037 §6). Google'ın test kimliği
// (developers.google.com/admob/android/quick-start) ortam değişkeni
// yokken kullanılır; test reklamları gelir, hesaba sayılmaz.
val admobTestUygulamaKimligi = "ca-app-pub-3940256099942544~3347511713"
val admobUygulamaKimligi: String =
    (ortamDegeri("TAYFAM_ADMOB_APP_ID_ANDROID")?.trim() ?: admobTestUygulamaKimligi).also {
        check(Regex("^ca-app-pub-[0-9]{16}~[0-9]{10}$").matches(it)) {
            "TAYFAM_ADMOB_APP_ID_ANDROID ca-app-pub-<16 hane>~<10 hane> biçiminde değil."
        }
    }

// Sürüm imzası yoksa sürüm görevleri, derleme başlamadan durur.
val surumGorevleri = setOf("assembleRelease", "bundleRelease", "packageRelease", "signReleaseBundle")
gradle.taskGraph.whenReady {
    val hata = yuklemeImzasiHatasi ?: return@whenReady
    if (allTasks.any { it.project.path == ":app" && it.name in surumGorevleri }) {
        throw GradleException(hata)
    }
}

android {
    namespace = "com.murattarslan.tayfam"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // libsignal-android java.time kullanır ve tüketicide çekirdek
        // kütüphane desugaring'i ister (ADR-0010).
        isCoreLibraryDesugaringEnabled = true
    }

    packaging {
        // libsignal-android, masaüstü JVM paketini (libsignal-client) API
        // bağımlılığı olarak getirir; onun jar'ındaki masaüstü yerel
        // kütüphaneleri (Linux .so, macOS .dylib, Windows .dll) APK'ya
        // girmez. Android yerel kodu AAR'ın jni/ klasöründen gelir.
        resources {
            excludes += setOf(
                "libsignal_jni*.so",
                "**/*.dylib",
                "**/*.dll",
            )
        }
        // libsignal'in yalnızca kendi testleri için olan yerel kütüphanesi.
        jniLibs {
            excludes += setOf("**/libsignal_jni_testing.so")
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.murattarslan.tayfam"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Android 8.0 (API 26): firebase_messaging 17 / Firebase BoM 35
        // en az 24 ister; platform sahibi kararı, 2026-11-17 (istemci
        // ADR-0019 Notlar).
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // AdMob uygulama kimliği (istemci ADR-0037 §6) manifestteki
        // ${admobUygulamaKimligi} yerine yazılır. Kaynak:
        // TAYFAM_ADMOB_APP_ID_ANDROID ortam değişkeni (yayın iş akışında
        // GitHub değişkeni; public değer, secret değil). Tanımlı değilse
        // Google'ın test uygulama kimliği. Biçimi bozuksa derleme durur.
        manifestPlaceholders["admobUygulamaKimligi"] = admobUygulamaKimligi

        // Yalnızca gerçek cihazların ve emülatörün ABI'leri (ADR-0010):
        // libsignal-android 32 bit x86 kütüphanesini de getirir; Flutter
        // x86'yı zaten desteklemez. Mağaza .aab'ı ayrıca ABI'ye göre bölünür.
        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a", "x86_64")
        }
    }

    signingConfigs {
        if (gelistirmeAnahtari != null) {
            create("gelistirme") {
                storeFile = gelistirmeAnahtari
                storePassword = System.getenv("TAYFAM_DEV_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("TAYFAM_DEV_KEY_ALIAS")
                keyPassword = System.getenv("TAYFAM_DEV_KEY_PASSWORD")
            }
        }
        if (yuklemeImzasiHatasi == null) {
            create("yukleme") {
                storeFile = file(yuklemeImzasi.getValue("storeFile")!!)
                storePassword = yuklemeImzasi.getValue("storePassword")
                keyAlias = yuklemeImzasi.getValue("keyAlias")
                keyPassword = yuklemeImzasi.getValue("keyPassword")
            }
        }
    }

    buildTypes {
        debug {
            if (gelistirmeAnahtari != null) {
                signingConfig = signingConfigs.getByName("gelistirme")
            }
        }
        release {
            // Yalnızca yükleme anahtarı; yoksa imza yapılandırması verilmez
            // ve sürüm görevleri yukarıdaki denetimle durur (#13).
            if (yuklemeImzasiHatasi == null) {
                signingConfig = signingConfigs.getByName("yukleme")
            }
            // Uygulamanın R8 kuralları (Room/WorkManager kurucusu; 0.7.0
            // açılış çökmesi). Flutter eklentisi de aynı dosyayı ekler;
            // burada açıkça yazıldı ki kaldırılması fark edilsin.
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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

// JVM birim testleri (android/app/src/test): başarısız testin ayrıntısı CI
// log'unda görünsün. Testler gerçek anahtar ya da kullanıcı verisi içermez.
tasks.withType<Test>().configureEach {
    testLogging {
        events("passed", "skipped", "failed")
        exceptionFormat = org.gradle.api.tasks.testing.logging.TestExceptionFormat.FULL
    }
}

dependencies {
    // Signal protokolü (ADR-0010, güncelleme 2026-11-11). Sürüm Signal
    // Android uygulamasının kullandığıyla aynıdır; yükseltme inceleme + PR
    // ile yapılır, SHA-256 gradle/verification-metadata.xml'de güncellenir.
    implementation("org.signal:libsignal-android:0.106.1")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")

    // Uygulama bütünlüğü (istemci ADR-0023; Tayfam-Api ADR-0022): Google'ın
    // resmi Play Integrity kütüphanesi (Google Maven), standard request.
    // Sürüm tam sabit; yükseltme inceleme + PR ile.
    implementation("com.google.android.play:integrity:1.6.0")

    // JVM birim testleri gerçek libsignal ile: masaüstü paketi linux-x86_64
    // yerel kodunu içerir (aynı sürüm).
    testImplementation("org.signal:libsignal-client:0.106.1")
    testImplementation("junit:junit:4.13.2")
}
