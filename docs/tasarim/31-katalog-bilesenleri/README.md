# Katalog bileşenleri (Faz 3)

Etkinlik türü tanımındaki bileşenlerin (`components`) istemcideki
karşılıkları: sihirbazdaki seçimler, etkinlik detayındaki bölümler ve
bileşenlerin kendi sayfaları (istemci ADR-0024, ADR-0031, ADR-0033;
Tayfam-Api ADR-0025, ADR-0037). Bileşen kaydı `shell/kayitlar.dart`
(`etkinlikBilesenKaydi`), kod `lib/features/etkinlik/bilesenler/<bileşen>/`
altındadır.

Bu bölüm **mevcut uygulamadan** (dev, 2026-12-01) belgelenmiştir; HTML
çizim yoktur. Yeni karar içermez: ne yazıyorsa kodda öyledir. Metinler
`app_tr.arb`'deki `bilesen_*` anahtarlarındandır; burada geçen metinler
bugünkü çeviridir, değişirse çeviri geçerlidir.

## Kaynak ve kısıtlar

- **İskelet:** etkinlik detayı ([11](../11-etkinlik-detayi/README.md)),
  etkinlik sihirbazı ([12](../12-etkinlik-sihirbazi/README.md)) ve
  etkinlik türü formları ([22](../22-etkinlik-turu-formlari/README.md):
  alttan sayfa ekleme formları, Malzeme-Liste satırı, Araç-Ekle). Bileşen
  bölümleri bu ekranların içinde çizilir; kendi kabukları yoktur
  (kronometre ve rota çizme hariç, tam ekran).
- **Ortak bileşenler:** `TayfamKart`, `ListeKarti` + `MenuSatiri`,
  `BolumEtiketi`, `Etiket`, `SecimCipleri`, `BirincilEylem` /
  `CerceveliEylem` / `BaglantiEylemi` / `YikiciEylem`, `altSayfaAc` +
  `AltSayfaIcerigi`, `HataSatiri`, `TayfamYukleniyor`, `KullaniciAvatari`.
  Yeni ortak bileşenler: `SozlukGirisi` ve `DersKonuSecici`
  (`core/bilesenler/`).
- **Bileşen adı** tanımdaki `labels` varsa katalog metnidir (düz metin,
  ADR-0024 §2); yoksa çeviri (`bilesen_<kind>_ad`).
- **Yetki sunucudadır** (kesin kural 5): her bölüm düğmelerini sunucunun
  `caller_can_*` alanlarına göre gösterir; hata her durumda gösterilir.
  Rol (`BilesenRolu`: organizatör, hakem, katılımcı, üye) yalnızca arayüzü
  sadeleştirir.
- Renk, boşluk, yarıçap, süre yalnızca token'larla; ikonlar Material
  Icons.

## Akış

```
Sihirbaz · "Son ayrıntılar" adımı
   ├─ katalog tür alanları (KatalogAlanlari, tek alan çizici)
   └─ BilesenFormBolumleri: optional → aç/kapa satırı
                            organizer_choice → SecimCipleri
            │ POST …/events (bileşen seçimleriyle)
            ▼
Etkinlik detayı · "Tür bilgileri"nin altında, albümün üstünde
   EtkinlikBilesenBolumleri (tür tanımındaki sırayla)
   ├─ kayıtlı bileşen → detayBolumu (canlı: event.watch → REST yeniden)
   ├─ kapalı (optional, organizatör kapattı) → çizilmez
   ├─ kayıtta yok → tek "Uygulamayı güncelle" kartı (ilkinin yerinde)
   └─ meeting_point → çizilmez (etkinliğin temel alanı)
```

## 1. Sihirbazdaki bileşen seçimleri

Etkinlik sihirbazının **"Son ayrıntılar"** adımında, katalogdaki tür
alanlarının altında (`BilesenFormBolumleri`, ADR-0031 §1):

- `optional` bileşen: **aç/kapa satırı** (ad + `Switch`, tek öğe okunur,
  satır ≥ 48 dp, üstte `s20`). Varsayılan tanımdan. Kapalıysa bileşenin
  form bölümü çizilmez.
- `optional` olmayan ve form bölümü olan bileşen: `BolumEtiketi` (bileşen
  adı) + form bölümü.
- **Organizatöre bırakılan parametre** (`organizer_choice`): başlık
  (`BolumEtiketi`) + `SecimCipleri` (tek seçim). Seçenek adı ARB'dedir;
  etiketi olmayan seçenek listelenmez, hiçbiri tanınmazsa alan çizilmez ve
  varsayılan gider. Bugün seçim sunan bileşenler:

  | Bileşen | Başlık | Seçenekler |
  | --- | --- | --- |
  | `teams` | Takımlar nasıl kurulsun? | Rastgele · Dengeli · Elle |
  | `bracket` | Turnuva nasıl oynansın? | Eleme · Lig · İsviçre |
  | `bracket` | Maç kaç oyun? | Tek oyun · BO3 · BO5 (`BO{n}`) |
  | `timer` | Kronometre nasıl çalışsın? | Geri sayım · İleri sayım · Satranç saati |

- **Kilit:** etkinlik başladıysa (ya da iptal / salt okunur tayfa) seçimler
  salt okunurdur; listenin üstünde kilit ikonu ve "Bu seçimler yalnızca
  etkinlik başlamadan önce değiştirilebilir; artık kilitli." (yalnızca
  soluk renkle anlatılmaz). Gönderim sürerken geçici olarak kapalıdır.
- Kayıtta olmayan bileşen sihirbazda gösterilmez, tanımdaki varsayılanla
  oluşturulur.
- "Şimdi başlat"ta ([`ADR-0032`](../../adr/0032-simdi-baslat-istemci.md))
  yalnızca aç/kapa satırları çizilir; seçimler varsayılanla gider.

### Tür seçici

Sihirbazın ilk adımı (`TurSecici`): türler katalogdan; önce tayfanın ilgi
alanlarındaki türler, sonra "Tüm türler" (ilgi alanına göre gruplu, çok
türde arama kutusu, `turkceKucukHarf` ile süzer). Emekli (`retired`) tür
listelenmez. Alan türü tanınmayan tür listelenir ama kutusu kapalıdır ve
nedenini yazar. Tür kutusu: türün renginde ikon kutusu ve ad; seçiliyken
marka kenar, tint zemin ve işaret (seçim ekran okuyucuda da bildirilir).

## 2. Detaydaki bölümler (ortak davranış)

- Bölümler etkinlik detayında "Tür bilgileri" ızgarasının altında, anket
  bağlantısı ve albümün üstünde; **tür tanımındaki sırayla**. Bölüm
  başlığı bileşen adıdır; sağında kısa durum (masa sayısı, mod, biçim)
  olabilir.
- Her bölüm **okunurken yer tutmaz**; gelince eklenir. Okunamazsa bölümün
  yerinde `HataSatiri` + "Tekrar dene" (`BaglantiEylemi`).
- Bölümler canlıdır: biri değer girince, kura çekilince, oy verince
  bileşen REST'ten yeniden okunur. Skor ve oyun girişi çevrimdışı kuyruğa
  **girmez**.
- Her yıkıcı ya da geri alınamaz işlem onay penceresiyle (son adım dolu
  yıkıcı düğme).
- Etkinlik kartında bileşen satırı (`ozetSatiri`) **çizilmez**: liste
  yanıtı bileşen verisi taşımaz (ADR-0024 Notlar).

### "Uygulamayı güncelle" kartı

Kayıtta olmayan bileşenlerin yerine, ilkinin sırasında **tek** kart
(`TayfamKart`, üstte `s24`): `system_update_outlined` ikonu, başlık "Bu
özelliği görmek için uygulamayı güncelle" (birden çoksa "Bu `n` özelliği
…"), açıklama "Etkinliğin geri kalanını kullanmaya devam edebilirsin."
Yalnızca Android'de altında "Google Play'de güncelle" bağlantısı.
Bileşen içindeki tanınmayan parçalar (ön ayar, alan türü, kaynak) için de
bileşenin kendi "… görmek için uygulamayı güncelle" metni vardır
(`bilesen_<kind>_guncelle`).

## 3. Bileşenler

Hiçbirinin (aşağıda ayrıca yazılanlar dışında) sihirbazda form bölümü
yoktur: değerler etkinlik oluşturulduktan sonra bileşen ucundan yazılır.

### `route` · Rota

- Kart (Sihirbaz-Ayrinti'deki rota kartı): rota varsa 180 px önizleme
  haritası ve "`n` noktalı rota", yoksa "Rota çizilmedi."; yetkiliye
  "Rota çiz" / "Rotayı düzenle".
- **Rota çizme ekranı** (tam ekran, tasarım: Sihirbaz-Rota): üstte geri ve
  kart zeminli hap ("Rotayı çiz" + ipucu); haritaya her dokunuş numaralı
  nokta ekler, noktalar mor çizgiyle bağlanır (başlangıç ve bitiş büyük,
  bitiş koyu). Alt panel: nokta sayısı, "En çok 500 nokta", "Son noktayı
  sil", onaylı "Temizle", "Rotayı kaydet" (boş ya da en az 2 nokta).
  Cihaz konumu istenmez; harita buluşma noktasıyla, yoksa Türkiye'yle
  açılır.

### `vehicles` · Araçlar

- Kişi başına bir araç; "Geliyorum" diyen "Aracını ekle" der (alttan
  sayfa, [22](../22-etkinlik-turu-formlari/README.md) Araç-Ekle). Garajında
  araç varsa formun üstünde **"Garajımdan seç"** listesi
  ([33](../33-uye-garaji/README.md)); seçilince marka/model/yıl/renk
  alanları kalkar, plaka yine bu formda yazılır.
- Araç kartı: araç adı, plaka (sunucu döndürdüyse "Plaka: …"), sahibi.
  `seats` açıksa "`n` boş koltuk", yolcular ve bekleyen istekler (ad +
  "Onay bekliyor"); katılımcıya **"Bu araçla gel"**, sahibine "İsteği
  onayla" / "İsteği reddet", isteyene "İsteği geri çek", yolcuya
  "Koltuğu bırak", sahibine "Yolcuyu çıkar". Başka araçtaki istek
  varken yeni istek onay sorar. Masraf alanı yok.

### `checklist` · Liste

- Bir etkinlikte birden çok liste olabilir (`gear`, `task`, `section`,
  `duty`); metinler türe göre değişir ("Malzeme ekle", "Ben getiririm",
  "Nöbeti alırım" …).
- Başlığın yanında "`x`/`y` üstlenildi". Madde satırı (Malzeme-Liste):
  ad; alt satırda adet (`quantity` açıksa) ve üstlenen ("Getirecek: Sen").
  Satır sonunda hap düğme: dolu marka "Ben getiririm" / çerçeveli
  "Vazgeç"; 1,3× yazı ölçeğinin üstünde düğme metnin altına iner.
- Etkinlik bitince "Etkinlik bittiği için liste kapandı."

### `roll_call` · Yoklama

- Kendi kartı: alarm bilgisi (beklenen dönüş + tolerans dakika, ya da
  "alarm kurulmadı"), beklenen dönüş (organizatöre "Beklenen dönüşü
  yaz" / "Dönüşü değiştir" / "Kaldır"), kendi çıkış/dönüş saati ve
  "Çıktım" ya da "Döndüm".
- "Döndüm" güvenlik sinyalidir: bitişten sonra, iptal edilmiş etkinlikte
  ve susturulmuşken de görünür.
- Yönetene herkesin kaydı: ad, çıkış/dönüş saati, alarm anı geçmiş ve
  dönmemişse "Dönmedi" (metin + renk). Başlıkta "`n` kişi dışarıda".

### `log` · Günlük

- Kayıtlar (av, kitap, kuş, zirve …): fotoğraf, ilk dolu alan başlık,
  diğerleri "Ad: değer", giren ve zaman; kendi kaydında yerin kime
  göründüğü; sunucu döndürdüyse "Yeri haritada aç". "Daha fazla göster".
- **Kayıt formu** (alttan sayfa, Av-Ekle'nin genellemesi): alanlar tek alan
  çiziciyle; sözlüklü metin alanı `SozlukGirisi` (aşağıda); isteğe bağlı
  fotoğraf (konum bilgisi silinir); günlükte konum açıksa haritada yer ve
  "Yeri kim görsün?" (Yalnızca ben · Katılımcılar · Tayfa; varsayılan
  tanımdan, yoksa Yalnızca ben). Altta gizlilik notu.
- "Kayıt ekle" yalnızca katılımı doğrulanmışa (`caller_can_add`); değilse
  "Kayıt eklemek için önce varışını bildir."

### `measure` · Ölçüm

- **Toplam:** tek değer kartı; yetkiliye "Değer gir" / düzelt / "Değeri
  kaldır". `prefill_from` varsa etkinlik bitince yalnızca yazabilene
  **önerilen kartı**: "Önerilen: 12,4 km", "Etkinlik planındaki değer.
  Onaylayana ya da düzeltene kadar istatistiğe girmez." + "Onayla" /
  "Düzelt" (ADR-0031 §2).
- **Kişisel:** kişi satırları (ad → profil, değer); kendisi giren için
  "Değerimi gir", organizatör/hakem için "Kişi için değer gir". Hassas
  ölçümde "Bu ölçümde herkes yalnızca kendi değerini görür."
- Birim ve sınırlar ölçümden; Türkçe ondalık ayracı. Etkinlik başlamadan
  "Değer etkinlik başlayınca girilir."

### `goal` · Hedef

- Kart: "Hedef: 100 kg" (ya da "Henüz hedef konmadı") ve eylemler (Hedef
  koy · Hedefi değiştir · Hedefi kaldır · Varsayılan hedefe dön).
- İlerleme çubuğu: "40 / 100 kg" ve "%40" yazılı, altında tam yuvarlak
  çubuk (anket çubuğu ölçüsü); ekran okuyucu tek etiket okur; hareket
  azaltıldıysa canlandırılmaz. Ulaşınca ikon + "Hedefe ulaşıldı".
- Hassas ölçümde ya da bağlı ölçüm kapalıysa çubuk yerine nedeni yazılır.

### `schedule` · Program

- Saatli maddeler, başlangıca göre; birden çok güne yayılıyorsa gün
  başlıkları ("15 Kasım Cumartesi"). Satır: saat ("09:00 – 10:30"),
  başlık, not. Süren maddede **"Şimdi"** etiketi (metin + renk,
  hareketsiz).
- Yetkiliye "Programa ekle", satırda düzenle/çıkar; "`n`/`max` madde",
  doluysa uyarı. Form: başlık, başlangıç, isteğe bağlı bitiş ve not.

### `teams` · Takımlar

- Başlığın sağında mod. Takım satırı: ad ya da "Takım `n`", kişi sayısı,
  üyeler (ad → profil); çağıranınki "Senin takımın" etiketli (renk tek
  başına değil).
- Yetkiliye "Takımları kur" / "Yeniden kur" (onaylı: "takım adları
  sırasıyla korunur") ve "Elle düzenle" (tam form: takım adları, kişi →
  takım seçimi, "Takım ekle").
- **Dengeli** kurmada "Seviyeleri ver" sayfası: 1–5, seçilmeyen 3;
  "Seviyeler yalnızca bu kurulumda kullanılır, hiçbir yerde saklanmaz."

### `draw` · Kura

- Başlığın sağında neyin sıralandığı (Katılımcılar / Takımlar).
  Eşleşmeler "Eşleşme 1, 2 …"; her yer sıra numarası ve adla; boş ya da
  rakipsiz yer **"Bay"** yazısıyla; çağıranın yeri "Sen" etiketli;
  misafir "Misafir" etiketli, profilsiz.
- "Kurayı çek" bir kez: onay penceresi geri alınamazlığı söyler. Sonuç kısa
  solmayla (`TayfamMotion.orta`) gelir; hareket azaltıldıysa o da yok.
  "Kura çekildi: `zaman`".

### `scoreboard` · Yazboz (masalar, misafir)

- Başlığın sağında "`n`/`max` masa". Masa listesi (ADR-0031 §4); her masa:
  ad, durum etiketi ("Sürüyor" / "Bitti"), oyun ve kurallar (yazıyla:
  "Yüksek toplam kazanır", "Hedef: 101", "3 maçın çoğunu alan kazanır",
  "Galibiyet 1, beraberlik ½, mağlubiyet 0", "Eşli"), sıralama, açılır
  eller ("Elleri göster (`n`)").
- Sıralama satırı: sıra, ad, toplam; kazanan **"Kazanan"**, çağıran
  "Sen" etiketli; tek öğe okunur ("1., Ayşe, 120 puan, Kazanan"). Eşli
  masada eş başına tek satır ("Ayşe & Mehmet").
- **Masa aç** formu: ad (varsayılan "Masa `n`", 1–30), oyun (ön ayar;
  adı katalog metni), isteğe bağlı hedef puan, oyuncular ya da takımlar
  (seçim sırası masadaki sıra; eşlide tam 4, karşılıklı oturanlar eş).
- **El gir:** oyuncu başına puan (eksi olabilir, boş = puan yok) ya da
  sonuç (Galibiyet / Beraberlik / Mağlubiyet).
- Masa menüsü ("`masa` işlemleri"): Masayı bitir (onaylı), Oyuncuları
  düzenle, Son eli düzelt, Son eli sil (onaylı), Yeniden aç, Adını
  değiştir, Hakemler (ata / kaldır), Masayı sil (onaylı, geri alınamaz).
- **Misafir oyuncu:** oyuncu seçiminde katılımcıların altında "Misafirler"
  ve "Misafir ekle" (alttan sayfa: takma ad 1–24, "gerçek ad gerekmez";
  açıklama: profili yok, istatistiğe girmez, etkinlikle silinir).
  "`n`/`max` misafir". Her yerde ad + "Misafir" etiketi, profil bağlantısı
  yok; takma ad silinmişse "Adsız misafir". Masada ya da kurada yeri olan
  misafir silinemez.

### `bracket` · Eşleşme ağacı

- Durum: türde kura yoksa ya da kura bekleniyorsa nedeni yazılır; kura
  çekildiyse "Ağacı başlat" (onay: skor kuralı türün yazbozundan alınır
  ve sabitlenir).
- Ağaç yatay kaydırma yerine **tur tur liste**: tur başlığı ("Tur
  2/3", "3/4 maç sonuçlandı"), turu göster/gizle. Maç: "Maç `n`", iki
  taraf (sıra, ad, skor; kazanan kalın + "Kazanan", çağıran "Sen", bay
  "Bay: rakipsiz, tur atlar"), oyunlar; tek cümle okunur.
- Lig ve İsviçre'de sıralama: sıra, ad, puan, "`g`G `b`B `m`M", İsviçre'de
  Buchholz. Bitince kupa ve "Şampiyon: …".
- Organizatör ve maçın hakemi "Oyun gir"; organizatörde "Sonraki turu
  eşle", son oyunu düzelt/sil, "Ağacı sıfırla" (onaylı; kura kalır).

### `ranking` · Derece

- Ölçümden (`source`) hesaplanır ya da elle (süre `1:02:03,45` / sıra)
  girilir. Satır: sıra, ad, "Sen", değer; tek öğe okunur ("1. sıra, Ayşe,
  1 saat 2 dakika 3,45 saniye"); dar ekranda değer adın altına iner.
  Eşitler aynı sırayı paylaşır (sunucu verir). Misafir dereceye girmez.
- Hassas ölçümden hesaplanıyorsa gösterilmez, nedeni yazılır.

### `vote` · Oylama

- Durum satırı: "Kapandı" etiketi, "`n` kişi oy verdi", sonuçlar henüz
  görünmüyorsa "Oy sayıları ve kazanan, oylama kapanınca görünür. Kimin
  neye oy verdiği hiçbir zaman gösterilmez."
- Seçenek satırı (tek seçim düğmesi okunur): kaynağa göre küçük resim
  (albüm, "Fotoğraf `n`") ya da simge; ad ve ayrıntı (araçta "araç ·
  sahibi", plakasız); kendi oyunda "Oyun", kendi seçeneğinde "Sen"
  (seçilemez); sonuçlar görünürken oy sayısı ve "Kazanan".
- Oy satıra dokunarak, onaysız; "Oyumu geri al" ayrı bağlantı. Yalnızca
  `free`'de "Seçenek ekle" ve "Seçeneği kaldır" (onaylı). "Oylamayı
  kapat" onaylı ve geri alınmaz.

### `celebration` · Kutlama

- **Kazanan kartı:** kupa simgesi, "Kazanan" / "Kazananlar", adlar
  (yazbozda "Ayşe · Masa 1", eşlide "Ayşe & Mehmet · Masa 1", misafirde
  "Deniz (misafir)"), "İlan edildi: `zaman`"; tek öğe okunur. İlk
  görünüşte `TayfamMotion.uzun` saydamlık + hafif büyüme (0,94 → 1),
  döngü yok; hareket azaltıldıysa yok.
- Durum metinleri: başlamadı / sonuç bekleniyor / ilan bekleniyor /
  gizli (hassas ölçüm ya da gizli katılım).
- Yetkiliye "Kazananı ilan et" (kaynaklı) ya da "Kazananı seç ve ilan et"
  (elle, gelenlerden 1–10 kişi); onay: geri alınamaz, tayfaya bildirim
  gider, bildirim kazananı adlandırmaz.

### `questions` · Soru toplama

- Soru satırı: metin; alt satırda soran ("Anonim" / "Sen sordun"),
  "Cevaplandı" etiketi (ikonlu). Yanda oy hapı (ok ikonu + sayı; oy
  verildiyse dolu ikon ve marka tonu, ≥ 48 dp) ve işlemler menüsü
  (Cevaplandı işaretle/kaldır, Soruyu kaldır, Şikâyet et).
- "Soru sor" formu: metin, `anonymous` açıksa "Anonim sor" + açıklama
  (adın kimseye, organizatöre de gösterilmez).
- "Geliyorum" demeyen: "Soru sormak ve oy vermek için "Geliyorum" de."

### `timer` · Kronometre

- Detayda tek satırlık giriş kartı: mod adı + "Yalnızca bu cihazda
  çalışır; dokununca tam ekran açılır."
- **Kronometre ekranı** (tam ekran, gezinme çubuğunun üstünde):
  - Geri / ileri sayım: ortada alana sığan büyük sabit genişlikli
    rakamlar (`4:03`, `1:02:03`), altta Başlat · Duraklat · Devam et ·
    Sıfırla. Geri sayımda süre çipleri (tanımdaki en çok 6 ön ayar,
    yoksa 5 dk) ve "Süreyi elle gir" (alttan sayfa: `1:30` ya da `90`,
    1 sn – 24 sa).
  - Satranç saati: iki büyük dokunma alanı, üstteki ters döner; ortada
    denetimler. Sırası gelen taraf marka renginde + "Sıra sende", süresi
    dolan nar tonunda + "Süre doldu."; geçiş `TayfamMotion.kisa`.
  - Sayım animasyonu yok, yalnızca rakam değişir. Ekran okuyucu süreyi
    okur ("Kalan süre 4 dakika 3 saniye") ama her saniye anons etmez;
    süre dolunca "Süre doldu." duyurulur.
  - Süre dolunca kısa titreşim ve ses; ekran açıkken cihaz ekranı
    kapanmaz. Durum yalnızca bellekte, ekrandan çıkınca sıfırlanır.

### `pool_link` · Soru havuzundan sorular

- Bağlı sorular organizatörün sırasıyla; dokununca havuzdaki soru açılır.
  Boşsa "Henüz soru bağlanmadı."; modül kapalıysa "Bu tayfada soru havuzu
  kapalı."
- Yetkiliye "Soruları seç" → tam ekran seçim: havuzun soruları (yeniden
  eskiye, sayfalı), işaret kutulu satır (metnin ilk satırları ya da
  "Fotoğraflı soru", ders/konu); "`n` / `max` soru seçildi"; sınırda
  işaretsiz satırlar pasif; "Kaydet".

## 4. Tayfa sözlüğü

### Sözlüklü alan (`SozlukGirisi`)

Günlük kaydında ve kütüphanede kitap adında: serbest metin + öneriler.
Yazdıktan 300 ms sonra, en az 2 harfte arama; öneriler alanın hemen
altında kart zeminli, kenarlı liste, satırlar ≥ 48 dp ("Öneriler").
Seçilen ya da bir öneriyle aynı yazılan değer "Tayfanın sözlüğünden",
yeni metin "Yeni değer; tayfanın sözlüğüne eklenir." notunu alır. Arama
hatası formu durdurmaz. Öneriler yalnızca bellekte.

### Sözlükler ekranı (Tayfa ayarları → Sözlükler)

- `/t/<id>/ayarlar/sozlukler`: açıklama + sözlük kullanan günlük alanları
  (alan adı ve onu kullanan türler); yoksa "Sözlük kullanan bir günlük
  alanı yok." Ekrana rol bakılmadan gidilir (`menu_book_outlined`).
- Bir sözlük: "Değerler" / "Birleştirilenler" seçicisi, arama (en çok 60),
  liste. Değerde **"Birleştir"** → hedef seçimi (alttan sayfa, arama,
  yalnızca birleştirilmemiş değerler) → onay ("istatistik yeniden
  hesaplanır; Birleştirilenler'den geri alabilirsin"). Birleştirilende
  "“hedef” olarak görünüyor" + onaylı **"Geri al"**.
- Düğmeler yalnızca `caller_can_merge` iken; değilse "Değerleri yalnızca
  moderatörler ve yöneticiler birleştirebilir."

## 5. Tür bayrakları

- **`album_notice`:** albüme yüklemeden önce her seferinde izin penceresi
  ("Yüzü görünenlerden (çocuklarda velisinden) izin aldın mı?" → "Evet,
  izin aldım"); dışa dokunmak / geri "Vazgeç" sayılır; cevap hiçbir yere
  yazılmaz. Tanım elde yoksa yine sorulur.
- **`sensitive_attendance`:** sunucu `attendees-hidden` döndürürse
  katılımcı ekranında yalnızca sayılar (çipler) kalır, liste yok.

## Durumlar, tema ve yazı ölçeği

- Bütün bölümler açık ve koyu temada token'larla; ayrı renk yok. Kazanan,
  sıra, takım, kilit, "Bay", "Şimdi" hiçbir yerde yalnızca renkle
  anlatılmaz.
- 2× yazı ölçeğinde: satır eylemleri ve değerler adın altına iner
  (liste ve soru düğmeleri 1,3× üstünde), kronometre rakamları alana
  sığacak kadar küçülür.
- Hareket: kura solması, kutlama girişi, satranç saati sıra geçişi,
  hedef çubuğu; hepsi "hareketi azalt"ta kapanır. Süs animasyonu yok.

## Gizlilik

- Cihaz konumu hiçbir bileşende alınmaz; günlük yeri ve rota kişinin
  haritada işaretlediği içeriktir.
- Oylamada kimin neye oy verdiği, anonim soruda yazar, hassas ölçümde
  başkasının değeri hiçbir yerde gösterilmez; kutlama bildirimi kazananı
  adlandırmaz.
- Dengeli takım seviyeleri, kronometre durumu ve sözlük önerileri yalnızca
  bellekte; misafir takma adı etkinlikle silinir.

## Kararlar ve notlar

Bu bölüm kod belgesidir; bağlayıcı kararlar
[ADR-0024](../../adr/0024-dinamik-tur-katalogu-ve-bilesen-kaydi.md),
[ADR-0031](../../adr/0031-katalog-bilesen-ekleri.md) ve
[ADR-0033](../../adr/0033-v3-moduller-rozetler-ve-gecis.md)'tedir. Kod
ile bu ADR'ler arasındaki farklar:

- "Uygulamayı güncelle" kartındaki mağaza bağlantısı yalnızca Android'de
  vardır (kodda "iOS bağlantısı iOS işiyle gelir" notu).
- Ana sayfa gösterim kartları (`stats`, `goal`, `countdown`, `champions`,
  `log_summary`) ve ders/konu seçicisi (`DersKonuSecici`) bu bölümün
  dışındadır.
