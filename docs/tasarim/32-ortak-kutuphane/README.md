# Ortak kütüphane ("Ortak eşya")

Üyelerin birbirine ödünç verdiği kitap, kamp malzemesi, masa oyunu ve
aletler (tayfa modülü `library`; istemci ADR-0033 §2 ve Notlar;
Tayfam-Api ADR-0040 §1). Kod `lib/features/kutuphane/`; modül kaydı
`KutuphaneModulu`, ana sayfa kartı `KutuphaneBileseni`
(`shell/kayitlar.dart`).

Bu bölüm **mevcut uygulamadan** (dev, 2026-12-01) belgelenmiştir; HTML
çizim yoktur, yeni karar içermez. Metinler `kutuphane_*` ARB
anahtarlarındadır.

## Kaynak ve kısıtlar

- **İskelet:** listeler ve küçük ekranlar
  ([21](../21-listeler-ve-kucuk-ekranlar/README.md)), hata ve bağlantı
  durumları ([23](../23-hata-ve-baglanti-durumlari/README.md)), çekip
  yenileme ([24](../24-cekip-yenileme/README.md)).
- **Bileşenler:** `TayfamKart`, `ListeKarti`, `BolumBasligi`,
  `BolumEtiketi`, `Etiket` (`EtiketTonu`), `ChoiceChip` / `FilterChip`,
  `FloatingActionButton.extended`, `BirincilEylem`, `YikiciEylem`,
  `MedyaGorseli`, `SozlukGirisi` ([31](../31-katalog-bilesenleri/README.md)
  §4), `TayfamYukleniyor`, `YuklemeHatasi`.
- Modülün görünürlüğüne sunucunun `modules` alanı karar verir; kapalıysa
  (`module-disabled`) kart yer kaplamaz.
- Para, depozito ve ceza yoktur; hiçbir ekran bunlardan söz etmez.

## Akış

```
Ana sayfa "Ortak eşya" kartı ── "Tümü" ─▶ /t/<id>/kutuphane (liste)
                                              │  ⇄ (üst çubuk) ─▶ …/kutuphane/odunclerim
                                              │  + Eşya ekle   ─▶ kalem formu (tam ekran)
                                              ▼
                                       …/kutuphane/<kalemId> (detay)
   üye:   Ödünç iste ─▶ (müsait) istek açılır  | (ödünçte) sıraya girer
   sahibi: Onayla / Reddet ─▶ Teslim ettim (iade tarihi?) ─▶ İade aldım
Ödünç adımı bildirimleri ─▶ kalem detayı (biçimsizse kütüphane)
library_due / library_loan_orphaned ─▶ kütüphane
```

## 1. Ana sayfa kartı (`library`)

`TayfamKart`, başlık "Ortak eşya" (`BolumBasligi`, "Tümü"):

- Özet satırı: "`n` eşya" ya da "`n` eşya, `m` tanesi ödünçte".
- En çok **3** son eklenen kalem (satıra dokununca detay).
- Kütüphane boşsa "Kütüphane henüz boş. …" ve, sunucu `caller_can_add`
  derse, "Eşya ekle" (`add`, ≥ 48 dp).
- Modül ikonu `inventory_2_outlined`.

## 2. Liste (`/t/<id>/kutuphane`)

- Üst çubuk: başlık "Ortak eşya", sağda `swap_horiz` ikon düğmesi
  ("Ödünçlerim"). `caller_can_add` ise sağ altta genişletilmiş FAB
  "Eşya ekle".
- **Süzgeç:** tür çipleri (Tümü · Kitap · Kamp malzemesi · Masa oyunu ·
  Alet · Diğer, `ChoiceChip`) ve "Benim eşyalarım" (`FilterChip`);
  sunucuya sorgu olarak gider.
- **Kalem satırı** (`TayfamKart`): solda kare küçük resim
  (`fotografKucukResim`, `onizlemeKoseleri`; fotoğraf yoksa tür ikonu
  kutusu: kitap `menu_book_outlined`, kamp `backpack_outlined`, oyun
  `casino_outlined`, alet `handyman_outlined`); ad, tür etiketi, durum
  etiketi ve sıra ("Sırada `n` kişi bekliyor"); çağıran sıradaysa
  "Sıradaki yerin: `n`." Dokununca detay.
- **Durum etiketleri:** Müsait (teal) · Ödünçte (mango) · Geri çekildi
  (nötr). Ödüncün **kimde olduğu listede yazılmaz**.
- Boş: "Kütüphane henüz boş. Ödünç verebileceğin bir eşyan varsa ekle.";
  süzgeçte "Bu süzgece uyan eşya yok." Yükleniyor "Eşyalar yükleniyor";
  hata `YuklemeHatasi` + "Tekrar dene". Aşağı çekip yenileme.

## 3. Kalem detayı (`…/kutuphane/<kalemId>`)

Üst çubuk "Eşya" ve `more_vert` menüsü: sahibine "Düzenle", "Geri çek";
diğerlerine "Şikâyet et" (+ tayfa yönetimindekine "Kaldır").

Gövde, yukarıdan aşağı (`kenarMobil` kenar boşluğu):

1. Fotoğraf varsa kapak oranında (`kapakOrani`, `onizlemeKoseleri`).
2. Ad (`titleLarge`), altında tür ve durum etiketleri (`Wrap`).
3. "Sahibi: `ad`" (ada dokununca profil; silinmişse "Silinmiş kullanıcı").
4. Not (varsa) ve "Sırada `n` kişi bekliyor".
5. `BolumBasligi` **"Ödünç"**:
   - Ödünç varsa (yalnızca iki tarafa döner) `TayfamKart` içinde ödünç
     adımları (§4).
   - Sahibiyse ve ödünç yoksa: "Şu an kimsede değil. İstek gelince burada
     görürsün."
   - Diğer üye: müsaitse açıklama ("Para, depozito ya da ceza yok.") +
     **"Ödünç iste"**; ödünçteyse sıra açıklaması + **"Sıraya gir"**;
     sıradaysa kart: "Sıradaki yerin: `n`." + açıklama + "Sıradan çık".
     Kimde olduğu yazılmaz.
6. Sahibine `BolumBasligi` **"Bekleme sırası"**: `ListeKarti` içinde
   "`n`." + ad satırları.

**Kalem bulunamadı** (`library-item-not-found`: geri çekildi, kaldırıldı
ya da hiç yok): ortada ikon, "Bu eşya artık kütüphanede değil",
"Sahibi geri çekmiş ya da kaldırılmış olabilir. …" ve "Kütüphaneye git".
Kalemin adı yazılmaz. Diğer hatalar "Tekrar dene" ile.

**Onaylar** (son adım dolu yıkıcı düğme):

- Geri çek: "Eşyayı geri çek?" — "Bekleyen istekler ve sıra biter, not ve
  fotoğraf silinir. Bu işlem geri alınamaz."
- Kaldır (moderasyon): "Eşyayı kaldır?"
- Şikâyet: mevcut şikâyet sayfası, tür "Ortak eşya", soru "Bu eşyada sorun
  ne?" ([17](../17-sikayet-ve-moderasyon/README.md)).

## 4. Ödünç adımları

İstek → sahibi onaylar → "Teslim ettim" → "İade aldım". İstemci geçişi
kendisi kurmaz; her adımdan sonra sunucunun döndürdüğü durum çizilir.

| Durum | Etiket tonu | Sahibine | Ödünç alana |
| --- | --- | --- | --- |
| İstendi | marka | "Eşyanı ödünç istiyor. …" + Onayla / Reddet | "İsteğin sahibine iletildi; onayını bekliyorsun." + İsteği geri al |
| Onaylandı | marka | "Onayladın. Eşyayı verince "Teslim ettim"e dokun." + Teslim ettim | "Sahibi onayladı. Teslim almak için onunla buluş." + İsteği geri al |
| Teslim edildi | mango | "Eşya ödünçte. Geri alınca "İade aldım"a dokun." + İade aldım | "Eşya sende. İşin bitince sahibine geri ver." |
| İade alındı | teal | "Bu ödünç bitti." | aynı |
| Reddedildi / İptal / Kapandı | nötr | "Bu ödünç bitti." | aynı |

- Karşı tarafın adı satırda ("Ödünç alan:" / "Sahibi:").
- İade tarihi varsa "İade tarihi: 5 Aralık 2026"; geçtiyse nar uyarı
  ikonu + "İade tarihi geçti: …".
- Taraflardan biri tayfadan ayrıldıysa: "Taraflardan biri tayfadan
  ayrıldı. Eşya iade edilmezse kayıt 30 gün sonra kapanır."
- Düğme ikonları: onay `check`, teslim `outbox_outlined`, iade
  `move_to_inbox_outlined`. İşlem sürerken "İşleniyor" yükleniyor.
- **Reddet** onaylı: "İstek kapanır; sırada bekleyen varsa sıradakinin
  isteği açılır."
- **Teslim penceresi:** "Teslim ettin mi?" + "İstersen bir iade tarihi
  koy; tarih geçince ödünç alana bir kez hatırlatılır." + "İade tarihi
  yok" / "Tarih seç" (`event_outlined`; yarından en çok 89 gün sonrası),
  "Değiştir", "Tarihi kaldır".
- Sonuçlar kısa bildirimle: "İstek onaylandı.", "Teslim edildi olarak
  işaretlendi.", "İade alındı; eşya yeniden müsait." …

## 5. Ödünçlerim (`…/kutuphane/odunclerim`)

- Açıklama: "Aldığın ve verdiğin ödünçler. Yalnızca sen ve karşı taraf
  görür."
- `BolumBasligi` "Sürenler" ve "Geçmiş" (sunucunun sırasıyla); her ödünç
  `TayfamKart` içinde kalemin adı ve §4'teki adımlar. Moderatörün
  kaldırdığı kalemde teslim edilmiş ödünç burada açık kalır, sahibi
  iadeyi buradan işaretler.
- Boş: "Henüz ödünç alıp vermedin."

## 6. Kalem formu (tam ekran)

Başlık "Eşya ekle" / "Eşyayı düzenle"; Kaydet ("Kaydediliyor").

- **Tür** (yalnızca eklerken, `ChoiceChip`): Kitap · Kamp malzemesi · Masa
  oyunu · Alet · Diğer. Düzenlemede "Eşyanın türü sonradan değişmez."
- **Ad:** kitapta "Kitabın adı" `SozlukGirisi` (tayfanın önceki
  kitaplarından öneri; ipucu "aynı kitabı aynı adla yaz", en çok 60);
  diğerlerinde "Eşyanın adı" (en çok 80). Tek satır, boşluklar teke iner.
- **Not** (isteğe bağlı, en çok 300; ipucu "Durumu, eksik parçası ya da
  nasıl kullanılacağı gibi.").
- **Fotoğraf** (isteğe bağlı, tek).
- Sunucu reddederse kısa bildirim, girilenler kalır. Yeni kalemde
  `client_request_id` form açıkken sabittir.
- Sınır hataları: en fazla 100 eşya, sırada en fazla 20 kişi (sunucu).

## Bildirimler

Ödünç adımı bildirimleri (istek, sıraya girme, onay, ret, teslim, sıra
sende) listede ve push'ta **içeriksizdir**: eşya, kişi ve tarih yazılmaz
("Bir üye eşyanı ödünç istedi.", "Ödünç isteğin onaylandı." …). İkon
kütüphaneninki, renk kategorisi marka; ret de marka rengindedir. Hedef
kalem detayıdır (biçimsizse kütüphane). `library_due` ve
`library_loan_orphaned` kütüphaneye açılır.

## Durumlar, tema ve yazı ölçeği

- Açık ve koyu tema token'larla; durum etiketleri metinlidir, renk tek
  başına bilgi taşımaz.
- 2× yazı ölçeğinde etiketler `Wrap` ile alt satıra iner; sahip satırı
  tek öğe okunur.

## Gizlilik

- Ödüncün kimde olduğu yalnızca iki tarafa, sıra yalnızca sahibine
  görünür; istemci de fazlasını göstermez.
- Listeler yalnızca bellektedir (ADR-0006).

## Kararlar ve notlar

Bağlayıcı kararlar [ADR-0033](../../adr/0033-v3-moduller-rozetler-ve-gecis.md)
§2, §4 ve Notlar'dadır (ödünç bildirimleri: platform sahibi, 2026-11-23).
