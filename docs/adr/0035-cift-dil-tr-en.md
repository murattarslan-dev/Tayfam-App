# ADR-0035: Çift dil (Türkçe + İngilizce)

- **Durum:** Kabul edildi (platform sahibi, 2026-12-02: "Uygulamaya
  İngilizce dil desteği sağlansın; bundan sonra tüm geliştirmelerde çift
  dil (Türkçe + İngilizce) ile çalışacağız." Aşağıdaki varsayılanları
  koordinatör seçti; platform sahibi aksini söylerse değişir.)
- **Tarih:** 2026-12-02
- **Karar veren:** Murat Arslan
- **İlgili:** [ADR-0001](0001-durum-yonetimi-riverpod.md),
  [ADR-0006](0006-onbellek-ve-cevrimdisi-kuyruk.md),
  [ADR-0008](0008-ceviri-ve-yerel-ayar.md) (bu ADR ile genişledi),
  [ADR-0009](0009-test-ci-ve-ios.md),
  [ADR-0019](0019-push-bildirimleri.md),
  [ADR-0024](0024-dinamik-tur-katalogu-ve-bilesen-kaydi.md) §2,
  [ADR-0032](0032-simdi-baslat-istemci.md) §2; T-63, bu repoda #375

## Bağlam

ADR-0008 arayüzü tek dilde (`tr_TR`) kurdu, ama ikinci dilin sonradan
ekleneceğini öngördü: bütün metinler `app_tr.arb`'de, her anahtarın
çevirmen için açıklaması var, tarih/sayı biçimleri `intl` ile
`localeName`'e bağlı. Platform sahibi İngilizceyi ikinci dil olarak açtı ve
bundan sonraki her geliştirmenin iki dilde yapılmasını istedi.

## Karar

### 1. Desteklenen diller ve dil çözümleme

- Diller: **`tr`** (şablon) ve **`en`**. Bölge ayrımı yok (`tr`, `en`;
  `en_GB`/`tr_CY` aynı dile düşer).
- Cihaz dili Türkçeyse Türkçe, **diğer her dilde İngilizce**
  (`varsayilanDil = en`). Cihazın tercih listesinde sırayla bakılır; ilk
  Türkçe ya da İngilizce dil seçilir, hiçbiri yoksa İngilizce
  (`core/ceviri/dil_tercihi.dart`, `dilCoz`). Android (7+) ve iOS da yerel
  kaynakları aynı biçimde, tercih listesindeki ilk desteklenen dille
  seçer; böylece push metinleri arayüzle aynı dile düşer.
- `MaterialApp`: `supportedLocales` gen_l10n'in ürettiği liste,
  `localeListResolutionCallback` = `dilCoz`, `locale` kullanıcının
  seçimi (Sistem iken `null`). `flutter_localizations` delegeleri
  `AppLocalizations.localizationsDelegates` içindedir.

### 2. Uygulama içinde dil seçimi

- Profil → Uygulama kartında tema seçicinin altında **"Dil: Cihaz dili /
  Türkçe / English"** (`DilSecici`). Dil adları her dilde kendi adıyla
  (endonim) yazılır.
- Seçim `dilTercihiProvider`'da (`Notifier`, kalıcı; ADR-0001 kural 4) ve
  cihazda güvenli depoda tek bir değer olarak (`tayfam.dil`: `sistem` /
  `tr` / `en`) saklanır: ADR-0006'nın "kullanıcı ayarları" istisnası,
  tema seçimiyle aynı model. Web geliştirme derlemesinde yalnızca bellek.
  Oturum kapanınca silinmez (cihaza aittir, kişisel veri değildir).
- **Sunucuya gönderilmez** (bu ADR'de). Kullanıcının `locale` alanı ve
  sunucunun ürettiği metinlerin (e-posta vb.) dili ayrı iştir.

### 3. Çeviri dosyaları ve yeni anahtar kuralı

- `lib/l10n/app_tr.arb` şablondur; `lib/l10n/app_en.arb` her anahtarın
  İngilizcesini taşır.
- **Her yeni ARB anahtarı iki dosyaya birden, aynı PR'da eklenir.**
  `@açıklama` yalnızca şablonda yazılır (çevirmenin bağlamı orası);
  İngilizce dosyada `@anahtar` girdisi olmaz, yalnızca `@@locale`.
- Yer tutucular ve `plural`/`select` argümanları iki dilde aynıdır;
  `select` durumları birebir aynıdır. `plural` durumları dile göre
  değişebilir (İngilizcede `one`), `other` her zaman vardır.
- Türkçe dilbilgisine bağlı kod tarafı ekleri dile göre seçilir (ör.
  Şimdi başlat'ın varsayılan başlığı `{ad}{ek} {tur}`: Türkçede
  `ilgiEki`, İngilizcede `'s`; `iyelikEki`).
- `l10n.yaml`: `untranslated-messages-file: build/l10n_cevrilmemis.json`
  (gen_l10n'in kendi raporu; `build/` commit edilmez).

### 4. Katalog metinleri (`labels`)

Tür, ilgi alanı ve alan adları sunucudan `labels` (dil → metin) olarak
gelir (ADR-0024 §2). İstemci **etkin dili, yoksa `tr`'yi, o da yoksa
sözlükteki ilk boş olmayan metni** gösterir (`katalogAdi`). Katalogdaki
İngilizce metinlerin girilmesi ayrı iştir (Api/panel); o zamana kadar
İngilizce arayüzde katalog adları Türkçe görünür.

### 5. Tarih, sayı ve Türkçe metin işleme

- Tarih, saat ve sayılar `intl` ile etkin dile göre (`m.localeName`);
  kodda sabit `tr_TR` yoktur. Göreli zaman ICU kalıplarıyla iki dilde.
- Ondalık ayraç çeviri dosyasındadır (`katalog_ondalik_ayraci`: tr `,`,
  en `.`); süre ve ölçüm girişleri ikisini de kabul eder.
- `turkceKucukHarf()` tekillik ve Tayfam-Api `name_normalized` eşdeğeri
  için aynen kalır (içerik İngilizce arayüzde de Türkçe olabilir).
- **Arama** ("içeriyor mu") için yeni `aramaMetni()`: `turkceKucukHarf`
  ardından `ı` → `i`. Gerekçe: `turkceKucukHarf("Italian")` = `ıtalian`
  olduğundan İngilizce arayüzde "ital" araması bulmuyordu. Tür, kişi,
  dil, etiket önerisi ve ders/konu aramaları buna geçti; tekillik
  karşılaştırmaları `turkceKucukHarf`'ta kaldı.
- Profildeki dil listesi (`dilKodlari`) sabit sıradadır (sık kullanılanlar,
  sonra Türkçe adlara göre); İngilizce arayüzde de aynı sıra kullanılır.

### 6. Platform yerelleştirmesi ve push metinleri

- **Android:** `res/xml/locales_config.xml` (tr, en) ve manifestte
  `android:localeConfig` (Android 13+ sistem ayarlarında "Uygulama
  dili"). Push metinleri (`push_<tür>_title|body`) her dilin ARB'sinden
  üretilir: **`values/strings.xml` İngilizce (varsayılan)**,
  `values-tr/strings.xml` Türkçe. `resConfigs`/`localeFilters`
  eklenmedi (kütüphane kaynaklarının başka dilleri bir sonraki iş).
- **iOS:** `en.lproj/Localizable.strings` + `tr.lproj/Localizable.strings`
  (ikisi de ARB'den üretilir), `Info.plist`'te `CFBundleLocalizations`
  (tr, en), Xcode projesinde `developmentRegion = en` (desteklenmeyen
  dilde İngilizce) ve `Localizable.strings` varyant grubunda `en`.
- Üretim: `dart run tool/kurallar/bin/android_metinleri.dart` ve
  `.../ios_metinleri.dart` bütün `lib/l10n/app_<dil>.arb` dosyalarını
  işler.
- **Bilinen sınır:** Uygulama kapalıyken gelen push'un metnini işletim
  sistemi seçer: iOS'ta cihaz dili, Android 13+'ta sistemdeki uygulama
  dili (yoksa cihaz dili). Uygulama içindeki seçim bunu değiştirmez; dil
  seçicinin altında kısa bir not bunu söyler. Android bildirim kanallarının
  adları da sistem ayarlarında göründüğü için push metinleri gibi cihaz
  diliyle (`dilCoz`) kurulur.

### 7. Denetim (CI)

`tool/kurallar`'a **`arb-eslesme`** kuralı eklendi (CI'daki `kurallar`
işi; `.github/` değişmedi): her dil dosyası şablondaki her anahtarı
taşır, fazladan anahtar ve `@açıklama` taşımaz; yer tutucular,
`plural`/`select` argümanları, `select` durumları ve `plural`'da `other`
denetlenir (ICU okuyucu: `tool/kurallar/src/icu.dart`).
`android-metinleri` ve `ios-metinleri` kuralları her dil için ayrı dosyayı
denetler.

### 8. Kapsam dışı (şimdilik Türkçe kalanlar)

- Yasal metinler (Aydınlatma Metni, Kullanım Koşulları) ve tanıtım sitesi
  (`site/`): Türkçe kalır; İngilizce arayüzden açılan bağlantılar Türkçe
  sayfayı gösterir. Ayrı iş.
  **2026-12-02:** [ADR-0036](0036-site-cift-dil.md) ile kapandı; site
  ve yasal metinlerin İngilizcesi var, İngilizce arayüz İngilizce sayfayı
  açar (bağlayıcı metin Türkçe).
- Mağaza sayfaları (Play/App Store listesi, ekran görüntüleri): ayrı iş.
- Sunucudan gelen katalog metinlerinin İngilizcesi, panel formlarında iki
  dil, kullanıcı `locale` alanı: Tayfam-Api / panel işleri.

### Çeviri sözlüğü (ek)

İngilizce metinler kısa, samimi ve "you" ile yazılır (Tayfam'ın sıcak
tonu). Temel terimler:

| Türkçe | İngilizce | Not |
| --- | --- | --- |
| Tayfa / tayfalar | tayfa / tayfas | Ürün kavramı, çevrilmez; karşılama ve boş durumlarda "tayfa (your crew)" |
| Tayfam | Tayfam | Marka |
| Keşfet | Discover | Sekme |
| Sohbet | Chat | Sekme |
| Profil | Profile | Sekme |
| Bildirimler | Notifications | |
| Etkinlik | Event | |
| Anlık etkinlik | Instant event | |
| Şimdi başlat | Start now | |
| Duyuru | Announcement | |
| Soru-cevap | Q&A | |
| Anket | Poll | |
| Gizli anket | Private poll | |
| Kanal | Channel | |
| Birebir (mesaj) | Direct (message) | |
| Mesaj isteği | Message request | |
| Katılım (etkinlik cevabı) | RSVP | |
| Geliyorum / Belki / Gelmiyorum | Going / Maybe / Not going | |
| Bekleme listesi | Waitlist | |
| Kontenjan | Capacity / spots | |
| Varış bildirimi, "Geldim" | Check-in, "I'm here" | |
| Buluşma noktası | Meeting point | |
| Organizatör | Organizer | |
| Yönetici / Moderatör / Üye | Admin / Moderator / Member | |
| Yönetim | Admins | |
| Katılım isteği | Join request | |
| Davet linki / tayfa kodu | Invite link / tayfa code | |
| Referans kodu | Referral code | |
| Şikâyet | Report | |
| Sustur / Banla | Mute / Ban | |
| Arşivlendi / Askıya alındı | Archived / Suspended | |
| Güvenlik kişisi | Safety contact | |
| Döndüm | I'm back | Güvenlik kişisi ve yoklama |
| Yoklama; Çıktım | Roll call; Heading out | |
| Boş vaktin; Boşum / boş gün | Free time; I'm free / free day | |
| Rozet | Badge | |
| İstatistik | Stats | |
| Günlük (bileşen) | Log | |
| Ölçüm / Hedef / Derece | Measurement / Goal / Ranking | |
| Yazboz / masa / el | Scoreboard / table / round | |
| Eşleşme ağacı / kura / bay | Bracket / draw / bye | |
| Ortak eşya, ödünç | Shared items, loan / borrow | |
| Garaj | Garage | |
| Materyal / Soru havuzu | Material / Question pool | |
| Günün içeriği | Daily pick | |
| Albüm | Album | |
| Aydınlatma Metni / Kullanım Koşulları | Privacy Notice / Terms of Use | |
| Uçtan uca şifreli | End-to-end encrypted | |
| Cihaz bağla | Link a device | |
| İl / ilçe | Province / District | |
| Vazgeç | Cancel (bağlama göre "Never mind", "Discard") | |

## Gerekçe

- Altyapı (ADR-0008) zaten ikinci dile hazırdı; yeni bağımlılık
  gerekmedi (`flutter_localizations`, `intl`, `flutter_secure_storage`
  zaten var).
- Desteklenmeyen dillerde İngilizce, Türkçe bilmeyen kullanıcı için daha
  anlaşılır bir varsayılandır.
- Anahtar eşleşmesini CI'da denetlemek, "bundan sonra çift dil" kararının
  unutulmasını engeller; mevcut kural betiğine eklendiği için `.github/`
  hassas alanına dokunmak gerekmedi.

## Sonuçlar

- Yeni dosyalar: `lib/l10n/app_en.arb`, `lib/core/ceviri/dil_tercihi.dart`,
  `tool/kurallar/src/icu.dart`, `android/app/src/main/res/values-tr/`,
  `android/app/src/main/res/xml/locales_config.xml`,
  `ios/Runner/en.lproj/`.
- Hassas alanlar: `android/app/src/main/AndroidManifest.xml`,
  `ios/Runner/Info.plist` (ve Xcode projesi).
- Testler: dil çözümleme, seçimin kalıcılığı, katalog `labels` seçimi,
  arama katlaması, `arb-eslesme` kuralı; uygulama ve profil ekranı
  İngilizcede açık/koyu temada 2× yazıyla.
- Her yeni metin iki dilde yazılır; PR incelemesinde İngilizce metnin
  tonu sözlüğe göre denetlenir.

## Değerlendirilen alternatifler

- **Cihaz dili desteklenmiyorsa Türkçe:** Türk kullanıcıların çoğu Türkçe
  cihaz kullanır; yabancı dilli kullanıcıya Türkçe arayüz daha az
  anlaşılır.
- **Dil seçimini sunucuya kaydetmek:** cihazlar arası tutarlılık sağlar,
  ama sözleşme değişikliği ister; push ve e-posta dili işiyle birlikte
  ayrı karar.
- **Android 13 uygulama dili API'siyle (LocaleManager) eşitleme:** push
  metinleri de uygulama içi seçimi izlerdi; platform kanalı gerektirir ve
  iOS'ta karşılığı yoktur. Sonraki iş.
