# ADR-0037: Native reklam kartları

- **Durum:** Önerildi
- **Tarih:** 2026-12-03
- **Karar veren:** Murat Arslan
- **İlgili:** [ADR-0001](0001-durum-yonetimi-riverpod.md), [ADR-0004](0004-tema-ve-bilesen-dili.md), [ADR-0006](0006-onbellek-ve-cevrimdisi-kuyruk.md), [ADR-0009](0009-test-ci-ve-ios.md), [ADR-0011](0011-yalnizca-mobil.md), [ADR-0019](0019-push-bildirimleri.md), [ADR-0034](0034-ios-surumu.md), [ADR-0035](0035-cift-dil-tr-en.md); proje dokümanı `tayfam/18-reklam.md` (platform sahibi, 2026-12-03); issue #394, #397 (G → T; bağlamda katalog adı)

## Bağlam

Platform sahibi 2026-12-03'te uygulamanın ücretsiz kalması için reklam
gösterilmesine karar verdi (`tayfam/18-reklam.md`). Ürün kararları:

- Kaynak Google AdMob, yalnızca **native** reklam; banner, geçiş ve
  ödüllü reklam yok.
- Reklam, tayfa ana sayfası ve etkinlik detayındaki kartlarla aynı tasarım
  dilinde özel bir kart olarak çizilir; görünür "Reklam" / "Ad" etiketi ve
  AdChoices taşır.
- İstek **kişiselleştirilmemiştir**; reklam kimliği ve izleme yok, iOS'ta
  App Tracking Transparency yok.
- İstekle yalnızca genel bağlam gider: etkinlik türünün ve tayfa ilgi
  alanlarının **katalogdaki adları** (`tr` ve `en` etiketleri; 2026-12-03
  değişikliği, aşağıda). Kullanıcı içeriği (başlık, açıklama, mesaj,
  tayfa/etkinlik adı, konum) gitmez.
- En yüksek içerik derecesi **T** (genç, 13+); reklam her kullanıcıya
  gösterilir (2026-12-03 değişikliği; aşağıda).
- Yerleşim: ana sayfa akışında en çok 1, etkinlik detayında en çok 1
  (alt kısım). Sohbet, birebir, kayıt/giriş, ayarlar, yasal ekranlar ve
  hesap silmede yok.

Bu ADR bu kararların istemcideki teknik karşılığıdır.

## Karar

### 1. Paket: `google_mobile_ads`

Google Mobile Ads SDK'sının resmî Flutter eklentisi kullanılır
(`google_mobile_ads` ^9.2.0, kilitte 9.2.0).

- **Yayıncı:** google.dev (doğrulanmış), Apache-2.0. Düzenli bakımlı
  (9.0.0 2026-06, 9.1.0 2026-08, 9.2.0 2026-10).
- **Platform:** Android `com.google.android.gms:play-services-ads`,
  iOS `Google-Mobile-Ads-SDK` (Swift Package Manager; ADR-0034). Web yok.
- **Geçişli:** `webview_flutter` ailesi (BSD-3; SDK'nın reklam içi web
  görünümü için).
- **İzinler:** INTERNET ve ACCESS_NETWORK_STATE (zaten vardı);
  `com.google.android.gms.permission.AD_ID` ile Privacy Sandbox izinleri
  (`ACCESS_ADSERVICES_AD_ID`, `_ATTRIBUTION`, `_TOPICS`) kişiselleştirme
  olmadığı için ana manifestte `tools:node="remove"` ile kaldırılır; CI
  birleştirilmiş manifestte olmadıklarını denetler.
- Standart kütüphane yetmez: native reklam yalnızca SDK'nın kendi
  görünümüyle (NativeAdView) gösterilebilir, gösterim/tıklama ölçümü ve
  AdChoices SDK'dadır.

### 2. Dart tarafı: `lib/core/reklam/`

- `ReklamPlatformu` arayüzü (`etkin`, `baslat`, `yukle`) ve iki uygulama:
  `KapaliReklamPlatformu` (varsayılan; testler ve web) ve
  `AdMobReklamPlatformu`. SDK'yı yalnızca `admob_reklam_platformu.dart`
  import eder; onu yalnızca `main.dart` kurar (push ile aynı desen,
  ADR-0019). Bir test bu sınırı kaynak taramasıyla sabitler.
- `main.dart`, `MobileAds.instance.initialize()`'ı uygulama başında ve
  yalnızca `!kIsWeb` iken başlatır (ADR-0011: web derlemesinde reklam SDK'sı
  hiç başlatılmaz, kart çizilmez).
- `reklamProvider`: `AsyncNotifierProvider.autoDispose.family` (ADR-0001).
  Anahtar `ReklamTalebi` (yer, ham bağlam, görünüm ayarı). Kart ağaçtan
  çıkınca reklam `dispose` edilir. `oturumDurumuProvider`'ı izler: oturum
  açık değilse istek yapılmaz, oturum kapanınca reklam bırakılıp durum
  sıfırlanır (kural 8). Hata yeniden denenmez (`retry: null`).
- `ReklamKarti` widget'ı: reklam yüklenene kadar ve yüklenemezse
  `SizedBox.shrink()`; iskelet, boşluk ya da üst boşluk kalmaz.

### 3. Görünüm: yerel fabrika (`NativeAdFactory` / `FLTNativeAdFactory`)

Flutter'da native reklamın öğeleri Dart widget'ı olarak çizilemez; seçenek
ya eklentinin hazır şablonu (`NativeTemplateStyle`, küçük/orta) ya da
platformda kendi görünümümüzdür. **Kendi fabrikamız** seçildi:

- Kart çerçevesi Flutter'da `TayfamKart`'tır (kart zemini, 1 px çizgi,
  22 px yarıçap, 20 px iç boşluk); yani ana sayfa ve detaydaki kartlarla
  birebir aynı. Yerel görünüm (platform view) yalnızca kartın içini çizer,
  zemini saydamdır.
- İç düzen (iki platformda aynı): "Reklam" hapı (solda; AdChoices'ı SDK sağ
  üstte çizer) → 16:9 MediaView (yuvarlatılmış; artan yükseklik buraya
  gider) → ikon + başlık (≤2 satır) + reklamveren (1 satır) → gövde
  (≤2 satır) → tam genişlikte eylem düğmesi.
- **Tek kaynak Flutter temasıdır.** Renkler (`TayfamColors`), puntolar
  (yazı ölçeği uygulanmış `TextTheme`), boşluk ve yarıçaplar
  (`TayfamSpacing`, `TayfamRadii`, `TayfamSizes`) ve çeviri dosyasından
  "Reklam" / "Ad" etiketi `customOptions` ile gider
  (`ReklamGorunumAyari.platformVerisi`). Yerel kodda tema sabiti yoktur.
  Font, Flutter varlıklarındaki Bricolage Grotesque'tir (Android
  `FlutterLoader`, iOS `FlutterDartProject.lookupKey`).
- Tema, dil ya da yazı ölçeği değişince ayar değişir; reklam yeni ayarla
  yeniden yüklenir (aile anahtarı değişir, eski reklam bırakılır).
- Platform view'in yüksekliği Dart'ta hesaplanır
  (`ReklamGorunumAyari.icerikYuksekligi`, satır yüksekliği 1.5 tahmini).
  Yerel tarafta metinler içerikleri kadar yer kaplar; kalan yükseklik
  görsele gider, böylece 2× yazıda metin kesilmez.
- **Tıklama:** NativeAdView'a yalnızca reklam öğeleri (başlık, gövde, ikon,
  reklamveren, eylem, görsel) kaydedilir; kart zemini ve etiket
  tıklanmaz. iOS'ta öğelerde kullanıcı etkileşimi kapalıdır, tıklamayı SDK
  yönetir (ağ politikası).
- Kotlin: `android/app/src/main/kotlin/.../reklam/ReklamKartiFabrikasi.kt`
  (MainActivity'de kaydedilir/kaldırılır). Swift:
  `ios/Runner/ReklamKartiFabrikasi.swift` (AppDelegate'te kaydedilir).

### 4. Gizlilik ve bağlam

- `AdRequest(nonPersonalizedAds: true)` → her istekte `npa=1`.
- `RequestConfiguration(maxAdContentRating: T)` SDK başlatılırken bir kez
  (`reklamIstekYapilandirmasi()`; T olduğu ve MA olmadığı testle sabit).
- **Bağlam** (`reklamBaglami`): etkinlik türü anahtarı ve tayfanın
  `interests` anahtarları yalnızca süzgeç olarak kullanılır: anahtar yüklü
  katalogda gerçekten bir tür / ilgi alanıysa ve `katalogAnahtariMi`
  biçimindeyse, `keywords` olarak **o kaydın katalogdaki `labels` değeri**
  gider, önce `tr` sonra `en` (ör. "Klasik otomobil", "Classic cars");
  anahtarın kendisi gitmez. Sıra: önce tür, sonra ilgi alanları; boş, 80
  karakterden uzun ya da satır sonu içeren etiket atlanır; tekrarlar
  atılır; "Genel" (`general`) gönderilmez; toplam en çok 10; katalog
  yüklü değilse bağlam boştur. `contentUrl` ve `neighboringContentUrls` gönderilmez
  (herkese açık içerik sayfamız yok; adres bir kimlik taşıyabilir).
  Bu süzgeç, kullanıcının yazdığı hiçbir metnin ağa ulaşamamasının
  garantisidir ve testle sabitlenir.
- iOS: `NSUserTrackingUsageDescription` yoktur; `SKAdNetworkItems`
  Google'ın önerdiği güncel liste (50 kimlik, 2026-01-30); uygulamanın
  `PrivacyInfo.xcprivacy`'sine iki kayıt eklenir: Ürün etkileşimi ve
  Reklam verisi, amaç Üçüncü taraf reklam, **kullanıcıya bağlı değil,
  izleme yok**. SDK kendi gizlilik bildirimini taşır.
- Android: reklam kimliği ve Privacy Sandbox izinleri kaldırılır (§1).
- Hata ayrıntısı ve reklam içeriği loglanmaz.

### 5. Yerleşim

- Tayfa ana sayfası: `home_widgets` akışında ilk iki bileşenden sonra
  (daha az bileşen varsa sonda) tek kart (`reklamSirasi`). Bileşen yoksa
  (boş ya da anlık tayfa) akış olmadığı için reklam yok.
- Etkinlik detayı: sayfanın en altında, katılımcı özetinden ve seri
  notundan sonra tek kart.
- Başka hiçbir ekran `ReklamKarti` kullanmaz. Test
  (`test/core/reklam/reklam_yerlesimi_test.dart`) `lib/`'i tarar:
  `ReklamKarti(` yalnızca bu iki dosyada ve birer kez geçer; sohbet,
  birebir, hesap, profil, hoş geldin, cihazlar ve bildirim kodu reklam
  koduna dokunmaz.

### 6. Kimlikler ve derleme ortamı

AdMob kimlikleri **public**'tir (istemciye gömülür, kesin kural 6); secret
değil, GitHub **değişkeni** (`vars`) olarak tutulur. Gerçek değerler repoya
yazılmaz.

| Değer | Nereden | Tanımlı değilse |
| --- | --- | --- |
| Android uygulama kimliği | `TAYFAM_ADMOB_APP_ID_ANDROID` ortam değişkeni → `manifestPlaceholders` | `ca-app-pub-3940256099942544~3347511713` (test) |
| iOS uygulama kimliği | `TAYFAM_ADMOB_APP_ID_IOS` xcconfig değişkeni (`ios/Flutter/Debug|Release.xcconfig`; CI `Reklam.xcconfig` yazar, `.gitignore`'da) | `ca-app-pub-3940256099942544~1458002511` (test) |
| Native birimler | `--dart-define=TAYFAM_ADMOB_NATIVE_{HOME,EVENT}_{ANDROID,IOS}` | Android `…/2247696110`, iOS `…/3986624511` (test) |

- Biçim denetlenir: uygulama kimliği `ca-app-pub-<16>~<10>`, birim
  `ca-app-pub-<16>/<10>`. Bozuk uygulama kimliği Android derlemesini ve
  yayın iş akışlarını durdurur; bozuk birim kimliğiyle reklam istenmez.
- Yayın iş akışları (`play-dahili.yml`, `testflight.yml`) değişkenleri
  okur; tanımlı değilse uyarı verip test kimlikleriyle derler.
- `app-ads.txt` (tayfam.app) AdMob yayıncı kimliği alınınca ayrı PR'la
  eklenir.

### 7. Test stratejisi

Testlerde gerçek ağ ve SDK yoktur (ADR-0009); `reklamPlatformuProvider`
sahte platformla (`test/core/reklam/sahte_reklam.dart`) değiştirilir:

- Birim: birim kimliği seçimi (test kimliğine düşme, bozuk değer, reklamsız
  platform), bağlamın yalnızca katalogdaki adlardan (`tr` + `en`)
  oluşması (kullanıcı metni, konum, e-posta, katalog dışı ve "Genel"
  süzülür; anahtar gitmez; tekrar yok; en çok 10).
- Widget: kart görünür / yüklenemezse hiç yer kaplamaz / reklam kapalıyken
  ve oturum açık değilken istek yok / ağaçtan çıkınca bırakılır; açık ve
  koyu tema × Türkçe ve İngilizce × 2× yazıda etiket, renk token'ları ve
  puntolar; ana sayfada tek kart, bölümlerden sonra, bağlamda tayfanın ilgi
  alanları.
- Yerleşim: kaynak taraması (§5).
- CI: Android birleştirilmiş manifestte AD_ID/ADSERVICES izni yok ve
  APPLICATION_ID test kimliği; iOS simülatör derlemesinde
  `GADApplicationIdentifier` açılmış, `NSUserTrackingUsageDescription`
  yok, `SKAdNetworkItems` var. Yerel görünümler Android ve iOS CI
  derlemelerinde derlenir; görsel doğrulama cihazda test reklamlarıyla
  yapılır.

## Değişiklik (2026-12-03): içerik derecesi G → T

**Karar (platform sahibi, sohbette 2026-12-03 21:59):** En yüksek reklam
içerik derecesi G (genel) yerine **T** (genç, 13+) olur.

- **Gerekçe:** G, envanterin yaklaşık %40'ını kesiyor. MA (yetişkin)
  istenmiyor: 16–17 yaş kullanıcılar var ve Play'in reklam uygunluğu
  politikası bunu gerektiriyor.
- Hassas kategori engelleri (kumar ve bahis, alkol, tütün, flört,
  cinsellik vb.) aynen sürer; reklam yaşa göre seçilmez.
- AdMob konsolunda da en yüksek derece T seçilir (platform sahibi).
- Aydınlatma Metni ve Kullanım Koşulları'nın 2026-12-03 sürümleri (henüz
  yayında değil) aynı anlamla güncellendi.

## Değişiklik (2026-12-03): bağlam olarak katalogdaki ad

**Karar (platform sahibi, sohbette 2026-12-03 22:09):** Reklam bağlamı
(`keywords`) olarak teknik katalog anahtarı (ör. `classic_cars`) yerine
kaydın katalogdaki adı gönderilir, hem `tr` hem `en` etiketi (ör.
"Klasik otomobil", "Classic cars"). Anahtarlar reklam ağı için anlamsız
olduğundan bağlam eşleşmesi zayıftı; etiketler platform sahibinin yazdığı
içeriktir, kişisel veri taşımaz. Süzgeç değişmedi: yalnızca yüklü
katalogda gerçekten bulunan tür / ilgi alanı kayıtlarının etiketleri
gider; kullanıcı metni, tayfa/etkinlik adı ve konum hiçbir zaman gitmez.
Toplam en çok 10, tekrarlar atılır (§4). Aydınlatma Metni zaten
"katalogdaki adı" diyordu; 2026-12-03 sürümünde (tr + en) "Türkçe ve
İngilizce adı" olarak netleştirildi.

## Gerekçe

- **Yerel fabrika, şablon değil:** `NativeTemplateStyle` yalnızca iki sabit
  düzen ve sınırlı stil (renk, font stili, köşe) sunar; kartın çerçevesi,
  iç boşlukları, hap etiketi ve 2× yazıda büyüme kontrol edilemez, sonuç
  "reklam körlüğü" yaratan klasik görünüme yakındır. Fabrika iki platformda
  ~250 satır yerel kod getirir; bütün tasarım değerleri Dart'tan geldiği
  için tema değişikliği yerel koda dokunmayı gerektirmez, bakımı makuldür.
- **Çerçeve Flutter'da:** kart kenarı ve yarıçapı diğer kartlarla aynı
  bileşenden gelir; platform view'i yuvarlak kırpmak gerekmez.
- **Katalog süzgeci:** "yalnızca katalogdaki kayıt" kuralı biçim
  denetiminden güçlüdür: anahtar biçimindeki rastgele bir değer bile
  katalogda yoksa gitmez; giden metin istemciden değil, platform sahibinin
  yazdığı katalog etiketinden gelir.

## Sonuçlar

- **ADR-0006 ile gerilim:** Uygulama reklam içeriğini diske yazmaz; ancak
  Google Mobile Ads SDK'sı kendi önbelleğini, ayarlarını ve (WebView)
  çerezlerini uygulama sandbox'ında tutabilir. Bu, Firebase SDK'sının kendi
  deposuyla (ADR-0019) aynı türden, uygulamanın denetiminde olmayan bir
  depodur; kullanıcı içeriği içermez. Kabul edilen bedel olarak yazıldı;
  platform sahibinin onayına sunulur.
- **ADR-0011 ile çelişki yok:** web derlemesinde reklam yoktur.
- **CLAUDE.md "Tutmadığın veri çalınamaz":** reklam ağına cihaz/uygulama
  bilgisi, IP (ağın kendisinden kaba konum) gider; bu, Aydınlatma
  Metni'nde ayrıca beyan edilir (T-69b). Bizim gönderdiğimiz bağlam
  yalnızca katalogdaki tür ve ilgi alanı adlarıdır.
- Mağaza beyanları değişir: Play "Reklam içeriyor: Evet", reklam kimliği
  "Hayır", veri güvenliği formu; App Store App Privacy (izleme yok, üçüncü
  taraf reklam, kullanıcıya bağlı değil).
- Gerçek kimlikler tanımlanana kadar prod derlemesi test reklamı gösterir
  ("Test mode" etiketli, gelirsiz). Platform sahibi değişkenleri ekleyince
  bir sonraki sürümde gerçek reklama geçilir.
- SKAdNetwork listesi Google güncelledikçe elle yenilenir.

## Değerlendirilen alternatifler

- **`NativeTemplateStyle` (küçük/orta şablon):** yerel kod yok, ama tasarım
  hedefinden uzak ve 2× yazıda düzen kontrolü yok (bkz. Gerekçe).
- **Banner / geçiş reklamı:** platform sahibinin kararıyla dışarıda.
- **Reklam öğelerini Flutter widget'ıyla çizmek:** SDK native reklamı
  NativeAdView dışında gösterime ve tıklamaya saymaz; politika ihlali.
- **Yerel görünümü XML/xib ile kurmak:** tasarım değerlerini kaynak
  dosyalarına sabitlerdi; programatik kurulum değerleri Dart'tan alır.
