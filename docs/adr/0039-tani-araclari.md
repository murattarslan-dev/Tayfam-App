# ADR-0039: Tanı araçları ve dahili test derlemesi

- **Durum:** Önerildi
- **Tarih:** 2026-12-10
- **Karar veren:** Murat Arslan
- **İlgili:** [ADR-0001](0001-durum-yonetimi-riverpod.md), [ADR-0005](0005-api-istemcisi.md), [ADR-0006](0006-onbellek-ve-cevrimdisi-kuyruk.md), [ADR-0007](0007-websocket.md), [ADR-0009](0009-test-ci-ve-ios.md), [ADR-0019](0019-push-bildirimleri.md), [ADR-0020](0020-birebir-uctan-uca-sifreleme-istemci.md), [ADR-0029](0029-dal-modeli-dev-main-ve-surum.md); CLAUDE.md kesin kural 3, 4, 6; görev T-74 (T-73'ün açık kısmı)

## Bağlam

Prod'da birebir mesaj ve push hiç çalışmıyor (2026-12-10, platform sahibiyle
sohbet). Sunucu günlüklerinde birebir gönderimde `GET /v1/users/{id}/e2e/devices`
(iki kez) ve `POST /v1/users/{id}/e2e/prekey-bundles` başarılı görünüyor,
ardından `POST /v1/direct-messages` hiç gelmiyor: hata istemcide, paket
işleme / şifreleme / depoya yazma adımlarından birinde. Bildirimler
uygulama içi listede oluşuyor ama push düşmüyor. İstemci kesin kural 3
gereği neredeyse hiçbir şey loglamıyor; hatanın türü hiçbir yerde
görünmüyor. Prod derlemesi R8'li sürüm derlemesidir; geliştirme derlemeleri
debug'dır, hata orada yeniden üretilemiyor.

Gereken: prod'la aynı (sürüm, R8, prod API) ama hatayı **görünür kılan**
bir derleme; bu derlemenin araçları kişisel veri sızdırmamalı ve üretim
derlemesinde hiç bulunmamalı.

## Karar

### 1. Derleme bayrağı

`--dart-define=TAYFAM_TANI=true` yalnızca Play **dahili test** kanalına
giden derlemede verilir (`lib/core/tani/tani_bayragi.dart`:
`const bool taniEtkin = bool.fromEnvironment('TAYFAM_TANI')`).

- Tanı koduna giden **her yol** `if (taniEtkin)` (ya da `taniEtkin ? … : …`)
  sabit koşulunun arkasındadır: kancalar (REST, soket, E2E/push adımları,
  Dart günlükleri), profil başlığındaki tetikleyici ve tanı ekranı. Bayrak
  kapalıyken derleyici bu dalları ve yalnızca onlardan ulaşılan sınıfları,
  metinleri ağaçtan atar.
- Denetim: tanı koduna özgü bir iz metni (`taniIzi`, yalnızca dışa aktarım
  başlığında kullanılır) vardır. CI, üretim `.apk`'sının `libapp.so`'sunda
  bu metnin **bulunmadığını**, tanı derlemesinde **bulunduğunu** denetler
  (ikinci denetim, birincinin yanlış olumsuz vermediğini kanıtlar).
  `.github/` değişikliği ayrı PR'dır (aşağıda §6).
- Bayrağa bağlı kancalar `flutter test --dart-define=TAYFAM_TANI=true
  test/core/tani/tani_derlemesi_test.dart` ile test edilir; bayraksız
  koşuda bu test atlanır, `taniEtkin`'in varsayılanının `false` olduğu ayrıca
  test edilir.
- Kotlin tarafındaki logcat kanalı (`tayfam/tani/logcat`) her derlemede
  kurulur: Dart'ın derleme bayrağı Gradle'a taşınmaz ve imzalama/derleme
  yapılandırmasına (`build.gradle`) dokunulmaz. Kanal yalnızca uygulamanın
  kendi sürecinin günlüğünü okur (başka uygulama bu kanalı çağıramaz;
  Android başka sürecin günlüğünü zaten vermez); üretimde onu çağıran Dart
  kodu yoktur.

### 2. Açılış ve parola

- Profil sekmesindeki başlığa ("Profil") **2 saniye içinde 7 dokunuş** parola
  penceresini açar. Görünür geri bildirim yoktur; başka bir eylemi
  tetiklemez.
- Parola statiktir; kodda yalnızca **PBKDF2-HMAC-SHA256** özeti vardır
  (100 000 yineleme, 16 bayt tuz, 32 bayt çıktı). Repo public'tir (kesin
  kural 6): parolanın kendisi koda, teste, commit'e ve PR'a girmez.
- PBKDF2, `package:crypto`'nun (zaten doğrudan bağımlılık; Dart ekibi)
  standart HMAC-SHA256'sı üstüne RFC 8018 tanımıyla yazılır; yeni paket
  eklenmez. Bu kesin kural 4'ün kapsamına girmez (yeni bir kriptografik
  ilkel yok; standart HMAC + standart PBKDF2 tanımı) ve RFC 7914 §11 ile
  RFC 6070 girdilerinin SHA-256 vektörleriyle test edilir.
- Hesap `compute` ile ayrı isolate'te yapılır (mobilde `Isolate.run`; web
  geliştirme derlemesinde derlenebilsin diye doğrudan `dart:isolate`
  kullanılmaz). Karşılaştırma sabit zamanlıdır.
- **5 ardışık yanlışta 5 dakika kilit.** Kilit ve "açık" durumu yalnızca
  bellektedir: doğru parolayla süreç boyunca açık kalır, uygulama yeniden
  başlayınca yine parola istenir. Kilidin de bellekte olması yeniden
  başlatmayla sıfırlanabileceği anlamına gelir; PBKDF2'nin maliyeti ve
  parolanın bir yetki sınırı olmaması (aşağıda) yüzünden kabul edildi.
- **Parola bir yetki sınırı değildir.** İstemci güvenilmez ortamdır; tanı
  derlemesini tersine mühendislikle açan biri parolayı atlayabilir. Bu yüzden
  asıl koruma §4'teki redaksiyondur: ekranda ve dışa aktarımda zaten gizli
  veri yoktur. Parola yalnızca ekranı meraktan/yanlışlıkla açılmaya karşı
  kapatır.

### 3. Araçlar (tek "Tanı" ekranı, sekmeler)

| Sekme | İçerik | Kaynak |
|---|---|---|
| Logcat | Uygulamanın kendi süreci: `logcat -d --pid=<pid>` dökümü ve canlı izleme (`-T 1`); Dart günlükleri (`developer.log` altyapısı, `debugPrint`, `FlutterError.onError`, `PlatformDispatcher.onError`). iOS'ta yalnızca Dart günlükleri. Seviye ve metin süzgeci. | `MainActivity` → `TaniKoprusu` (Kotlin), `core/tani/dart_gunlukleri.dart` |
| REST | Yöntem, yol **şablonu** (gerçek kimlik, sorgu dizesi, fragment yok), durum, süre, `X-Request-Id` ya da problemdeki `request_id`, problem `type`; redakte istek/yanıt gövdesi. | Tek nokta: `HttpTasima.gonder` |
| Soket | Bağlanma (yalnızca yol), el sıkışma sonucu, giden/gelen çerçevenin `type`'ı, boyutu, redakte gövdesi, kapanma kodu; yeniden bağlanma bağlanma satırlarından görünür. | `realtimeBaglayiciProvider` → `TaniSoketi` |
| Durum | Kullanıcı ve oturum kimliği, E2E cihaz kimliği/numarası ve durumu, ön anahtar sayıları, bildirim izni, FID (yalnızca ilk 6 karakter), son push-token kaydının sonucu (durum/problem türü), API adresi, sürüm (`X.Y.Z+versionCode`), platform, son bütünlük kanıtı sonucu. | Provider'lar + `TaniKaydi.durumYaz` |
| Adımlar | E2E: cihaz hazırlığı, ListDevices, paket çekme, `paketIsle` (aşamasıyla: kimlik, baytlar, tofu, motor, oturumYaz, kimlikYaz), şifreleme (oturum, motor, yaz), gönderim (`dm.POST`); push: başlatma, izin, kaydolma, FID alma, `PUT` push-token; çevrimdışı kuyruk hataları. Her hatada `runtimeType` ve redakte `toString()` + yığının ilk satırları; içerik ve anahtar baytı yok. | `E2eOturumlari`, `E2eGonderici`, `E2eCihazNotifier`, `E2eCihazYoneticisi`, `PushKaydi`, `CevrimdisiKuyruk` |

Kimlikler (kullanıcı, oturum, cihaz) tanı için gereklidir ve kişisel veri
sayılmaz (kesin kural 3'ün listesinde değiller); adım günlüğünde cihaz
kimliklerinin yalnızca ilk 8 karakteri yazılır. Durum alanlarının adları
teknik anahtarlardır (`e2e.durum`, `push.sonKayit`); dahili bir araç olduğu
için çevrilmez, sekme ve düğme metinleri ARB'dedir (tr + en).

### 4. Redaksiyon

`lib/core/tani/redaksiyon.dart`, testli. Kayda giren **her** metin önce
buradan geçer (kayda yazılırken; ekranda ve dışa aktarımda ayrıca).

- **JSON, anahtar adına göre:** değeri (türü ne olursa olsun) `[gizli]`
  olur: `Authorization`, `access_token`, `refresh_token`, `token`,
  `id_token`, `integrity_token`, `nonce`, App Attest alanları; zarf ve
  anahtar baytları (`envelopes`, `content`, `public_key`, `signature`,
  `identity_key`, bütün prekey alanları, `bundles`, `ciphertext`); mesaj
  metni (`text`, `body`); davet/QR token'ları ve kodları; e-posta, doğum
  tarihi, telefon; konum (`location`, `lat`, `lng`, `latitude`,
  `longitude`, `meeting_point`, `route`, `place` …). Adında `token`,
  `secret`, `password`, `email`, `birth`, `prekey`, `signature`, `cipher`,
  `envelope`, `location`, `invite` geçen bilinmeyen anahtar da gizlenir
  ("şüphede gizle"). `fid` yalnızca ilk 6 karakteriyle görünür.
- **Serbest metin** (logcat satırı, hata mesajı, hassas olmayan JSON metin
  değerleri): e-posta, `Bearer`/`Basic` değerleri, JWT, 40+ karakterlik
  base64/hex dizileri, `…token=`, `…key:` biçimli değerler.
- Gövdeler 4000 karakterde kesilir.

### 5. Saklama ve dışa aktarma

- Kayıtlar yalnızca **bellekte**, tür başına 2000 satırlık halka tamponda
  (`TaniKaydi`); diske, analitiğe, hata raporuna gitmez (ADR-0006).
- "Kopyala" redakte metni panoya, "Paylaş" sistem paylaşım menüsüne verir
  (mevcut `share_plus`; yeni paket yok). Paylaşım kullanıcının bilerek
  yaptığı bir eylemdir; metin redaktedir.

### 6. Dahili test kanalı ve versionCode (ayrı `.github` PR'ı)

- Yeni iş akışı `play-tani.yml`: yalnızca `workflow_dispatch`, yalnızca
  `main`'den, `play-dahili` ortamıyla (WIF, mevcut imza secret'ları).
  `TAYFAM_TANI=true` ile derler, iz metninin `libapp.so`'da olduğunu
  denetler, Play **`internal`** kanalına yükler. Etiket atmaz.
- **versionCode:** Prod formülü (ADR-0029 §4: `main` birinci ebeveyn sayısı
  + 1000) ardışık tamsayı verdiği için iki prod sürümü arasında tanı
  derlemesine yer yoktur. Prod formülü **×10** olur:
  `(sayı + 1000) × 10`. Tanı derlemesi aynı `main` commit'inin prod kodu +
  `sira` (iş akışı girdisi, 1–9; aynı commit'te yeniden derlenirse
  artırılır). Sonraki prod sürümü en az bir birinci ebeveyn commit'i ekler,
  yani en az +10'dur: tanı derlemesini her zaman aşar, dahili testçiler
  prod'a kendiliğinden döner. Geçiş tek seferliktir (kodlar ~1 200'den
  ~12 000'e atlar; Play yalnızca artmasını ister).
- Üretim yayın iş akışına "iz metni `libapp.so`'da yok" denetimi eklenir;
  CI'nın test işine bayraklı test koşusu eklenir.

### 7. Kuyruk ve cihaz hazırlığında `Error` (T-73'ün açık kısmı)

`CevrimdisiKuyruk._gonder`, `E2eCihazNotifier._hazirla` ve
`PushKaydi._sirala` yalnızca `Exception` yakalıyordu. `Error` (ör.
`StateError`, `TypeError`) gelince:

- kuyrukta grup "uçuşta" kalıyor, öğe "gönderiliyor"da takılıyor, grubun
  arkasındaki işler hiç gitmiyordu;
- cihaz durumu "hazırlanıyor"da kalıyordu;
- push sırası hatalı bir future'a bağlanıyor, o çalışmada push kaydı bir daha
  hiç denenmiyordu.

Üçü de `Object` yakalar; kuyrukta `Error` kalıcı hata sayılır
("gönderilemedi", genel hata metni), cihazda "hata" durumu olur. Her biri
hatayı yeniden üreten testle sabitlendi.

## Gerekçe

- Hata yalnızca prod (R8'li sürüm) derlemesinde ve prod API'de görülüyor;
  aynı derlemeyi bayrakla üretmek en kısa yol.
- Sabit `bool.fromEnvironment` + `if` dalları Dart'ın standart ağaç
  sallama yoludur; çalışma zamanı bayrağı (uzaktan yapılandırma, gizli
  ayar) üretimde kodu bırakırdı.
- Redaksiyon anahtar listesine dayandığı ve "şüphede gizle" kuralı
  uyguladığı için sözleşmeye yeni alan eklense bile adı hassas bir parça
  taşıyorsa gizli kalır.

## Sonuçlar

- Platform sahibinin işi: `.github` PR'ını birleştirmek; Play Console'da
  dahili test kanalına testçi eklemek; dahili derlemeyi `main`'den
  çalıştırmak.
- Tanı derlemesi prod API'ye bağlanır ve gerçek hesaplarla kullanılır;
  ekranın içeriği redaktedir ama kimlikler (kullanıcı, oturum, cihaz)
  görünür. Dışa aktarılan metin yalnızca platform sahibine gönderilir.
- Sorun çözülünce kancalar kalabilir (üretimde yokturlar); dahili kanal
  ihtiyaç oldukça yeniden kullanılır.

## Değerlendirilen alternatifler

- **Crashlytics / uzaktan hata raporu:** ADR-0019 bilinçli olarak dışarıda
  bıraktı; veri cihazdan çıkar. Reddedildi.
- **Debug derlemesi dağıtmak:** R8 ve sürüm yapılandırması farklı; hata
  yeniden üretilemeyebilir. Reddedildi.
- **Gizli ayar ekranı (çalışma zamanı bayrağı):** Kod üretimde kalır.
  Reddedildi.
- **Parolasız tetikleyici:** Dahili testçi olmayan biri (cihazı alan biri)
  kolayca açardı; parola maliyetsiz bir ek engel.
