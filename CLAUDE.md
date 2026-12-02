# CLAUDE.md — Tayfam istemcisi (Flutter)

Bu dosya, bu repoda çalışan her oturumun (insan ya da ajan) uyması gereken
kuralları içerir. İnceleme bu dosyaya ve `docs/adr/` altındaki kararlara
göre yapılır. Bir kuralla çelişen bir şey yapman gerekiyorsa **dur, PR
açıklamasında açıkça belirt**; sessizce sapma.

Bu dosya Tayfam-Api reposundaki `CLAUDE.md`'nin istemciye uyarlanmışıdır.
İki dosya çelişirse sunucuyla ilgili konularda API reposu, istemciyle ilgili
konularda bu dosya geçerlidir; çelişkiyi platform sahibine bildir.

## Proje

Repo public'tir ve MIT lisanslıdır. Yazdığın her şeyin herkes tarafından
okunacağını varsay: koda, testlere, commit mesajlarına ve PR açıklamalarına
gerçek kullanıcı verisi, secret, imzalama anahtarı veya iç adres/parola
girmez.

Tayfam; kulüplerin ve arkadaş gruplarının (tayfaların) etkinlik, duyuru,
soru-cevap ve sohbet ihtiyaçlarını tek uygulamada karşılar. Bu repo Flutter
istemcisidir: yalnızca Android ve iOS; web istemcisi yoktur, web derlemesi
yalnızca geliştirme kolaylığıdır ve yayınlanmaz (ADR-0011). İlk hedef
platform Android.

- Mimari özet: [`ARCHITECTURE.md`](ARCHITECTURE.md)
- Kararlar ve gerekçeleri: [`docs/adr/`](docs/adr/README.md)
- Sunucu sözleşmesi: Tayfam-Api reposunda `api/openapi/gateway.yaml`
- Ürün kararları, tasarım standartları ve marka: claude.ai "Tayfam"
  projesinin `tayfam/` dokümanları (aşağıda); ekran tasarımları
  [`docs/tasarim/`](docs/tasarim/README.md).

## Kararlar ve proje dokümanları

Ürün kararlarının kaynağı claude.ai'deki **"Tayfam" projesinin `tayfam/`
dokümanlarıdır** (2026-11-26'dan beri; Notion bırakıldı, son içeriği bu
dokümanlara aktarıldı): genel bakış, ürün kavramları, özellik haritası,
sohbet ve E2E, mimari, güvenlik, moderasyon, platform paneli, veri modeli
özeti, Faz 2–3, marka ve tasarım, mağaza, yasal/KVKK. İstemcinin mimari kararlarının kaynağı bu repodaki `docs/adr/`, sunucununki Tayfam-Api'deki `docs/adr/`'dir.
Ortak görev listesi `tayfam/yapilacaklar.md`'dir; iş durumunun kaynağı
GitHub'dır (PR'lar, CI çalışmaları).

- **Karar almadan önce oku.** Bir özellik tasarlamadan, kural yorumlamadan ya
  da seçenek önermeden önce ilgili proje dokümanını ve ADR'leri oku. Zaten
  verilmiş bir kararı yeniden tasarlama.
- **Görevi listeden al.** Oturum işini `tayfam/yapilacaklar.md`'den seçer,
  sahiplenir ve bitirince durumunu yazar (kurallar listenin başında). Bir
  görevi açık saymadan önce PR ve CI durumunu GitHub'dan doğrula.
- **Çelişkiyi sakla değil, söyle.** Proje dokümanı ile ADR, sözleşme veya kod
  çelişiyorsa ya da bir karardan sapmak gerekiyorsa bunu açıkça belirt ve
  platform sahibine sor. Sapma kabul edilirse hem ADR'ye hem ilgili proje
  dokümanına yazılır.
- **Yeni kararı yaz.** Platform sahibiyle birlikte alınan yeni bir ürün
  kararı aynı oturumda ilgili proje dokümanına, mimari karar ADR'ye işlenir.
- **Erişim yoksa varsayma.** Proje dokümanlarına ulaşılamıyorsa bunu söyle;
  ne yazdığını tahmin ederek ilerleme.
- Proje dokümanlarına gerçek kullanıcı verisi, secret veya iç adres/parola
  yazılmaz; repoyla aynı kural geçerlidir.
- ADR'lerdeki ve eski belgelerdeki "Notion" atıfları tarihçedir; o kararların
  güncel hali proje dokümanlarındadır.

## Güvenlik ilkesi

Hedef: sisteme sızmak olabildiğince zor olmalı; **sızılsa bile verilebilecek
hasar en aza inmeli** (Tayfam-Api ADR-0011). İstemci için bunun anlamı:

- **İstemci güvenilmez bir ortamdır.** Cihaz kaybolabilir, root'lanabilir,
  uygulama tersine mühendislikle açılabilir, trafiği izlenebilir. Güvenlik kararı istemcide verilmez; arayüzde bir düğmeyi
  gizlemek kolaylıktır, yetki kontrolü değildir.
- **Hasarı sınırla.** "Bu cihaz ele geçirilirse
  saldırgan neye ulaşır?" sorusunun cevabı dar olmalı: kısa ömürlü token'lar,
  güvenli depoda anahtarlar, diskte gereğinden fazla veri yok.
- **Tutmadığın veri çalınamaz.** Gerekmeyen veriyi önbelleğe alma, diske
  yazma, loglama, analitiğe veya hata raporuna gönderme.
- **Doğrula.** Derin linkten, bildirimden, panodan veya sunucudan gelen her
  veriyi girdi kabul et ve doğrula.
- **En az izin.** Uygulama yalnızca gereken platform iznini, gerektiği anda
  ister (örneğin konum yalnızca check-in sırasında).

## Kesin kurallar

Bunların ihlali PR'ın reddedilmesi için yeterlidir.

1. **Sözleşme önce gelir.** İstemci sunucuyla yalnızca
   `api/openapi/gateway.yaml`'daki uçlar ve alanlarla konuşur. Sözleşmede
   olmayan bir uç, alan veya davranış varsayılmaz; gerekiyorsa Tayfam-Api'de
   issue açılır ve önce sözleşme değişir.
2. **Token'lar güvenli saklanır.** Mobilde erişim ve yenileme token'ları
   yalnızca platformun güvenli deposunda (Android Keystore / iOS Keychain)
   tutulur; düz dosyaya, `SharedPreferences`'a veya veritabanına yazılmaz.
   Web geliştirme derlemesinde token yalnızca bellektedir, tarayıcı deposuna
   yazılmaz (ADR-0011). Token yenileme tek noktadan yapılır (ayrıntı: aşağıda "API ile
   konuşma").
3. **Kişisel veri log'a girmez.** Log, analitik, hata raporu ve hata
   ayıklama çıktısına mesaj metni, konum, e-posta, doğum tarihi, token,
   yenileme token'ı, davet token'ı, tam URL (fragment dahil) veya gizli anket
   oyu yazılmaz. Cihazın anlık konumu yalnızca check-in isteğinde kullanılır;
   saklanmaz, önbelleğe alınmaz, loglanmaz. Kullanıcının bilerek paylaştığı yer
   (buluşma noktası, rota, av yeri) içeriktir (Tayfam-Api ADR-0008).
4. **Kendi kriptografini yazma.** Birebir mesajlarda E2E için Signal protokolü,
   ADR ile seçilen kütüphaneyle kullanılır. Rastgele değerler yalnızca
   kriptografik üreteçle (`Random.secure()` veya platform CSPRNG'si) üretilir.
   Signal anahtarları ve protokol durumu token gibi yalnızca güvenli depoda
   tutulur (ADR-0010).
5. **Yetki sunucudadır.** İstemci rol veya üyeliğe göre arayüzü
   sadeleştirebilir, ama bir işlemin yapılabileceğine kendisi karar vermez;
   sunucunun cevabına (`forbidden` vb. hata `type`'larına) göre davranır.
6. **Gizli bilgi repoya girmez.** İmzalama anahtarları (`.jks`, `.keystore`,
   `key.properties`, `.p12`, `.p8`), servis hesabı dosyaları ve parolalar repoya
   girmez; CI'da yalnızca GitHub secret'ı olarak bulunur. İstemciye gömülen her
   değer (OAuth istemci kimliği, API adresi) public sayılır; istemciye gizli
   kalması gereken hiçbir değer gömülmez.
7. **Gizlilik vaatleri istemcide de tutulur.** Gizli ankette kimin neye oy
   verdiği gösterilmez ve az oyda sayım kimlik açabileceği için eşik
   uygulanır; bildirimlerde içerik gösterilmez; DM bildiriminde gönderen adı
   bile yoktur; kapalı (gizli) tayfaların içeriği üye olmayana hiçbir yerde
   (önizleme, paylaşım kartı, önbellek) görünmez.
8. **Bağımlılıklar sabitlenir ve gerekçelenir.** `pubspec.lock` commit edilir.
   Yeni paket eklemeden önce Flutter/Dart standart kütüphanesinin yetip
   yetmediğine bak; eklediğin her paketi PR'da gerekçele (yayıncı, bakım
   durumu, izinler, Android/iOS desteği). GitHub Actions commit SHA'sıyla sabitlenir.
9. **Derin linkler doğrulanır.** Davet linki `https://tayfam.app/davet#<token>`
   biçimindedir: token fragment'tadır, sunucuya URL ile gitmez; istemci onu
   yalnızca istek gövdesinde API'ye iletir ve hiçbir yere yazmaz. Referans linki
   `tayfam.app/r/<KOD>`'dur. Şimdi başlat QR katılım linki
   `https://tayfam.app/q#<token>`'dır (ADR-0032): davet linkiyle aynı kural,
   token yalnızca istek gövdesinde gider; kısa ömürlüdür, önbelleğe alınmaz.
   Yalnızca beklenen alan adı ve yol kabul edilir.

## API ile konuşma

Ayrıntının kaynağı OpenAPI sözleşmesi ve Tayfam-Api ADR-0004, ADR-0005,
ADR-0014'tür. Özet:

- **Giriş:** Google ID token (nonce zorunlu) → `POST /v1/auth/sign-in`.
  `registration_pending: true` ise kayıt (doğum tarihi + onay sürümleri);
  `consent_required: true` ise yeniden onay (`/v1/me/consents`).
- **Token yenileme:** Erişim token'ı 15 dakikadır. Yenileme token'ı her
  kullanımda değişir; eski token 10 saniyelik tolerans dışında yeniden
  kullanılırsa sunucu oturumu güvenlik gereği iptal eder. Bu yüzden yenileme
  tek noktadan yapılır, eşzamanlı istekler yenileme bitene kadar kuyruklanır.
- **İstemci başlığı:** Durum değiştiren her istekte `X-Tayfam-Client: android | ios`
  (web geliştirme derlemesinin değeri Tayfam-Api'de kararlaştırılır).
- **Hatalar:** RFC 9457 `application/problem+json`. İstemci `type` alanındaki
  koda (`https://tayfam.app/problems/<kod>`) göre davranır; `title` metni
  kullanıcıya gösterilmez. Bilinmeyen `type` için genel bir hata metni
  gösterilir.
- **Arayüz metinleri** çeviri dosyalarındadır; kodda sabit kullanıcı metni
  yoktur. API Türkçe metin döndürmez (katalog metinleri hariç, ADR-0024 §2).
- **Sayfalama:** `page_size` + opak `page_token` → `next_page_token`. Token
  ayrıştırılmaz, üretilmez.
- **Tekrar gönderim:** Oluşturma isteklerinde istemcinin ürettiği
  `client_request_id` (UUID) gönderilir; aynı iş tekrar gönderilirken aynı id
  kullanılır. Çevrimdışı kuyruk buna dayanır.
- **Hesap silme:** Son 10 dakikada yeniden Google girişi gerekir
  (`reauthentication-required`); akış: yeniden giriş → `DELETE /v1/me`.
- **WebSocket:** `GET /v1/realtime`, `Authorization: Bearer` ile (web
  geliştirme derlemesinde kurulmaz). `4003 token_expired` → token yenilenir, sessizce yeniden bağlanılır.
  `4001 session_ended` → oturum kapanmıştır, girişe dönülür. `rate_limited`
  çerçevesinde gönderim yavaşlatılır.

## Klasör yapısı

Tek Flutter paketi (ADR-0002):

```
lib/
  main.dart
  core/            oturum, API istemcisi (gen/ dahil), realtime, kuyruk,
                   güvenli depo, tema, bileşenler, çeviri, metin yardımcıları
  shell/           gezinme iskeleti, tayfa geçişi, derin linkler, modül kayıtları
  features/<özellik>/
    <özellik>.dart   tek dışa açık dosya
    data/            API çağrıları ve dönüştürme
    application/     notifier'lar ve servisler
    presentation/    ekranlar ve widget'lar
  l10n/app_tr.arb    çeviri şablonu (tr); app_en.arb İngilizce
tool/              OpenAPI üreticisi, kural betiği
test/              lib/ ile aynı yapı
```

- `core/` özellik veya `shell/` import edemez; bir özellik başka bir
  özelliğin yalnızca `<özellik>.dart` dosyasını import edebilir; döngü yok.
- Tayfa modülleri (`announcements`, `events`, `qa`, `polls`) ve etkinlik
  türleri kayıtla eklenir; görünürlüğe sunucunun `modules` alanı karar verir.

## Kodlama kuralları

- **Durum ve DI (ADR-0001):** Riverpod 3; yalnızca `Notifier` /
  `AsyncNotifier` / `StreamNotifier` ve `Provider`; kod üretimi yok; tayfaya
  bağlı durum `family(tayfaId)` + `autoDispose`; kalıcı servisler açıkça
  `keepAlive`; widget'ta iş mantığı yok; oturum kapanınca kullanıcıya bağlı
  her provider sıfırlanır; `ProviderObserver` yalnızca provider adı ve hata
  türünü loglar.
- **Gezinme (ADR-0003):** `go_router`, dört sabit sekme (Tayfa, Sohbet,
  Keşfet, Profil; ADR-0030) `StatefulShellRoute` ile; bildirimler üst
  çubuktaki zilden açılır; tayfaya bağlı adresler
  `/t/<tayfaId>/…`; adresteki kimlik girdi kabul edilir.
- **Tema (ADR-0004):** Material 3 + `TayfamColors` / `TayfamSpacing` /
  `TayfamRadii` / `TayfamMotion` token'ları; ekranlarda sabit renk, boşluk,
  yarıçap yok; font gömülü (`google_fonts` yok); açık ve koyu tema; tayfa ana
  sayfasının üst bölümü mor; bileşenler tanıtım sayfasındaki kartlarla aynı.
- **API (ADR-0005):** bütün istekler tek `ApiClient`'tan; uç ve modeller
  `lib/core/api/gen/` altında üretilir, elle düzenlenmez; token yalnızca
  `SessionStore`'da; yenileme tek uçuşta; problem `type` → `ProblemType`
  → çeviri anahtarı, `title`/`detail` gösterilmez.
- **Diske yazma (ADR-0006):** token ve kullanıcı ayarları dışında hiçbir
  içerik diske yazılmaz; önbellek ve çevrimdışı kuyruk yalnızca bellekte.
- **WebSocket (ADR-0007):** tek bağlantı `core/realtime/`'da; mesaj bağlantı
  açıkken WebSocket'ten, değilse aynı `client_request_id` ile REST'ten;
  çerçeve içeriği loglanmaz.
- **Metin (ADR-0008):** `gen_l10n` ve ARB; kodda sabit kullanıcı metni yok;
  arayüzde `toUpperCase`/`toLowerCase` yok; aramada `aramaMetni()`,
  tekillikte `turkceKucukHarf()`.
  İstisna: katalogdaki tür, ilgi alanı ve alan adları sunucudan gelir ve
  `labels` haritasından etkin dile göre (yoksa `tr`) gösterilir (ADR-0024 §2,
  ADR-0035).
- **Çift dil (ADR-0035):** Arayüz Türkçe ve İngilizcedir; **her geliştirme iki
  dille yapılır.** Her yeni ARB anahtarı aynı PR'da hem `lib/l10n/app_tr.arb`'ye
  (açıklamasıyla) hem `lib/l10n/app_en.arb`'ye (açıklamasız) eklenir; yer
  tutucular ve plural/select yapısı iki dilde aynıdır (CI: `arb-eslesme`).
  İngilizce metin ADR-0035'teki sözlüğe ve tona uyar ("tayfa" çevrilmez). Push
  metni değişince `tool/kurallar/bin/android_metinleri.dart` ve
  `ios_metinleri.dart` yeniden çalıştırılır. Sitedeki (`site/`) her sayfanın
  İngilizce karşılığı da güncellenir; yasal metinlerde bağlayıcı olan Türkçedir.
- **Bağımlılık:** her yeni paket PR'da gerekçelenir (kesin kural 8);
  ADR'lerde adı geçen paketler: `flutter_riverpod`, `go_router`, `http`,
  `flutter_secure_storage`, `web_socket_channel`, `flutter_localizations`,
  `intl`; geliştirmede `yaml`.

- **Platform (ADR-0011):** yalnızca Android ve iOS; web derlemesi yalnızca
  geliştirme için, yayınlanmaz; `kIsWeb` dalları en az tutulur.

Karar verilmemiş bir konuda kod yazılmaz; önce ADR.

## Arayüz ve kullanıcı deneyimi

UI/UX işi mimarinin parçasıdır; ekran akışları, bileşenler ve tasarım
kuralları da soru-cevapla alınır ve ADR'ye yazılır.

- **Kaynak sırası.** Proje dokümanı `tayfam/11-marka-ve-tasarim.md` (Tropik
  palet, tipografi, logo, ton), `docs/tasarim/` ve bu repodaki ADR'ler
  bağlayıcıdır. `ui-ux-pro-max` skill'i (`.claude/skills/ui-ux-pro-max/`)
  erişilebilirlik, dokunma, düzen, hareket ve Flutter'a özgü uygulama için
  **danışma kaynağıdır**; önerisi bu kaynaklardaki bir kararla çelişirse
  onlar geçerlidir, çelişki platform sahibine söylenir. Skill'in ürettiği palet veya
  font önerisi onaysız uygulanmaz.
- **Ne zaman kullanılır.** Ekran, bileşen, akış veya tema işinde; arama
  yaparken `--stack flutter` ve ilgili `--domain` kullanılır. Bir arayüz
  PR'ı açılmadan önce skill'in `references/pro-rules.md`'deki teslim öncesi
  kontrol listesinden geçirilir.
- **Gizlilik.** Skill aramalarına kullanıcı verisi veya iç bilgi yazılmaz.
  `--persist` ve `--force` platform sahibinin onayı olmadan kullanılmaz.

## Test beklentileri

Ayrıntı ADR-0009'da. Özet:

- Her PR testleriyle gelir; testlerde gerçek ağ yoktur.
- Her ekran açık ve koyu temada, 2× yazı ölçeğinde widget testiyle gelir.
- Token yenileme, hata `type` eşlemesi, derin link ayrıştırma ve çevrimdışı
  kuyruk birim testleriyle korunur.
- Hata düzeltmesi, hatayı yeniden üreten bir testle gelir.

## İş akışı

- Her iş bir GitHub issue'dur. Bir oturum yalnızca bir issue üzerinde çalışır.
- Dal adı: `<tür>/<kısa-açıklama>` (`feat/giris-ekrani`, `fix/token-yenileme`).
- Commit mesajları Conventional Commits biçimindedir (`feat:`, `fix:`,
  `docs:`, `refactor:`, `test:`, `chore:`).
- PR şablonundaki her başlık doldurulur.
- **Dallar (ADR-0029):** iş PR'ları **`dev`'e** açılır ve squash ile
  birleşir; `dev`'e birleşmede hiçbir dağıtım yoktur, yalnızca CI. `main`
  prod'dur: yalnızca `dev` → `main` sürüm PR'ıyla, **merge commit** ile
  ilerler; `main`'e her birleşme Play kapalı test kanalına ve (site
  değiştiyse) tayfam.app'e gider, `vX.Y.Z` etiketi otomatik atılır.
  `dev` varsayılan daldır.
- **`dev`'e ve `main`'e doğrudan push yapılmaz.** İkisi de kural setiyle
  korunur (Tayfam-Api ADR-0010 ile aynı model: PR zorunlu, CI geçmeden
  birleştirme yok, force push ve silme yok, bypass yok, onay zorunluluğu
  yok). `main`'e `dev` dışından PR açılmaz; CI'daki `kaynak-dal` kontrolü
  düşer.
- **Sürüm PR'ı:** önce `dev`'de `pubspec.yaml` `X.Y.Z` artırılır (CI'daki
  `surum-numarasi` denetler), sonra `dev` → `main` PR'ı açılır. Mimari
  oturumu, platform sahibinin sohbetteki onayıyla birleştirir ve PR
  açıklamasına "Sohbette onaylandı" yazar. Adımlar:
  `docs/runbooks/surum-cikarma.md`. Etiket elle atılmaz.
- **CI geçmeden hiçbir PR birleştirilmez.**
- **Platform sahibinin işi en aza indirilir.** Yalnızca platform sahibinin
  yapabileceği işler (mağaza ve Firebase konsolu, imzalama anahtarı, hesap
  ayarları), yapılabilecek her şey önceden hazırlandıktan sonra tek bir
  listede, kopyalanıp uygulanabilir halde istenir. Aynı şey iki kez istenmez.
- **Hassas alanlar** (`.github/CODEOWNERS`'taki yollar) değiştiren PR'ları
  yalnızca platform sahibi birleştirir. Bu PR'ları açarken açıklamaya
  "Hassas alan" etiketini ve hangi alana dokunduğunu yaz.
- **Pilot öncesi esneme (süreli, Tayfam-Api ADR-0010 ile aynı):** İlk gerçek
  kullanıcı verisine kadar mimari oturumu hassas alanların çoğunu
  birleştirebilir: CI tamamen yeşil olmalı, içerik platform sahibiyle sohbette
  konuşulmuş olmalı ve PR açıklamasında "Sohbette onaylandı" notu bulunmalıdır.
  `.github/`, imzalama yapılandırması ve `CLAUDE.md` her zaman yalnızca
  platform sahibine kalır. Pilottan önce bu madde kaldırılır.
- Mimari bir kararı değiştiren PR, yeni bir ADR ekler.

## Komutlar

```sh
flutter pub get --enforce-lockfile   # bağımlılıklar (pubspec.lock'a birebir)
flutter gen-l10n                     # çeviri kodu
dart format lib test tool            # biçim (CI farkı reddeder)
flutter analyze --fatal-infos        # analiz
flutter test                         # testler
# Sözleşme değişince API istemcisini yeniden üret (SOURCE'taki commit'le):
dart run tool/openapi_gen/bin/openapi_gen.dart --spec <gateway.yaml> --out lib/core/api/gen
```
