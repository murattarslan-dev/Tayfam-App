# Mimari Karar Kayıtları (ADR)

Bu klasör, Tayfam istemcisinin mimari kararlarını ve gerekçelerini tutar. Her
karar ayrı bir dosyadır (`NNNN-kisa-baslik.md`) ve numarası değişmez. Kararlar
silinmez; değişen bir kararın yerine yenisi yazılır ve eskisinin durumu
"Yerine geçildi: ADR-XXXX" olur.

Sunucunun kararları Tayfam-Api reposundaki `docs/adr/`'dedir; buradaki bir
ADR onlardan birine dayanıyorsa "İlgili" satırında `Tayfam-Api ADR-XXXX`
olarak anar.

**Durumlar:** Önerildi · Kabul edildi · Yerine geçildi · Reddedildi

| No | Başlık | Durum |
|----|--------|-------|
| [0001](0001-durum-yonetimi-riverpod.md) | Durum yönetimi ve bağımlılık enjeksiyonu: Riverpod | Kabul edildi |
| [0002](0002-modul-yapisi.md) | Modül yapısı, klasör düzeni ve modül kayıtları | Kabul edildi |
| [0003](0003-gezinme-iskeleti.md) | Gezinme iskeleti ve yönlendirme | Kabul edildi (sekme listesi: ADR-0030) |
| [0004](0004-tema-ve-bilesen-dili.md) | Tema, token'lar ve bileşen dili | Kabul edildi; tür renkleri 0038 ile ilgi alanı paletine geçti |
| [0005](0005-api-istemcisi.md) | API istemcisi, kod üretimi, token yenileme ve hata eşlemesi | Kabul edildi |
| [0006](0006-onbellek-ve-cevrimdisi-kuyruk.md) | Önbellek ve çevrimdışı kuyruk: yalnızca bellekte | Kabul edildi |
| [0007](0007-websocket.md) | WebSocket bağlantısı, abonelikler ve mesaj gönderimi | Kabul edildi |
| [0008](0008-ceviri-ve-yerel-ayar.md) | Çeviri dosyaları, yerel ayar ve Türkçe metin işleme | Kabul edildi; 0035 ile genişledi |
| [0009](0009-test-ci-ve-ios.md) | Test stratejisi, CI ve iOS derlemesi | Kabul edildi |
| [0010](0010-signal-kutuphanesi.md) | Uçtan uca şifreleme için Signal kütüphanesi | Kabul edildi |
| [0011](0011-yalnizca-mobil.md) | Yalnızca mobil istemci; web yalnızca geliştirme derlemesi | Kabul edildi |
| [0012](0012-giris-ve-kayit-akisi.md) | Açılış, giriş, kayıt ve yeniden onay akışı | Kabul edildi |
| [0013](0013-tanitim-sitesi.md) | Tanıtım sitesi (tayfam.app) bu repoda, CI ile Cloudflare Pages'e | Kabul edildi; 0036 ile genişledi |
| [0014](0014-tayfa-listesi-katilim-ve-olusturma.md) | Tayfalarım, aktif tayfa, kodla katılım ve tayfa oluşturma | Kabul edildi |
| [0015](0015-etkinlik-ve-duyuru-modulleri.md) | Etkinlik ve duyuru modülleri, tayfa ana sayfası | Kabul edildi |
| [0016](0016-uygulama-degerlendirme-penceresi.md) | İlk etkinlikten sonra uygulama değerlendirme penceresi | Kabul edildi |
| [0017](0017-hosgeldin-tanitimi.md) | İlk açılışta hoş geldin tanıtımı | Kabul edildi |
| [0018](0018-faz1-kalan-moduller.md) | Faz 1'in kalan modülleri ve dahili test sürümü | Kabul edildi |
| [0019](0019-push-bildirimleri.md) | Push bildirimleri (FCM) | Kabul edildi |
| [0020](0020-birebir-uctan-uca-sifreleme-istemci.md) | Birebir mesajda uçtan uca şifreleme (istemci) | Kabul edildi |
| [0021](0021-fotograf-yukleme-ve-goruntuleme.md) | Fotoğraf yükleme ve görüntüleme | Kabul edildi |
| [0022](0022-kvkk-veri-disa-aktarma.md) | KVKK veri dışa aktarma (istemci) | Kabul edildi |
| [0023](0023-uygulama-butunlugu-istemci.md) | Uygulama bütünlüğü (istemci): Android Play Integrity | Kabul edildi |
| [0024](0024-dinamik-tur-katalogu-ve-bilesen-kaydi.md) | Dinamik tür kataloğu, bileşen kaydı ve ana sayfa bileşenleri (v3) | Kabul edildi; kısmen 0031, 0033 |
| [0025](0025-etkinlik-fotograf-albumu.md) | Etkinlik fotoğraf albümü (istemci): çoklu seçim, bellekte yükleme kuyruğu, görüntüleyici | Kabul edildi |
| [0026](0026-anlik-etkinlik-istemci.md) | Anlık (bireysel) etkinlik (istemci) | Kabul edildi; kısmen 0032 |
| [0027](0027-kesfet-ve-guvenlik-agi.md) | Keşfet ilk aşama ve güvenlik ağı (istemci): yuvalar, cevaba bakan bayrak, güvenlik kişisi, geri bildirim | Kabul edildi (`/kesfet` sekme: ADR-0030) |
| [0028](0028-sohbet-ekleri-fotograf-ve-yer.md) | Sohbet ekleri: fotoğraf (kanal ve uçtan uca birebir), yer, kanal mesajı şikâyeti | Kabul edildi |
| [0029](0029-dal-modeli-dev-main-ve-surum.md) | Dal modeli (`dev` / `main`), sürüm numarası ve otomatik etiket | Kabul edildi |
| [0030](0030-kesfet-sekmesi-ve-bildirim-zili.md) | Keşfet sekmesi, bildirim zili ve herkese açık Keşfet akışı | Kabul edildi |
| [0031](0031-katalog-bilesen-ekleri.md) | Katalog bileşen ekleri: kronometre, masa, misafir, sözlük ve seçimler (v3) | Kabul edildi |
| [0032](0032-simdi-baslat-istemci.md) | Şimdi başlat (istemci, v3) | Kabul edildi |
| [0033](0033-v3-moduller-rozetler-ve-gecis.md) | v3 modülleri, rozetler ve tek seferde geçiş (istemci) | Kabul edildi |
| [0034](0034-ios-surumu.md) | iOS sürümü: Mac'siz derleme, TestFlight ve platform köprüleri | Kabul edildi |
| [0035](0035-cift-dil-tr-en.md) | Çift dil (Türkçe + İngilizce) | Kabul edildi; §8 site maddesi 0036 ile kapandı |
| [0036](0036-site-cift-dil.md) | Site çift dil (tayfam.app, Türkçe + İngilizce) | Kabul edildi |
| [0037](0037-native-reklam-kartlari.md) | Native reklam kartları (AdMob, kişiselleştirilmemiş, katalog bağlamı) | Önerildi |
| [0038](0038-ilgi-alani-paleti-ve-etkinlik-rengi.md) | İlgi alanı paleti ve etkinlik rengi (renk anahtarı katalogda, palet istemcide) | Kabul edildi |
| [0039](0039-tani-araclari.md) | Tanı araçları ve dahili test derlemesi (derleme bayrağı, parola özeti, redaksiyon) | Önerildi |

## Şablon

```markdown
# ADR-NNNN: Başlık

- **Durum:** Önerildi
- **Tarih:** YYYY-AA-GG
- **Karar veren:** Murat Arslan
- **İlgili:** …

## Bağlam
## Karar
## Gerekçe
## Sonuçlar
## Değerlendirilen alternatifler
```

Ürün kararları (kavram modeli, özellikler, tasarım standartları, marka)
claude.ai "Tayfam" projesinin `tayfam/` dokümanlarındadır (2026-11-26'ya kadar
Notion'daydı; ADR'lerdeki Notion atıfları tarihçedir).
