# ADR-0003: Gezinme iskeleti ve yönlendirme

- **Durum:** Kabul edildi; sekme listesi ve rozet satırı
  [ADR-0030](0030-kesfet-sekmesi-ve-bildirim-zili.md) ile değişti
  (Bildirimler → Keşfet, 2026-11-17)
- **Tarih:** 2026-11-09
- **Karar veren:** Murat Arslan
- **İlgili:** [ADR-0002](0002-modul-yapisi.md); Notion: Proje Planı §4 Kullanıcı Akışı, Tasarım Standartları

## Bağlam

Kullanıcı birden çok tayfaya üye olabilir; asıl kullanıcı (kulüp üyesi)
çoğunlukla tek bir tayfayı kullanır. Notion'daki kullanıcı akışına göre
onaylı üye uygulamayı açınca doğrudan tayfasının ana sayfasını görür; linksiz
gelen kullanıcı "Tayfa kodum var" ve "Tayfa oluştur" seçeneklerini görür.
Tayfa modülleri tayfadan tayfaya açık ya da kapalıdır (ADR-0002); birebir
mesajlar ve bildirimler tayfadan bağımsızdır.

## Karar

### Tayfa merkezli, dört sabit sekme

- **Üst çubuk:** Aktif tayfanın adı. Dokununca alttan tayfa değiştirme
  paneli açılır: tayfalarım, kodla katıl, tayfa oluştur.
- **Alt sekmeler (sabit, sırasıyla):**
  1. **Tayfa:** aktif tayfanın ana sayfası; yaklaşan etkinlikler, son
     duyurular. Açık modüller (duyuru, etkinlik, soru-cevap, anket) bu
     sekmenin içinde kart ve alt gezinme olarak yer alır.
  2. **Sohbet:** iki bölüm: aktif tayfanın kanalları ve tüm birebir mesajlar.
  3. **Bildirimler:** tüm tayfalar için tek liste.
  4. **Profil:** profil, arkadaşlar ve referans kodu, oturumlar, ayarlar.
- Sekmeler modüllere bağlı değildir; tayfa değişince iskelet değişmez,
  yalnızca Tayfa sekmesinin içeriği değişir.
- Sekmelerde ikon ve etiket birlikte kullanılır; okunmamış rozeti yalnızca
  Sohbet ve Bildirimler'de, sayı olarak ve ekran okuyucu etiketiyle.
- **Tayfası olmayan kullanıcı:** Tayfa sekmesi karşılama ekranını gösterir
  ("Tayfa kodum var", "Tayfa oluştur"); diğer sekmeler çalışır.
- **Geniş ekran (tablet; ADR-0011):** Aynı dört öğe solda dikey gezinme çubuğu
  (navigation rail) olarak gösterilir. Kırılım noktası tema ADR'siyle
  belirlenir.

### Yönlendirme

- Yönlendirme için **`go_router`** kullanılır (Flutter ekibinin paketi).
- Dört sekme `StatefulShellRoute` ile kurulur; her sekme kendi geçmişini ve
  kaydırma durumunu korur. Geri tuşu önce sekmenin kendi geçmişinde geri
  gider.
- Tayfaya bağlı adresler tayfa kimliğini taşır (`/t/<tayfaId>/…`); derin
  linkler ve web geliştirme derlemesinin adres çubuğu buna göre çalışır.
  Ayrıntılı adres tablosu derin link işiyle birlikte yazılır.
- Her yönlendirmede oturum durumu kontrol edilir (giriş yok → giriş; kayıt
  bekliyor → kayıt; yeniden onay → onay). Bu kontrol yetki değildir; yetki
  sunucudadır (CLAUDE.md, kesin kural 5).
- Adresteki tayfa kimliği girdi kabul edilir: kullanıcının üye olmadığı bir
  tayfaya gelen adres, sunucunun cevabına göre hata ya da katılım ekranına
  döner; istemci içerik varsaymaz.
- Davet ve referans linkleri bu yönlendiriciden geçer ve CLAUDE.md kesin
  kural 9'a uyar (davet token'ı fragment'ta, hiçbir yere yazılmaz).

## Gerekçe

- Notion'daki "onaylı üye doğrudan tayfa ana sayfasını görür" akışını tek
  dokunuşla karşılıyor.
- Sabit iskelet öngörülebilir; modüle bağlı sekme, kapalı modüllü tayfaya
  geçildiğinde kaybolurdu (ui-ux-pro-max: `bottom-nav-limit`,
  `back-behavior`, `nav-hierarchy`).
- `go_router` derin linkler ve sekme başına geçmiş için
  standart çözüm; ek durum yönetimi kütüphanesi gerektirmiyor (ADR-0001).

## Sonuçlar

- Bağımlılık: `go_router`.
- Tayfa geçişi aktif tayfa provider'ını değiştirir; tayfaya bağlı durum
  `autoDispose` ile bırakılır (ADR-0001).
- Keşfet ve etkinlik fotoğrafları Faz 2'dedir (platform sahibi, 2026-11-09;
  MVP kapsamı değişmedi, herkese açık vitrin sayfası da eklenmedi). Faz 2'de
  ayrı bir sekme yerine tayfası olmayan kullanıcının karşılama ekranına ve
  tayfa değiştirme paneline girmesi öneridir; yeri o fazın ADR'sinde
  kesinleşir. Keşfette yaşa göre ek kısıt yoktur (Notion: Kötüye Kullanım,
  §3).

## Değerlendirilen alternatifler

- **Genel bakış merkezli** (Tayfalar / Mesajlar / Bildirimler / Profil,
  tayfanın içinde ayrı sekmeler): çok tayfalı kullanıcı için düzenli, ama
  asıl kullanıcıya her açılışta fazladan dokunuş ve Notion akışıyla çelişki.
- **Modüllere bağlı sekmeler** (ayrı Etkinlikler sekmesi): kapalı modülde
  iskelet değişiyor.
- **Navigator 2.0'ı elle kullanmak:** daha çok kod, aynı sonuç.

## Notlar

- **2026-11-17 (platform sahibi, sohbette; issue #214):** Sekmeler
  **Tayfa, Sohbet, Keşfet, Profil**. Bildirimler sekme değildir; Tayfa
  sekmesinin (ana sayfa ve karşılama) ve Keşfet'in üst çubuğundaki
  zilden sekmelerin üstünde açılır (`push`). Okunmamış rozeti sekmelerde
  yalnızca Sohbet'te, ayrıca zilde. Ayrıntı:
  [ADR-0030](0030-kesfet-sekmesi-ve-bildirim-zili.md). Yukarıdaki
  "Bildirimler" sekmesi ve "Faz 2'de ayrı bir sekme yerine" önerisi bu
  kararla geçersizdir.

- **2026-11-14 (platform sahibi, sohbette; issue #185): kişiye dokununca
  kişi profili.** Bir kullanıcının avatarı ya da adı nerede görünüyorsa
  oraya dokununca `Adresler.kisi(id)` `context.push` ile açılır (geri tuşu
  önceki ekrana döner; kendi adında kendi kişi profili). Tek bileşen:
  `core/kullanici/kisiye_dokun.dart` (`KisiyeDokun`, `kisiyiAc`;
  `kisiyiAc` arkadaş özelliğinden core'a taşındı). Dokunma alanı en az
  48 dp; ekran okuyucu "`Ad` profilini aç" (`kisi_profilini_ac`) okur,
  kaybolan bağlam (tarih, "Organizatör") ipucu olarak verilir; avatar süs
  kalır. Satırın kendi eylemi (mesaja uzun basma, "Çıkar", "Faydalı",
  konuşmayı açma) değişmez; profil yalnızca avatar ve ada dokununca
  açılır. Üyeler ekranında satır üye işlemleri sayfasını açar ve sayfanın
  en üstünde "Profili gör" (`kisi_profili_gor`) vardır (moderasyon
  kuyruğundaki "Üye işlemleri" de aynı sayfa); işlem yoksa satır doğrudan
  profili açar. İstisnalar: seçim ekranları (kanal kişi seçici: dokunmak
  seçer), gizli ankette oy verenler (hiç gösterilmez), silinmiş hesap
  (kimlik yok ya da ad önbelleği "Silinmiş kullanıcı"). Profil
  açılamazsa (engel, bulunamadı) kişi profili ekranının hata durumu
  gösterilir; istemci önceden karar vermez. Kimlik adreste girdidir;
  loglanmaz.
- **2026-11-13 (platform sahibi, sohbette; tayfa ana sayfası yeniden
  tasarımı):** Tayfa sekmesindeki ayrı modül alt gezinmesi kaldırıldı
  (`TayfaModule.gezinmeGirisi`). Modüllere tayfa ana sayfasındaki
  bölümlerin "Tümü" bağlantılarından gidilir; modül rotaları
  (`/t/<tayfaId>/etkinlikler` …) aynen durur. Tayfa adına dokununca tayfa
  değiştirme paneli, sağ üstteki ⋯ tayfa menüsü (alttan sayfa;
  yönetici/moderatörde en üstte "Tayfa ayarları"), kişi+ ikonu davet
  linki oluşturma açılır. Tayfa ayarları ve alt ekranları tam ekran
  sayfalardır; alttan sayfalar yalnızca kısa işler içindir (Oluştur,
  tayfa menüsü, tayfa değiştirme, üye işlemleri, yeni davet linki).
  Ayrıntı: ADR-0015 Notlar 2026-11-13.

## Ek (2026-12-01): sekme geçmişi ve çıkış onayı

Platform sahibinin isteği: sekme kökünde geri tuşu uygulamayı kapatmamalı.

- Geri tuşu önce açık sekmenin yığınında geri gider (değişmedi).
- Sekmenin kökündeyken önceki ziyaret edilen sekmeye dönülür. Kabuk
  ziyaret edilen sekmelerin sırasını tutar; her sekme bir kez bulunur,
  yeniden açılan sona taşınır. Dokunma, derin link ve bildirimle açılan
  sekmeler de geçmişe yazılır. Geçmiş yalnızca bellektedir.
- Önceki sekme yoksa Tayfa sekmesine (ana sayfa) dönülür.
- Tayfa sekmesinin kökünde ilk basış 2 saniyelik kısa bildirim gösterir
  ("Çıkmak için bir kez daha geri tuşuna bas"). Bildirim görünürken ikinci
  basış uygulamadan çıkar; bildirim kaybolduktan sonraki basış bildirimi
  yeniden gösterir.
- Uygulama: kabukta `PopScope(canPop: false)`; go_router sekme yığını geri
  gidemeyince geri tuşunu kabuğun sayfasına bırakır.
