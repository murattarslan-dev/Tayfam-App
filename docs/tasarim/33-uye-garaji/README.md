# Üye garajı

Üyelerin araçlarını (marka, model, yıl, renk, not, fotoğraf; plakasız)
kişisel garajda tutup istedikleri tayfada göstermesi (tayfa modülü
`garage`; istemci ADR-0033 §2; Tayfam-Api ADR-0040 §4). Garaj kişiye
aittir ve profildedir; tayfada yalnızca görünen araçlar listelenir. Kod
`lib/features/garaj/`; modül kaydı `GarajModulu`, ana sayfa kartı
`GarajBileseni`, profil rotası `garajRotalari`.

Bu bölüm **mevcut uygulamadan** (dev, 2026-12-01) belgelenmiştir; HTML
çizim yoktur, yeni karar içermez. Metinler `garaj_*` ARB anahtarlarındadır.

## Kaynak ve kısıtlar

- **İskelet:** profil ([07](../07-profil/README.md)), listeler ve küçük
  ekranlar ([21](../21-listeler-ve-kucuk-ekranlar/README.md)), Araç-Ekle
  formu ([22](../22-etkinlik-turu-formlari/README.md)), hata ve bağlantı
  durumları ([23](../23-hata-ve-baglanti-durumlari/README.md)).
- **Bileşenler:** `TayfamKart`, `ListeKarti` + `MenuSatiri.kartta`,
  `BolumEtiketi`, `BolumBasligi`, `SwitchListTile`,
  `FloatingActionButton.extended`, `FormUstEylemi`, `TamEkranFotograf`,
  `TayfamYukleniyor`, `YuklemeHatasi`.
- Aracın ikonu her yerde `directions_car_outlined` (`garajIkonu`).
- **Plaka garajda yoktur**; yalnızca etkinliğin araç formunda yazılır.

## Akış

```
Profil ─ "Garaj" bölümü ─ "Garajım" ─▶ /profil/garaj
                                          ├─ + Araç ekle ─▶ araç formu (tam ekran)
                                          └─ ⋮ Düzenle / Sil
Tayfa ana sayfası "Garaj" kartı ── "Tümü" ─▶ /t/<id>/garaj
Oluştur ─ "Garajına araç ekle" ─▶ araç formu
Tayfa garajı: [Garajımı bu tayfada göster] · Garajımı düzenle · araçlar
Etkinlik · Araçlar · "Aracını ekle" ─▶ "Garajımdan seç" listesi
```

## 1. Profil → Garajım (`/profil/garaj`)

- **Giriş:** Profil sekmesinde `BolumEtiketi` "Garaj" altında tek
  `MenuSatiri.kartta`: ikon, "Garajım", açıklama "`n` araç" ya da "Henüz
  araç yok" (okunamazsa açıklamasız), sağda ok. Profilde Arkadaşlar'dan
  sonra, "Kendi başarıların"dan önce.
- Üst çubuk "Garajım"; `caller_can_add` ise FAB "Araç ekle".
- Üstte bilgi satırı (`visibility_outlined`): "Garajın, ilgi alanında
  Otomobil olan tayfalarda kendiliğinden görünür. Her tayfanın garaj
  sayfasından gösterip gizleyebilirsin."
- Araçlar eklenme sırasıyla, her biri `GarajAraci` kartı (§4) ve sağ üstte
  menü: "Düzenle", "Sil". Altında "En fazla 10 araç ekleyebilirsin."
- **Sil** onayı: "Araç silinsin mi?" — "Araç ve fotoğrafları silinir;
  geri alınamaz. Etkinliklerde daha önce yazdığın araç kayıtları
  değişmez." (dolu yıkıcı düğme). Sonuç "Araç silindi."
- Boş: "Garajın boş. Araçlarını ekle; hangi tayfada görüneceğini her
  tayfanın garaj sayfasından seçersin." Aşağı çekip yenileme.

## 2. Tayfa garajı (`/t/<id>/garaj`)

- Üst çubuk "Garaj".
- Üstte `ListeKarti`:
  - `SwitchListTile` **"Garajımı bu tayfada göster"** + "Açıksa bu
    tayfanın üyeleri araçlarını ve fotoğraflarını görür." (varsayılanı
    sunucu verir; değişince "Garajın bu tayfada görünüyor." / "Garajın bu
    tayfada gizlendi.").
  - `MenuSatiri` "Garajımı düzenle" → Garajım.
- Altında bu tayfada görünen araçlar, en yeni önce, sayfalı; her biri
  sahibiyle birlikte `GarajAraci`.
- Başkasının aracında menü: "Şikâyet et" (tür "Garaj aracı", soru "Bu
  araçta sorun ne?"); sunucu `caller_can_remove` derse "Kaldır" (onay:
  "Araç her yerde gizlenir ve 30 gün sonra kalıcı silinir; geri
  alınamaz."). Kendi aracında menü yoktur (düzenleme Garajım'da).
- Boş: "Bu tayfada henüz araç gösteren yok." Modül kapalıysa sunucunun
  `module-disabled` hatası. Aşağı çekip yenileme.

## 3. Ana sayfa kartı (`garage`) ve "Oluştur"

- `BolumBasligi` "Garaj" + "Tümü"; en çok **3** araç, özet görünümde (not
  ve fotoğraflar gizli), sahipleriyle. Satıra dokunmak tayfa garajını
  açar. Boşsa "Bu tayfada henüz araç gösteren yok." + "Garajı aç". Hata:
  "Tekrar dene". Modül kapalıysa kart yer kaplamaz.
- Tayfanın "Oluştur" menüsünde her üyeye "Garajına araç ekle" —
  "Marka, model ve fotoğraflarla; plaka yok." (araç kişinin kendi
  garajına eklenir).

## 4. Araç kartı (`GarajAraci`)

Garajım, tayfa garajı ve ana sayfa kartında aynı:

- Solda kare ikon kutusu (`GarajIkonKutusu`), ad (`titleMedium`: marka +
  model), ayrıntı (yıl · renk, `bodySmall` ikincil), isteğe bağlı sahibi;
  sağ üstte menü (verilirse).
- Not (`bodyMedium`) ve fotoğraflar: en çok üç kare küçük resim yan yana,
  her biri ≥ 48 dp; dokununca tam ekran (iki parmakla yakınlaştırma;
  kaydet/paylaş yok). Ekran okuyucu: "`araç`, fotoğraf `n` / `toplam`".
- Plaka hiçbir yerde yoktur.

## 5. Araç formu (tam ekran)

Başlık "Garaja araç ekle" / "Aracı düzenle"; **Kaydet** sağ üstte
(`FormUstEylemi`, "Kaydediliyor"). Kabuğun üstünde açılır.

| Alan | Kural |
| --- | --- |
| Marka | zorunlu, en çok 40 |
| Model (isteğe bağlı) | en çok 40 |
| Model yılı (isteğe bağlı) | 1900 – gelecek yıl |
| Renk (isteğe bağlı) | en çok 30 |
| Kısa not (isteğe bağlı) | tek satır, en çok 200; ipucu "aracın hikâyesi ya da yapılan işler" |
| Fotoğraflar (en fazla 3) | sonraki yer, önceki dolunca görünür; "Kaldır" |

- Altta kilit ikonu ve "Plaka garajda tutulmaz. Gerekirse yalnızca
  etkinliğin araç formunda yazılır ve 30 gün sonra silinir."
- Metinler tek satıra getirilir, boşluklar teke iner. Hata formun altında,
  girilenler kaybolmaz. Başarıda kapanır: "Araç garajına eklendi." /
  "Araç kaydedildi."
- Sınır: en fazla 10 araç (`garage-limit`).

## 6. Etkinlikte "Garajımdan seç"

Etkinliğin `vehicles` bileşeninde "Aracını ekle" formunun üstünde
([31](../31-katalog-bilesenleri/README.md) §3):

- `BolumEtiketi` "Garajımdan seç" + `ListeKarti` içinde kendi araçları
  (tek seçim, seçili satır işaretli). Seçili araca yeniden dokunmak seçimi
  kaldırır.
- Altında "Ya da aşağıya elle yaz." ya da, seçiliyken, "Marka, model, yıl
  ve renk garajından alınır. Seçimi kaldırmak için araca yeniden dokun."
  Seçiliyken marka/model/yıl/renk alanları kalkar; plaka ve boş koltuk bu
  formda kalır.
- Garaj boşsa ya da okunamazsa liste hiç çizilmez; form elle yazmayla
  çalışır.

## Durumlar, tema ve yazı ölçeği

- Açık ve koyu tema token'larla. Anahtar satırının tamamı tek dokunma
  alanı; menü düğmesinin ekran okuyucu adı "`araç` seçenekleri".
- 2× yazı ölçeğinde ad ve ayrıntı sarar; küçük resimler satır altına
  iner.

## Gizlilik

- Plaka garajda tutulmaz; garaj tayfada yalnızca kişi açtıysa görünür.
- Garaj verisi yalnızca bellektedir (ADR-0006); yazmadan sonra sunucudan
  yeniden okunur.

## Kararlar ve notlar

Bağlayıcı karar [ADR-0033](../../adr/0033-v3-moduller-rozetler-ve-gecis.md)
§2 ("Garaj ve araçlar bileşeni") ve Notlar'dadır (profildeki konum:
#300).
