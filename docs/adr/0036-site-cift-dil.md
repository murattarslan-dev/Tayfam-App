# ADR-0036: Site çift dil (tayfam.app, Türkçe + İngilizce)

- **Durum:** Kabul edildi (platform sahibi, 2026-12-02: "Site için de en/tr
  seçimi ekle; böylece aydınlatma metni sayfası da İngilizce
  görüntülenebilir olsun." Aşağıdaki düzeni koordinatör ve bu oturum
  seçti; platform sahibi aksini söylerse değişir.)
- **Tarih:** 2026-12-02
- **Karar veren:** Murat Arslan
- **İlgili:** [ADR-0012](0012-giris-ve-kayit-akisi.md) §4,
  [ADR-0013](0013-tanitim-sitesi.md) (bu ADR ile genişledi),
  [ADR-0035](0035-cift-dil-tr-en.md) §8 (site maddesi bu ADR ile
  kapandı); T-65, bu repoda #378

## Bağlam

Uygulama tr + en çift dillidir (ADR-0035). ADR-0035 §8 siteyi ve yasal
metinleri Türkçe bırakmış, İngilizce arayüzden açılan bağlantıların Türkçe
sayfayı gösterdiğini not etmişti. Platform sahibi sitenin, özellikle
aydınlatma metninin İngilizce de okunabilmesini istedi.

Sınırlar: site JavaScript içermez, Pages Function yoktur (ADR-0013 §3);
uygulama ve mağaza kayıtları mevcut Türkçe adreslere bağlıdır.

## Karar

### 1. Düzen

- Türkçe sayfalar olduğu yerde kalır; **adresleri değişmez**.
- İngilizce karşılığı aynı yolun **`/en/` önekli** hâlidir:
  `/en/`, `/en/hesap-silme/`, `/en/cocuk-guvenligi/`,
  `/en/yasal/aydinlatma-metni/<sürüm>/`,
  `/en/yasal/kullanim-kosullari/<sürüm>/`. Yol adları çevrilmez; böylece
  iki dilin eşleşmesi mekanik ve denetlenebilirdir.
- İngilizce kısa adresler (`_redirects`, 302):
  `/en/privacy`, `/en/terms`, `/en/account-deletion`, `/en/child-safety`.
  Türkçedeki `/gizlilik`, `/kullanim-kosullari` gibi, mağazaya ve OAuth
  ekranlarına verilecek sabit adreslerdir.
- Davet, QR ve referans linkleri (`/davet`, `/q`, `/r/*`) dilsizdir; tek
  adres, iki dil (mağaza sayfası cihaz diline göre açılır).
  *Not (T-44, 2026-12-07):* Bu linkler artık Türkçe `/indir/` sayfasına
  gider (TR | EN bağlantısıyla; İngilizcesi `/en/indir/`); otomatik dil
  seçimi yine yok (ADR-0013 Notlar 2026-12-07).

### 2. Dil seçimi ve işaretleme

- Her sayfanın üst bilgisinde **TR | EN** bağlantısı (karşılık gelen
  sayfaya; etkin dil `aria-current="page"`). Yalnızca bağlantıdır.
- **Otomatik yönlendirme yok:** tarayıcı diline (`Accept-Language`) göre
  yönlendirme Pages Function ister (ADR-0013 §3); Cloudflare Pages
  `_redirects` dil koşulu desteklemez.
- `<html lang="tr|en">`; her eşli sayfada
  `<link rel="alternate" hreflang="tr|en|x-default">` (x-default = Türkçe).
  `href`'ler tam adresle (`https://tayfam.app/…`) yazılır; Google hreflang
  için tam adres önerir. Site denetimi (`denetle.py`) `<link>` ile dış
  adrese yalnızca Google Fonts için izin verir; tek istisna
  `<link rel="alternate|canonical">` öğesinde `https://tayfam.app`'tir (bu
  öğe bir şey yüklemez) ve adresin yolu iç bağlantı gibi denetlenir.
  *Not (T-66, #385, 2026-12-02):* İlk sürümde `href`'ler kök göreliydi, istisna
  `.github/` değişikliği olduğu için platform sahibine bırakılmıştı;
  platform sahibinin bu tur için verdiği yetkiyle eklendi.

### 3. Bağlayıcı metin Türkçedir

- İngilizce yasal sayfalar **çeviridir**. Her birinin başında:
  "This is a translation provided for convenience. The Turkish version is
  the legally binding text; in case of conflict, the Turkish version
  prevails." ve Türkçe aslına bağlantı. Aynı not hesap silme ve çocuk
  güvenliği sayfalarında da vardır.
- Çeviri hukuki dilde, resmî "you" ile, anlamı birebir korur; ekleme ve
  çıkarma yapılmaz. KVKK terimleri: veri sorumlusu → data controller, açık
  rıza → explicit consent, meşru menfaat → legitimate interest, Kurul →
  the Personal Data Protection Board, md. 11 → Article 11 of Law No. 6698
  (KVKK). "Tayfa" çevrilmez (ilk geçişte "tayfa (group)"); diğer terimler
  ADR-0035 sözlüğündeki gibidir. Hukuki bent harfleri (md. 5/2 (a)–(f),
  "(ç)" dahil) Kanun'daki gibi kalır.

### 4. Sürüm politikası

- Çeviri, **aynı sürümün** çevirisidir: sürüm numarası ve yürürlük tarihi
  aynen yazılır, aynı sürüm klasöründe durur. Çeviri yeni bir onay sürümü
  açmaz; sunucudaki `CONSENT_*_VERSION` değişmez.
- Yeni bir yasal sürüm yayımlanırken İngilizcesi **aynı PR'da** eklenir ve
  `/en/privacy` ya da `/en/terms` satırı Türkçe kısa adresle birlikte
  değişir (test zorunlu kılar, §6).
- Eski sürümler geriye dönük çevrilmez. Uygulama İngilizce arayüzde
  sürümlü adresi `/en/` önekiyle açtığından, çevirisi olmayan her eski
  sürüm için `_redirects`'te `/en/yasal/<metin>/<sürüm>` (sondaki `/`
  olan ve olmayan) → Türkçe aslı satırı bulunur. Pages'te yönlendirme var
  olan sayfayı gölgeler; bu satırlar yalnızca çevirisi olmayan sürümler
  içindir.
- Türkçe yayımlanmış sürüm sayfalarına eklenen dil bağlantısı ve
  `hreflang` metnin içeriği değildir; ADR-0013 §4'teki "yayımlanan sürüm
  değişmez" kuralı metin içeriği içindir. Eski sürüm sayfalarına
  dokunulmadı.

### 5. Uygulama içi bağlantılar

- Yasal metin adresleri uygulamada Türkçe kurulur (`hukukiMetinAdresi`,
  `guncelHukukiMetinAdresi`). Dile göre seçim **tek yerde**:
  `dildekiSiteAdresi(adres, SiteDili)` (`lib/features/hesap/data/
  hukuki_metinler.dart`), `disBaglantiyiAc` içinde, etkin arayüz dilinden
  (`SiteDili.of(Localizations.localeOf(context))`) çağrılır. Böylece
  giriş, kayıt, yeniden onay, yaş engeli ve Profil → Gizlilik'teki
  bağlantıların hepsi İngilizce arayüzde İngilizce sayfayı açar.
- Eşleme: `/yasal/...` → `/en/yasal/...`; `/gizlilik` → `/en/privacy`;
  `/kullanim-kosullari`, `/kosullar` → `/en/terms`; `/hesap-silme` →
  `/en/account-deletion`; `/cocuk-guvenligi` → `/en/child-safety`. Başka
  alan adı, şema, port ya da yol olduğu gibi kalır (davet/QR/referans).
- Onay kaydı değişmez: kullanıcı İngilizce okusa da onayladığı sürüm
  aynıdır (§4).

### 6. Denetim

`test/site/site_dil_eslesmesi_test.dart` (CI'daki `flutter test`;
`.github/` değişmedi):

- her Türkçe sayfanın `/en/` karşılığı var; yoksa yalnızca eski yasal
  sürüm olabilir ve iki biçimli Türkçe yönlendirmesi vardır;
- her İngilizce sayfanın Türkçesi var ve bir yönlendirme onu gölgelemiyor;
- eşli sayfalarda `lang`, `hreflang` ve TR | EN bağlantısı;
- `/gizlilik`, `/kullanim-kosullari`, `/kosullar`'ın gösterdiği güncel
  sürümün İngilizcesi var ve `/en/privacy`, `/en/terms` aynı sürüme
  gidiyor;
- İngilizce yasal sayfada çeviri notu, Türkçe aslına bağlantı ve aynı
  sürüm;
- uygulamanın İngilizcede açacağı her adres sitede bir sayfaya ya da
  yönlendirmeye çıkıyor.

Kırık bağlantı, betik ve başlık denetimi mevcut site denetimidir
(ADR-0013 §5).

## Gerekçe

- `/en/` öneki ve çevrilmemiş yol adları, eşleşmeyi tek kuralla
  denetlenebilir kılar ve uygulamanın sürümlü adresi kurmasını basit
  tutar.
- Türkçe adreslerin değişmemesi, mağaza kayıtlarını ve yayımlanmış
  uygulama sürümlerini bozmaz.
- KVKK aydınlatma yükümlülüğü Türkçe metinle yerine getirilir; çevirinin
  bağlayıcı olmadığını açıkça yazmak iki metin arasındaki olası farkın
  riskini Türkçe metne bırakır.

## Sonuçlar

- Yeni dosyalar: `site/en/**` (5 sayfa), `test/site/`.
- Değişen: `site/_redirects`, Türkçe sayfaların üst bilgisi ve `<head>`'i
  (dil bağlantısı, hreflang), `disBaglantiyiAc`.
- Hassas alan: `site/` (CODEOWNERS), `docs/adr/`.
- Her yeni site sayfası ve yasal sürüm iki dilde gelir.

## Değerlendirilen alternatifler

- **Tarayıcı diline göre otomatik yönlendirme:** Pages Function ister;
  ADR-0013 §3 ile çelişir.
- **Çevrilmiş yol adları** (`/en/privacy-notice/2026-11-27/`): okunaklı,
  ama eşleşme tablosu ister ve uygulamanın adres kurmasını karmaşıklaştırır;
  okunaklılık kısa adreslerle sağlandı.
- **Eski sürümleri de çevirmek:** kullanılmayan metne emek; Türkçe aslına
  yönlendirme yeterli.
- **İngilizceyi ayrı onay sürümü saymak:** iki dilde ayrı onay kaydı ve
  sunucu değişikliği ister; bağlayıcı metin tek (Türkçe) kaldığı için
  gereksiz.
