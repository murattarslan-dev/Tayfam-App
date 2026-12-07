# ADR-0013: Tanıtım sitesi (tayfam.app) bu repoda, CI ile Cloudflare Pages'e

- **Durum:** Kabul edildi
- **Tarih:** 2026-11-10
- **Karar veren:** Murat Arslan
- **İlgili:** [ADR-0009](0009-test-ci-ve-ios.md), [ADR-0011](0011-yalnizca-mobil.md), [ADR-0012](0012-giris-ve-kayit-akisi.md); Notion: Tasarım Standartları "Web güvenliği (tanıtım sayfası)", Mağaza Sayfası, Proje Planı §8 "Web"

## Bağlam

tayfam.app, Cloudflare Pages'te yayında olan statik bir tanıtım sayfasıdır.
Kaynağı iki repoda da yoktur; yayın elle yapılmıştır. Siteye yakında şunlar
eklenecek:

- sürümlü hukuki metin sayfaları (ADR-0012),
- Play'in istediği gizlilik politikası ve hesap silme sayfaları,
- davet ve referans linklerinin karşılama sayfaları,
- uygulama linklerini doğrulayan `/.well-known/assetlinks.json` ve
  `apple-app-site-association`.

Platform sahibi site için ayrı bir repo istemiyor.

## Karar

1. **Kaynak:** Tayfam-App'in `main` dalında `site/` klasörü. Ayrı dal ya
   da ayrı repo yok. main'in kural seti (PR, CI) site için de geçerlidir.
2. **Hassas alan:** `site/` CODEOWNERS'a eklenir. Bunun iki nedeni var:
   - `site/.well-known/` uygulamanın imza parmak izini ve kimliğini
     (`com.murattarslan.tayfam`) taşır.
   - Davet linkinin açıldığı alan adı oltalama için değerlidir.
3. **Kurallar (Tasarım Standartları):**
   - Sayfa JavaScript içermez.
   - Güvenlik başlıkları `site/_headers` ile verilir: sıkı CSP,
     X-Content-Type-Options, Referrer-Policy, Permissions-Policy, HSTS,
     çerçeveye gömülme yasağı.
   - Dış kaynak olarak yalnızca Google Fonts kullanılır, o da gömülü
     fonta geçilince kalkar.
4. **Hukuki metinler:**
   - Onaylanan sürümler değişmez sayfalardır:
     `site/yasal/aydinlatma-metni/<sürüm>/` ve
     `site/yasal/kullanim-kosullari/<sürüm>/`.
   - `/gizlilik` en son aydınlatma metni sürümüne yönlendirir (`_redirects`).
   - Yayımlanmış bir sürümün içeriği değiştirilmez; değişiklik yeni sürümdür
     ve sunucudaki `CONSENT_*_VERSION` ile birlikte ilerler.
5. **CI:**
   - `site/**` değişen PR'larda bir `site` işi çalışır. Denetledikleri:
     HTML geçerliliği, iç bağlantılar, `<script>` olmaması, `_headers`'ta
     zorunlu başlıklar, `.well-known` dosyalarının JSON geçerliliği.
   - Yayın ayrı bir iş akışıdır: yalnızca `main`'e push'ta ve `site/**`
     değiştiğinde çalışır, yalnızca main'e açık `cloudflare-pages` GitHub
     ortamını kullanır, `cloudflare/wrangler-action` (SHA ile sabit) ile
     `wrangler pages deploy site` çalıştırır.
   - PR'lardan yayın ya da önizleme yoktur.
6. **Token:**
   - Yalnızca "Account → Cloudflare Pages → Edit" yetkili bir Cloudflare
     API token'ı kullanılır. Token o ortamın secret'ıdır
     (`CLOUDFLARE_API_TOKEN`); hesap kimliği ve proje adı değişkendir.
   - Bu yetki tek projeyle sınırlanamaz; hesaptaki bütün Pages projelerini
     kapsar. Bu bilerek kabul edildi.
   - Token'a süre sınırı ve IP kısıtı konmaz (GitHub runner IP'leri
     değişir). Yılda bir yenilenir.

## Gerekçe

- Ayrı bir dal kendi kural setini ister. Kurulmazsa koruması zayıf kalır.
- Uygulama linki doğrulama dosyaları ve hukuki metinler uygulamayla birlikte
  değişir; aynı PR'da ve aynı incelemede gitmeleri tutarlılığı korur.
- Yayının GitHub Actions'tan yapılması, yayından önce CI'ı şart koşar.

## Sonuçlar

- `site/` klasörü Flutter derlemesine girmez. Kural betiği ve Flutter
  analizi `site/`'a bakmaz.
- Platform sahibinin işleri (bir kez):
  - Cloudflare token'ı,
  - GitHub'da `cloudflare-pages` ortamı ve secret/değişkenleri,
  - mevcut site dosyalarının repoya alınması için iletilmesi.
- `CLAUDE.md`'deki "web istemcisi yok" ilkesi değişmez; site uygulama
  değildir.

## Değerlendirilen alternatifler

- **Ayrı bir `site` dalı:** platform sahibinin ilk önerisi. Ayrı kural seti
  gerektirdiği ve uygulamayla birlikte değişen dosyaları ayırdığı için
  klasör tercih edildi.
- **Ayrı repo:** platform sahibi istemedi.
- **Cloudflare'in Git bağlantısı:** GitHub'da token gerektirmez, ama yayın
  CI'a bağlı olmaz ve Cloudflare'in GitHub uygulamasına repo erişimi verir.

## Notlar

- **2026-11-11 (platform sahibi):**
  - **Davet ve referans linklerinin mağazaya yönlendirilmesi:**
    - Uygulama kuruluysa Android App Links linki tarayıcıyı açmadan
      uygulamada açar. Kurulu değilse `/davet` ve `/r/*` istekleri
      `_redirects` ile Play Store'daki uygulama sayfasına 302 ile gider.
    - Sayfada JavaScript yoktur (Tasarım Standartları).
    - Davet hedefindeki boş fragment, token'ın mağaza adresine taşınmasını
      önler. Kullanıcı uygulamayı kurduktan sonra davet linkine yeniden
      dokunur; token mağazaya ya da yükleme referansına verilmez.
    - Tarayıcıda açan herkes (iOS ve bilgisayar dahil) şimdilik Play'e
      gider. iOS gelince bir Cloudflare Pages Function ile `User-Agent`'a
      göre App Store ayrımı eklenir.
    - Eski `/davet` ve `/r/` karşılama sayfaları kaldırıldı.
  - **Aydınlatma metni:** `2026-11-08` sürümü pilot öncesi taslak sayılır ve
    yerinde düzeltildi:
    - yalnızca mobil uygulama,
    - giriş şimdilik yalnızca Google,
    - "varış bildirimi" terimi,
    - birebir mesajların uçtan uca şifreleme gelene kadar sunucuda şifreli
      saklanması,
    - "Profil → Hesabı sil" yolu,
    - OpenStreetMap aktarımı.

    Hukuki incelemeden sonraki metin yeni bir sürüm yolunda yayımlanır ve
    "yayımlanan sürüm değişmez" kuralı o sürümden itibaren uygulanır.
  - **Destek adresi:** `support@tayfam.app`. Yönlendirme Cloudflare Email
    Routing'dedir.
- **2026-11-12 (platform sahibi; PR #109):** Sitedeki "t" monogramı
  (favicon, uygulama ikonu görseli, üst ve alt bilgi logoları) yeni
  "Dörtlü" logoyla değişti; ana sayfadaki çizim animasyonu yerine
  uygulamanın açılışıyla aynı blok kurulumu kullanılır (yalnızca CSS,
  `prefers-reduced-motion`'a uyar; JavaScript yok, CSP değişmedi). Bkz.
  ADR-0004 Notlar 2026-11-12.
- **2026-11-13 (platform sahibi; PR #127, #128, #129):** Kullanım
  koşulları (`/yasal/kullanim-kosullari/2026-11-13/`) ve gözden geçirilmiş
  aydınlatma metni (`/yasal/aydinlatma-metni/2026-11-13/`; 2026-11-08
  sürümü "eski sürüm" notuyla yerinde) yayında. Sabit kısa adresler
  `/gizlilik`, `/kullanim-kosullari` (ve `/kosullar`) güncel sürüme 302
  ile yönlenir; Google/Apple OAuth ekranlarına ve mağazaya bunlar verilir,
  yeni sürümde yalnızca `_redirects` satırı değişir. Google Play'in Sosyal
  kategori şartı için `/cocuk-guvenligi/` (çocuk güvenliği standartları,
  indekslenebilir). Ana sayfa alt bilgisinde Gizlilik, Kullanım koşulları,
  Hesap silme ve Çocuk güvenliği bağlantıları. E-posta içeren sayfalar
  Cloudflare'in e-posta gizlemesini `<!--email_off-->` ile kapatır (CSP
  betiği engellediği için adres görünmüyordu). İletişim adresi her yerde
  `support@tayfam.app`; `kvkk@` yönlendirmesi yoktur. Ön inceleme ve
  hukukçuya kalanlar: Notion "Yasal Metinler Ön İncelemesi (2026-11-13)".
- **2026-11-27 (T-09, ADR-0034 §6):** iOS Universal Links için
  `/.well-known/apple-app-site-association` eklendi. Kapsam yalnızca
  `/davet`, `/q` ve `/r/*`; sorgu ve fragment kuralı yoktur, doğrulama
  uygulamadaki ayrıştırıcıdadır. Uzantısız dosya `_headers` ile
  `application/json` sunulur. `appIDs`'deki Team ID dosyaya doğrudan
  yazıldı (yayında yerine koyma yok): değer public'tir (AASA zaten herkese
  açık sunulur; ADR-0034 §2 "Public değerler repoda"), yerine koyma
  `.github/` değişikliği ve yayın işine ek bir adım isterdi. Team ID
  değişirse bu dosya ve GitHub'daki `APPLE_TEAM_ID` birlikte değişir.
  AASA, `Runner.entitlements` ve Android manifest'in aynı yolları
  kapsadığı `test/shell/derin_link/uygulama_linki_dosyalari_test.dart`
  ile sabitlenir. Uygulama kurulu değilken iOS'ta da şimdilik Play'e
  gidilir (yukarıdaki App Store ayrımı ayrı iş).
- **2026-12-02 (platform sahibi; T-65, #378):** Site çift dilli: İngilizce
  sayfalar aynı yolun `/en/` önekli hâlinde, kısa adresler `/en/privacy`,
  `/en/terms`, `/en/account-deletion`, `/en/child-safety`; her sayfada
  TR | EN bağlantısı ve `hreflang`, otomatik dil yönlendirmesi yok
  (JavaScript ve Pages Function yok kuralı aynen). İngilizce yasal metinler
  aynı sürümün çevirisidir, bağlayıcı metin Türkçedir. Ayrıntı:
  [ADR-0036](0036-site-cift-dil.md).
- **2026-12-07 (platform sahibi; T-44 ilk aşama):** iOS uygulaması App
  Store'da herkese açık yayında (`https://apps.apple.com/app/id6838638908`,
  bölgesiz adres). Platform sahibinin 2026-11-27 kararı (`tayfam/12-magaza-ve-yayin.md`
  §6) uygulandı:
  - Ana sayfada (`/`, `/en/`) Apple'ın resmî "App Store'dan İndirin" /
    "Download on the App Store" rozeti (`site/rozet/`, Apple'ın dosyası
    değiştirilmeden; 48 px yükseklik, çevresinde en az rozet yüksekliğinin
    dörtte biri boşluk). Google Play kapalı testte olduğu için Play
    bağlantısı yok, yerine "Android yakında" notu; Play herkese açık yayına
    geçince ikinci aşamada Play rozeti eklenir. Alt bilgideki yasal
    bağlantılar korunur.
  - Uygulama kurulu değilken açılan `/davet`, `/q` ve `/r/*` artık Play'e
    değil, mağaza düğmelerinin bulunduğu `/indir/` (`/en/indir/`) sayfasına
    302 ile gider. Davet ve QR hedefindeki boş fragment (`/indir/#`) token'ın
    yeni adrese geçmesini önler (yukarıdaki 2026-11-11 kuralı aynen). Sayfa
    "uygulamayı kurduktan sonra linke yeniden dokun" der. Yönlendirme dilsizdir
    (Türkçe sayfa, TR | EN bağlantısıyla; ADR-0036 §1).
  - 2026-11-11 notundaki "iOS gelince Pages Function ile `User-Agent`'a göre
    App Store ayrımı" **uygulanmadı**: tek statik sayfa her iki mağazayı
    gösterir, kullanıcı seçer. Site JavaScript'siz kalır, Pages Function
    yoktur (§3).
  - `test/site/site_magaza_test.dart` yönlendirmeleri, iki dildeki rozeti ve
    sitede Play bağlantısı olmamasını sabitler.
- **2026-12-07 (platform sahibi; T-44 ikinci aşama):** Platform sahibinin
  kararıyla ("Android için de Play linkini koy; bir hafta sonra o da
  açılacak, bir hafta dursun öyle problem yok") Google Play rozeti eklendi;
  uygulama Play'de henüz kapalı testte olduğundan bağlantı herkese açık
  yayına kadar (yaklaşık bir hafta) Play'de "bulunamadı" gösterebilir, bu
  bilerek kabul edildi.
  - Ana sayfa ve `/indir/` (tr, en): App Store rozetinin yanında Google'ın
    resmî "Google Play'den alın" / "Get it on Google Play" rozeti
    (`site/rozet/google-play-*.png`, Google'ın PNG'si değiştirilmeden),
    `https://play.google.com/store/apps/details?id=com.murattarslan.tayfam`
    adresiyle. Görünen yükseklik App Store rozetiyle aynı (48 px); PNG'nin
    kendi saydam boşluğu CSS'te negatif kenar boşluğuyla dengelenir. App
    Store önce gelir (Apple yönergesi). "Android yakında" notları kalktı;
    kapanış bölümündeki bağlantı `/indir/`'e gider. Alt bilgide Google ve
    Apple ticari marka notu.
  - `/davet`, `/q`, `/r/*` → `/indir/` yönlendirmeleri değişmedi.
  - `test/site/site_magaza_test.dart` "sitede Play bağlantısı yok" yerine
    iki dildeki Play rozetini, sırayı ve sitedeki her Play adresinin
    uygulamanın mağaza sayfası olduğunu denetler.
