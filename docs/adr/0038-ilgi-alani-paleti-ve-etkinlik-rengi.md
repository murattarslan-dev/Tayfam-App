# ADR-0038: İlgi alanı paleti ve etkinlik rengi

- **Durum:** Kabul edildi (platform sahibi, sohbet 2026-12-07 14:28;
  palet ve renk kaynağı koordinatör kararı, PS renkleri koordinatöre
  bıraktı)
- **Tarih:** 2026-12-07
- **Karar veren:** Murat Arslan
- **İlgili:** [ADR-0004](0004-tema-ve-bilesen-dili.md) (Notlar 2026-11-10,
  etkinlik türü renkleri; bu ADR onun yerini alır),
  [ADR-0024](0024-dinamik-tur-katalogu-ve-bilesen-kaydi.md),
  [ADR-0035](0035-cift-dil-tr-en.md); Tayfam-Api ADR-0025 "Notlar
  2026-12-07"; proje dokümanı `tayfam/11-marka-ve-tasarim.md` §2;
  issue #421 (App), Tayfam-Api #405
- **Değiştirdiği:** ADR-0004 Notlar 2026-11-10 tablosu ("her etkinlik
  türünün kendi rengi")

## Bağlam

Etkinlik türleri yedi renkli bir tabloyla (konvoy mango, kamp orman yeşili,
yürüyüş turkuaz, balık deniz mavisi, oyun brand, spor nar, genel lavanta
gri) renklendiriliyordu; katalog 65 türe ve 15 ilgi alanına (14 + Genel)
büyüdükten sonra türlerin çoğu ilgi alanından ödünç renk alıyor, dokuz ilgi
alanı ise hiç renk taşımadan Genel görünüyordu. Renk eşlemesi istemcideki
sabit bir haritadaydı (`katalog_renkleri.dart`); panelden eklenen ilgi
alanı renk alamıyordu.

Ayrıca tür renkleri yalnızca "dolgu üzerindeki metin ≥ 4.5:1" ile
denetleniyordu; açık temada mango (#FFB000) beyaz kartta 1.83:1 kalıyor,
şerit ya da avatar olarak kart üstünde seçilmiyordu.

## Karar

### 1. Renk ilgi alanınındır; etkinlik ana ilgi alanının rengini alır

- Her ilgi alanının ayrı bir rengi vardır.
- Bir etkinliğin (türün) rengi, türünün **ana ilgi alanının**
  (`interest_keys[0]`) rengidir. Türün kendi rengi yoktur.
- İlgi alanı bilinmiyorsa (katalog gelmedi, kayıt yok, tür ilgi alanısız)
  renk **Genel** (lavanta gri).
- Renk tek başına anlam taşımaz: ilgi alanı ve tür adı (ve ikonu) her
  zaman yazılıdır.

### 2. Kaynak: katalogda renk anahtarı, istemcide sabit palet

- Katalogdaki ilgi alanı `color` alanında paletten bir **anahtar** taşır
  (sözleşme: `InterestColor`); serbest hex yoktur. Panelde renk listeden
  seçilir, yeni ilgi alanında zorunludur (Tayfam-Api ADR-0025 Notlar).
- Palet istemcidedir: `core/tema/tayfam_ilgi_renkleri.dart`
  (`IlgiRengi`, `TayfamIlgiRenkleri`, `context.ilgiRenkleri`). Ham hex
  yalnızca bu dosyadadır. Her anahtar iki temada ayrı bir dolgu/metin
  çifti taşır.
- Sözleşme anahtarı → palet: `core/katalog/katalog_renkleri.dart`
  (`ilgiRengi`, `ilgiAlaniRengi`, `turRengi`). Üretilmiş enum'un
  `unknown` değeri (sunucunun eklediği, bu sürümün bilmediği anahtar)
  **Genel**'e düşer; hata sayılmaz.
- Eski `TayfamTurRenkleri` / `TurRengi` ve anahtar haritası kaldırıldı.
  Katalogsuz tanıtım çipleri (`TanitimTuru`) türün seed'deki ana ilgi
  alanının rengini kullanır.
- Tayfa avatarının harf kutusu tayfanın ilk ilgi alanının rengidir
  (katalogdan; avatar artık `katalogProvider`'ı izler).

### 3. Palet: 15 renk, iki tema, ölçülmüş kontrast

Eşikler: dolgu üzerindeki metin/ikon (ink #1B1036 ya da beyaz) **≥ 4.5:1**;
dolgu temanın kart zemininde (açık #FFFFFF, koyu #261A47) şekil/şerit
olarak **≥ 3:1**. Tropik paletin renkleri korunabildiği yerde korundu
(mango, orman, deniz, nar, brand, turkuaz, lavanta); açık temada beyaz kartta
3:1'i tutmayan parlak tonlar bir ton koyulaştırıldı, koyu tonlar (orman,
mor, tarçın, bordo, çivit, petrol) açık temada beyaz yazı taşır. Koyu temada
parlak tonlar olduğu gibi, koyu tonlar açıldı (mor = brand-dark #A98BFF).
Tonlar `tool/renk/ilgi_paleti.py`'nin hesapladığı kontrastlara göre
seçildi; betik tabloyu dosyadaki değerlerden üretir.

| Anahtar | Ad (tr / en) | İlgi alanı (seed) | Açık dolgu | Açık metin | Açık: metin · kart | Koyu dolgu | Koyu metin | Koyu: metin · kart | Mor yüzeyde (bilgi) |
|---|---|---|---|---|---|---|---|---|---|
| `mango` | Mango / Mango | automotive | #C48806 | ink | 5.85 · 3.06 | #FFB000 | ink | 9.76 · 8.68 | 4.00 |
| `orman` | Orman yeşili / Forest green | nature | #1F7A45 | beyaz | 5.35 · 5.35 | #2F9E5B | ink | 5.25 · 4.66 | 2.15 |
| `deniz` | Deniz mavisi / Sea blue | water | #3D8BEA | ink | 5.18 · 3.45 | #3D8BEA | ink | 5.18 · 4.60 | 2.12 |
| `nar` | Nar / Pomegranate | sports | #FF3D68 | ink | 5.21 · 3.43 | #FF3D68 | ink | 5.21 · 4.63 | 2.13 |
| `mor` | Mor / Purple | games | #5B2BE0 | beyaz | 7.33 · 7.33 | #A98BFF | ink | 6.66 · 5.92 | 2.73 |
| `turkuaz` | Turkuaz / Turquoise | travel | #009E94 | ink | 5.38 · 3.32 | #00C2A8 | ink | 7.91 · 7.03 | 3.24 |
| `fistik` | Fıstık yeşili / Pistachio | environment | #51A71E | ink | 5.87 · 3.05 | #6CC24A | ink | 8.05 · 7.16 | 3.30 |
| `tarcin` | Tarçın / Cinnamon | animals | #8C5530 | beyaz | 6.07 · 6.07 | #B5764A | ink | 4.82 · 4.28 | 1.97 |
| `bordo` | Bordo / Burgundy | books | #A3264B | beyaz | 7.15 · 7.15 | #C23A60 | beyaz | 5.16 · 3.08 | 1.42 |
| `fusya` | Fuşya / Fuchsia | arts | #D44CB5 | ink | 4.69 · 3.82 | #D44CB5 | ink | 4.69 · 4.16 | 1.92 |
| `limon` | Limon / Lemon | learning | #9B9701 | ink | 5.81 · 3.08 | #D8D200 | ink | 11.19 · 9.94 | 4.58 |
| `mandalina` | Mandalina / Tangerine | food | #EF6C08 | ink | 5.81 · 3.08 | #FF7A2F | ink | 6.88 · 6.11 | 2.82 |
| `civit` | Çivit / Indigo | faith | #3949AB | beyaz | 7.73 · 7.73 | #5566D6 | beyaz | 4.93 · 3.22 | 1.49 |
| `petrol` | Petrol mavisi / Petrol blue | education | #0B6E99 | beyaz | 5.67 · 5.67 | #2BB0E8 | ink | 7.22 · 6.42 | 2.96 |
| `lavanta` | Lavanta gri / Lavender grey | general (Genel) | #8A7FA8 | ink | 4.84 · 3.70 | #8A7FA8 | ink | 4.84 · 4.30 | 1.98 |

En yakın çiftler (acik, OKLab ΔE): mango–limon 0.075, fistik–limon 0.093, mango–mandalina 0.094, mor–civit 0.105

En yakın çiftler (koyu, OKLab ΔE): deniz–civit 0.095, mango–limon 0.099, deniz–petrol 0.102, turkuaz–fistik 0.115

"Mor yüzeyde" sütunu yalnızca bilgidir: tayfa ana sayfasının mor üst
bölümünde iki temada koyu tonlar kullanılır (ADR-0004 Notlar 2026-11-12,
madde 4); çip orada da adıyla okunur (metin kontrastı aynı), eşik yoktur.
Eski tür tablosunda da deniz ve nar mor yüzeyde ~2.1:1 idi.

### 4. Test

- `kontrast_test.dart`: her anahtar, iki temada metin ≥ 4.5 ve kart ≥ 3.
- `katalog_test.dart`: sözleşmenin her rengi aynı adlı palet anahtarına
  gider, `unknown` → Genel, tür → ana ilgi alanı rengi.
- `etkinlik_turu_cipi_test.dart`: ilgi alanı ve tür çipleri açık/koyu,
  2× yazı ölçeği; bilinmeyen renk anahtarlı ilgi alanı Genel çizilir.

## Gerekçe

- Kullanıcı etkinliği türünden çok ilgi alanıyla tanır (Keşfet, tayfa);
  15 renk 65 türden ayırt edilebilir, ilgi alanı rengi tayfa avatarıyla da
  tutarlı olur.
- Anahtar + istemci paleti: hex sunucudan gelseydi kontrast ve iki tema
  garantisi kaybolurdu; anahtar, panelin renk seçmesine izin verirken
  erişilebilirliği istemcide sabit tutar.
- Bilinmeyen anahtarın Genel'e düşmesi palete sürüm beklemeden renk
  eklemeyi güvenli kılar.

## Sonuçlar

- Açık temada mango, turkuaz, fıstık, limon ve mandalina çipleri marka
  tonundan bir ton koyudur (kart kontrastı için). Marka logosu ve diğer
  token'lar değişmez.
- Aynı ilgi alanındaki türler aynı rengi taşır (kamp ve yürüyüş orman).
- Yeni palet anahtarı: önce istemci (`IlgiRengi` + iki temada çift +
  kontrast testi), sonra Tayfam-Api (`InterestColor` enum'u, CHECK,
  panel listesi). Sıra tersine dönerse yeni anahtar eski istemcide Genel
  görünür, bir şey bozulmaz.
- Palet 15 renkte birbirine yakın çiftler barındırır (açıkta mango–limon,
  koyuda deniz–çivit; OKLab ΔE ≈ 0.08–0.10); ad her zaman yazılı olduğu
  için kabul edildi.

## Değerlendirilen alternatifler

- **Katalogda serbest hex:** panel her rengi seçebilirdi, ama iki tema ve
  kontrast garantisi sunucudaki içeriğe kalırdı. Platform sahibi istemedi.
- **Tür başına renk (eski tablo):** 65 türde ayırt edilebilir renk yok;
  türler zaten ilgi alanından ödünç alıyordu.
- **Tek tonlu palet (iki temada aynı dolgu):** ink yazıyla iki temada 3:1
  için parlaklık bandı çok dar (göreli parlaklık 0.21–0.30); 15 renk yalnız
  tonla ayrışmıyordu.
