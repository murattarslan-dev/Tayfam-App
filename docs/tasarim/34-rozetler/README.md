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

`badge_earned` uygulama içi bildirimi: bildirim listesinde ortak satır
iskeleti, ikon `military_tech_outlined`, renk kategorisi etkinlik; metin
"Yeni bir rozet kazandın" ya da "Tayfan yeni bir rozet kazandı". Rozet
**adlandırılmaz**. Kişisel rozette kendi profiline, tayfa rozetinde
tayfanın ana sayfasına açılır. Push yoktur.

## Durumlar, tema ve yazı ölçeği

- Açık ve koyu temada aynı iskelet; anlam renge dayanmaz (ikon süs, ad
  her zaman yazılı).
- 2× yazı ölçeğinde ad ve kural sarar; ikon üst hizalı kalır.
- Hareket yok.

## Kararlar ve notlar

Bağlayıcı karar [ADR-0033](../../adr/0033-v3-moduller-rozetler-ve-gecis.md)
§3 ve Notlar'dadır (profildeki konum: #300). Kodla ADR arasındaki fark:
ADR-0033 §3 `badge_earned`'ın "bildirim listesinde rozet kartı olarak"
gösterilmesini söyler; uygulamada ayrı bir rozet kartı yoktur, ortak
bildirim satırı kullanılır ve rozet adlandırılmaz.
