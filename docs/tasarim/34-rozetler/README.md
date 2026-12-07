# Rozetler

Kişilerin ve tayfaların kazandığı rozetlerin gösterimi (istemci ADR-0033
§3 ve Notlar; Tayfam-Api ADR-0039). Kod `lib/features/rozet/`
(`RozetBolumu`, `RozetSatiri`, `rozet_metinleri.dart`).

Bu bölüm **mevcut uygulamadan** (dev, 2026-12-01) belgelenmiştir; HTML
çizim yoktur, yeni karar içermez. Metinler `rozet_*` ARB anahtarlarındadır.

## Kaynak ve kısıtlar

- **Tek bileşen:** `RozetBolumu` her yerde aynıdır; ayrı rozet ekranı,
  rozet ayrıntı sayfası ya da sıralama/sayıya göre liste **yoktur**.
- **İskelet:** profil ([07](../07-profil/README.md)), tayfa ana sayfası
  ([05](../05-tayfa-ana-sayfa/README.md)), Keşfet kartı
  ([30](../30-kesfet-ve-guvenlik/README.md)).
- **Bileşenler:** `BolumEtiketi`, `ListeKarti` + `ListeKartiSatiri`,
  `KatalogBekleyici`.
- Rozetin adı ve ikonu katalogdandır (`badges`; `labels` düz metin,
  ikon katalog ikon haritasından; ADR-0024 §2).

## 1. Rozetler bölümü

```
Rozetler                                   ← BolumEtiketi
┌───────────────────────────────────────┐
│ (🏅) İlk kamp · 2026                   │  ← mango daire içinde ikon
│      İlk Kamp etkinliğine katılınca    │
│      kazanılır.                        │
│ (🏅) Yol arkadaşı                      │
│      Katılım sayısı toplamda 10 olunca │
│      kazanılır.                        │
└───────────────────────────────────────┘
Rozetlerini başkaları yalnızca kişisel      ← not (yalnızca kendi profilinde)
istatistiklerin onlara açıksa görür.
```

- **Satır** (dokunulmaz): solda `tintMango` zeminli daire içinde ikon
  (`ikon` boyutu, `tintMangoUstu`; süs), sağda ad (`titleSmall`;
  yıllıksa "ad · yıl") ve altında kazanma kuralı (`bodyMedium`,
  `metinGovde`). Ekran okuyucu satırı tek öğe okur: "ad, yıl" ve kural.
- **Sıra:** sunucunun sırası (kazanılma sırası).
- **Katalog gelene kadar** bölüm katalog yükleniyor durumunu gösterir.
- Katalogda olmayan rozet: genel ikon (`military_tech`) ve anahtar (anahtar
  biçimsizse "Rozet"); kural yazılmaz. Emekli rozet aynen gösterilir.
- Rozet yoksa: boş metin verilmişse o yazılır (yalnızca kendi profilinde),
  verilmemişse bölüm **hiç çizilmez**.

### Kural metinleri

| Kural | Metin |
| --- | --- |
| İlk etkinlik | "İlk etkinliğine katılınca kazanılır." / "İlk `tür` etkinliğine katılınca kazanılır." |
| Şampiyon | "Bir etkinlikte kazanan ilan edilince kazanılır." / "Bir `tür` etkinliğinde …" |
| Eşik (toplam) | "`metrik` toplamda `değer` olunca kazanılır." |
| Eşik (yıllık) | "`metrik` bir takvim yılında `değer` olunca kazanılır." |

Metrikler: Etkinlik sayısı · Katılım sayısı · Katılımcı sayısı · Etkinlik
süresi (dakika; tam saatse "sa", değilse "dk") ya da türe özgü "`tür` ·
`metrik`". Tanınmayan kural, tür ya da metrikte rozet açıklamasız
gösterilir.

## 2. Nerede görünür

| Yer | Rozetler | Boşken |
| --- | --- | --- |
| **Profil sekmesi** ("Kendi başarıların", Arkadaşlar ve Garaj girişlerinden sonra, "Katılım geçmişin"in üstünde; istatistiklerle birlikte) | kendi rozetlerin, `stats_visibility`'den bağımsız | "Henüz rozetin yok. Etkinliklere katıldıkça rozetlerin burada görünür." + görünürlük notu |
| **Kişi profili** (başkası) | sunucu `badges` döndürürse | bölüm yok |
| **Tayfa ana sayfası** (istatistik girişinin altında) | tayfa rozetleri | bölüm yok |
| **Keşfet kartı** (vitrin) | tayfa rozetleri, sunucu vitrini döndürürse | bölüm yok |

Kendi profilinde veri `GET /v1/users/{kendi id}/profile`'dan gelir; yanıt
`self: false` ise hiçbir şey çizilmez. Okunamazsa hata satırı ve "Tekrar
dene".

## 3. Bildirim

`badge_earned` uygulama içi bildirimi bildirim listesinde **adsız rozet
kartı** olarak çizilir (`RozetBildirimKarti`; ADR-0033 §3, PS kararı
2026-12-07). Push yoktur.

```
┌───────────────────────────────────────────┐
│ ┌───────────────────────────────────┐   ● │  ← okunmamışsa tint zemin + nokta
│ │ ( 🏅 )  Yeni rozet!                │     │  ← mango iç kart; 56 px kart
│ │         Yeni bir rozet kazandın    │     │    zeminli daire, 30 px ikon
│ │         [Klasikçiler]  2 sa        │     │  ← tayfa etiketi (varsa), zaman
│ │         Profilinde gör ›           │     │  ← eylem (tayfada: "Tayfada gör")
│ └───────────────────────────────────┘     │
└───────────────────────────────────────────┘
```

- **İskelet:** ortak satırla aynı dokunma alanı (`ListeKartiSatiri`, tek
  düğme), okunmamışta `okunmamisSatir` zemin, kalın başlık ve sağda nokta
  ("Okunmadı"); okunmuşta başlık normal ağırlıkta. İçerik `tintMango`
  zeminli, `kartKoseleri` köşeli iç kartta.
- **Madalya:** `military_tech_outlined`, `ikonKutusuIkonu` boyutunda,
  `tintMangoUstu`; `kart` zeminli `ikonKutusu` dairesinde. Süstür.
- **Metin:** başlık "Yeni rozet!" (`titleMedium`, `metin`); açıklama
  "Yeni bir rozet kazandın" ya da "Tayfan yeni bir rozet kazandı"
  (`bodyMedium`, `metin`); zaman ve eylem `tintMangoUstu`.
- **Eylem:** kişisel rozette "Profilinde gör" (kendi profilin), tayfa
  rozetinde "Tayfada gör" (tayfanın ana sayfası); hedef `bildirimAdresi`
  ile aynıdır. Hedef kimliği biçimsizse eylem yazılmaz. Eylem ayrı bir
  düğme değildir; bütün kart dokunulur.
- Rozet **adlandırılmaz** (kesin kural 7): kart yalnızca tür, hedef türü ve
  tayfa adından kurulur; yanıttaki başka alanlar okunmaz.

## Durumlar, tema ve yazı ölçeği

- Açık ve koyu temada aynı iskelet; anlam renge dayanmaz (ikon süs, ad
  her zaman yazılı).
- 2× yazı ölçeğinde ad ve kural sarar; ikon üst hizalı kalır.
- Hareket yok.

## Kararlar ve notlar

Bağlayıcı karar [ADR-0033](../../adr/0033-v3-moduller-rozetler-ve-gecis.md)
§3 ve Notlar'dadır (profildeki konum: #300).

- **Bildirim kartı (PS kararı 2026-12-07):** ADR-0033 §3'ün "bildirim
  listesinde rozet kartı" maddesi ile uygulama arasındaki fark kapandı.
  `badge_earned` artık ortak satır yerine adsız rozet kartıyla gösterilir
  (§3); rozet adı, ikonu ya da kişi adı yazılmaz, sunucu sözleşmesi
  değişmedi.
