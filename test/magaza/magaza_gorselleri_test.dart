// Mağaza ekran görüntüleri (T-22 Google Play, T-11 App Store, T-78).
//
// Uygulamanın gerçek ekranlarını demo verisiyle ([demoTasimasi]) çizer ve
// Hanio'nun mağaza görsellerindeki düzene yerleştirir ([MagazaCercevesi];
// `tayfam/19-aso-ve-magaza-gorselleri.md` §4): dönüşümlü zemin, büyük harf
// modül etiketi, iki satır başlık, alt başlık, alttan taşan telefon ve
// eğik bilgi kartları. Türkçe ve İngilizce iki set. Cihaz ve ağ kullanılmaz.
//
// Her `flutter test`te ekranlar çizilir ve tanımsız istek ya da provider
// hatası olmadığı denetlenir. PNG yalnızca `MAGAZA_CIKTI` ortam değişkeni
// verilince yazılır:
//
//   TZ=Europe/Istanbul MAGAZA_CIKTI=build/magaza \
//     flutter test test/magaza/magaza_gorselleri_test.dart
//
// Çıktı: `$MAGAZA_CIKTI/<tr|en>/play/0N-<ad>.png` (1080 × 1920) ve
// `$MAGAZA_CIKTI/<tr|en>/ios/0N-<ad>.png` (1320 × 2868); saydamlık kanalı
// yok.
// CI'da `.github/workflows/magaza-gorselleri.yml` üretir ve artifact olarak
// yükler.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/gezinme/adresler.dart';
import 'package:tayfam/core/tayfa/aktif_tayfa.dart';
import 'package:tayfam/core/tema/tayfam_typography.dart';

import '../features/tayfa/sahteler.dart' show SahteTayfaTasima;
import '../yardimcilar.dart';
import 'cerceve.dart';
import 'demo_verisi.dart';
import 'png.dart';

/// İki dilli metin (görselin kendi yazıları; uygulamanın arayüzü değil).
final class Metin {
  const Metin(this.tr, this.en);

  final String tr;
  final String en;

  String dilde(String dil) => dil == 'en' ? en : tr;
}

/// Yüzen kartın iki dilli tanımı.
final class KartTanimi {
  const KartTanimi({
    required this.ikon,
    required this.ton,
    required this.baslik,
    required this.aciklama,
    required this.x,
    required this.y,
    this.aci = 0,
  });

  final IconData ikon;
  final KartTonu ton;
  final Metin baslik;
  final Metin aciklama;
  final double x;
  final double y;
  final double aci;

  YuzenKart dilde(String dil) => YuzenKart(
    ikon: ikon,
    ton: ton,
    baslik: baslik.dilde(dil),
    aciklama: aciklama.dilde(dil),
    x: x,
    y: y,
    aci: aci,
  );
}

/// Bir mağaza görseli: dosya adı, üst yazılar, kartlar ve ekranı hazırlayan
/// adımlar (`tayfam/19-aso-ve-magaza-gorselleri.md` §4).
final class MagazaEkrani {
  const MagazaEkrani({
    required this.ad,
    required this.zemin,
    required this.etiket,
    required this.baslik,
    required this.altBaslik,
    required this.hazirla,
    this.kartlar = const [],
    this.gorunmeli = const [],
    this.durumCubuguAcik = false,
    this.durumCubuguZemini = false,
  });

  /// Dosya adı (sıra numarasıyla birlikte).
  final String ad;

  final MagazaZemini zemin;

  /// Büyük harfle yazılmış modül etiketi (PS kararı 2026-12-12).
  final Metin etiket;
  final Metin baslik;
  final Metin altBaslik;
  final List<KartTanimi> kartlar;

  /// Telefon ekranının tuvalde görünen kısmında tamamen görünmesi gereken
  /// metinler (parçası yeter; demo içeriği, iki dilde aynı).
  final List<String> gorunmeli;

  /// Uygulama açıldıktan sonra ekrana gitme ve kaydırma.
  final Future<void> Function(WidgetTester tester, MagazaHedefi hedef) hazirla;

  final bool durumCubuguAcik;
  final bool durumCubuguZemini;
}

Future<void> _git(WidgetTester tester, String adres) async {
  yonlendiriciyiAl(tester).go(adres);
  await tester.pumpAndSettle();
}

Future<void> _tayfaSec(WidgetTester tester, String tayfaId) async {
  tester.container().read(aktifTayfaIdProvider.notifier).sec(tayfaId);
  await tester.pumpAndSettle();
}

/// [bulucu]'yu ekranın üstüne (durum çubuğunun hemen altına) kaydırır.
/// Konumlar tuval birimindedir; telefon ekranı [FittedBox] ile ölçeklendiği
/// için kaydırma miktarı ekran birimine çevrilir.
Future<void> _basaKaydir(
  WidgetTester tester,
  MagazaHedefi hedef,
  Finder bulucu, {
  double bosluk = 8,
}) async {
  final ekranAlani = tester.getRect(find.byKey(icerikAlaniAnahtari));
  final olcek = ekranAlani.height / hedef.ekran.height;
  final ust = tester.getRect(bulucu.first).top;
  final konum = Scrollable.of(tester.element(bulucu.first)).position;
  final kayma = (ust - ekranAlani.top) / olcek - hedef.ustBosluk - bosluk;
  konum.jumpTo(
    (konum.pixels + kayma).clamp(konum.minScrollExtent, konum.maxScrollExtent),
  );
  await tester.pumpAndSettle();
}

final List<MagazaEkrani> magazaEkranlari = [
  MagazaEkrani(
    ad: '01-tayfa',
    zemin: MagazaZemini.mor,
    etiket: const Metin('TAYFA', 'TAYFA'),
    baslik: const Metin(
      'Arkadaş grubun tek yerde',
      'Your friend group, in one place',
    ),
    altBaslik: const Metin(
      'Etkinlik, duyuru, anket ve sohbet bir arada',
      'Events, announcements, polls and chat together',
    ),
    durumCubuguAcik: true,
    kartlar: const [
      KartTanimi(
        ikon: Icons.event_available,
        ton: KartTonu.teal,
        baslik: Metin('9 kişi geliyor', '9 people going'),
        aciklama: Metin('Cuma halı saha maçı', 'Friday five-a-side'),
        x: 0.52,
        y: 0.5,
        aci: 3,
      ),
      KartTanimi(
        ikon: Icons.push_pin_outlined,
        ton: KartTonu.mango,
        baslik: Metin('Duyuru sabitlendi', 'Pinned post'),
        aciklama: Metin('En üstte, herkes görür', 'Pinned for everyone'),
        x: -0.03,
        y: 0.86,
        aci: -3,
      ),
    ],
    hazirla: (tester, _) async {
      await _tayfaSec(tester, cumaId);
      await _git(tester, Adresler.tayfa(cumaId));
    },
  ),
  MagazaEkrani(
    ad: '02-etkinlik',
    zemin: MagazaZemini.acik,
    etiket: const Metin('ETKİNLİK', 'EVENTS'),
    baslik: const Metin(
      'Buluşmayı planla, kim geliyor gör',
      "Plan it, see who's coming",
    ),
    altBaslik: const Metin(
      'Katılım, kontenjan ve bekleme listesi',
      'RSVPs, capacity and a waitlist',
    ),
    kartlar: const [
      KartTanimi(
        ikon: Icons.groups_outlined,
        ton: KartTonu.marka,
        baslik: Metin('9 / 10 kişi', '9 / 10 people'),
        aciklama: Metin('Bir yer kaldı', 'One spot left'),
        x: -0.03,
        y: 0.8,
        aci: -3,
      ),
      KartTanimi(
        ikon: Icons.calendar_month_outlined,
        ton: KartTonu.teal,
        baslik: Metin('Takvime eklendi', 'In your calendar'),
        aciklama: Metin('Cuma 21:00', 'Friday 21:00'),
        x: 0.53,
        y: 0.33,
        aci: 3,
      ),
    ],
    hazirla: (tester, _) async {
      await _tayfaSec(tester, cumaId);
      await _git(tester, Adresler.etkinlik(cumaId, macId));
    },
  ),
  MagazaEkrani(
    ad: '03-anket',
    zemin: MagazaZemini.mor,
    etiket: const Metin('ANKET', 'POLLS'),
    baslik: const Metin('Kararı anketle verin', 'Let the group decide'),
    altBaslik: const Metin(
      'Açık ya da gizli, tek dokunuşla oy',
      'Open or secret, one tap to vote',
    ),
    kartlar: const [
      KartTanimi(
        ikon: Icons.how_to_vote_outlined,
        ton: KartTonu.marka,
        baslik: Metin('Oyun kaydedildi', 'Vote recorded'),
        aciklama: Metin('11 kişi oy verdi', '11 people voted'),
        x: 0.52,
        y: 0.63,
        aci: 3,
      ),
    ],
    hazirla: (tester, _) async {
      await _tayfaSec(tester, cumaId);
      await _git(tester, Adresler.anket(cumaId, yilbasiAnketiId));
    },
  ),
  MagazaEkrani(
    ad: '04-kamp',
    zemin: MagazaZemini.acik,
    etiket: const Metin('KAMP', 'CAMPING'),
    baslik: const Metin(
      'Kim ne getiriyor, belli olsun',
      'Who brings what? Sorted',
    ),
    altBaslik: const Metin(
      'Malzeme listesinde herkes kendi satırını alır',
      'Everyone claims their line on the gear list',
    ),
    durumCubuguZemini: true,
    kartlar: const [
      KartTanimi(
        ikon: Icons.check_circle_outline,
        ton: KartTonu.teal,
        baslik: Metin('5 / 7 üstlenildi', '5 / 7 claimed'),
        aciklama: Metin('İki malzeme kaldı', 'Two items left'),
        x: 0.52,
        y: 0.52,
        aci: 3,
      ),
    ],
    hazirla: (tester, hedef) async {
      await _tayfaSec(tester, kazdagiId);
      await _git(tester, Adresler.etkinlik(kazdagiId, kampId));
      await _basaKaydir(
        tester,
        hedef,
        find.textContaining(RegExp(r'^(Malzeme listesi|Gear list)$')),
      );
    },
  ),
  MagazaEkrani(
    ad: '05-skor',
    zemin: MagazaZemini.mor,
    etiket: const Metin('SKOR', 'SCORES'),
    baslik: const Metin('Skor tut, kazananı gör', 'Keep score, crown a winner'),
    altBaslik: const Metin(
      'Okey, tavla, maç: her etkinliğe kendi aracı',
      'Card games, matches: tools for every event',
    ),
    durumCubuguZemini: true,
    kartlar: const [
      KartTanimi(
        ikon: Icons.emoji_events_outlined,
        ton: KartTonu.mango,
        baslik: Metin('Kazanan: Ece B.', 'Winner: Ece B.'),
        aciklama: Metin('101 Okey, 3 el', '101 Okey, 3 rounds'),
        x: 0.52,
        y: 0.47,
        aci: 3,
      ),
    ],
    hazirla: (tester, hedef) async {
      await _tayfaSec(tester, cumaId);
      await _git(tester, Adresler.etkinlik(cumaId, okeyId));
      await _basaKaydir(
        tester,
        hedef,
        find.textContaining(RegExp(r'^(Yazboz|Scoreboard)$')),
      );
    },
  ),
  MagazaEkrani(
    ad: '06-sohbet',
    zemin: MagazaZemini.acik,
    etiket: const Metin('SOHBET', 'CHAT'),
    baslik: const Metin(
      'Sohbet et, birebir şifreli',
      'Chat, with encrypted DMs',
    ),
    altBaslik: const Metin(
      'Tayfa ve etkinlik kanalları, uçtan uca şifreli DM',
      'Group and event channels, end-to-end encrypted DMs',
    ),
    kartlar: const [
      KartTanimi(
        ikon: Icons.lock_outline,
        ton: KartTonu.teal,
        baslik: Metin('Uçtan uca şifreli', 'Encrypted DMs'),
        aciklama: Metin('Birebir mesajlarda', 'End to end'),
        x: 0.52,
        y: 0.62,
        aci: 3,
      ),
    ],
    hazirla: (tester, _) async {
      await _tayfaSec(tester, cumaId);
      await _git(tester, Adresler.kanal(cumaId, cumaGenelKanalId));
    },
  ),
  MagazaEkrani(
    ad: '07-kesfet',
    zemin: MagazaZemini.mor,
    etiket: const Metin('KEŞFET', 'DISCOVER'),
    baslik: const Metin(
      'Yakındaki etkinlikleri keşfet',
      'Discover events nearby',
    ),
    altBaslik: const Metin(
      'Halka açık buluşmalar, yeni tayfalar',
      'Public meetups and new tayfas',
    ),
    kartlar: const [
      KartTanimi(
        ikon: Icons.favorite_border,
        ton: KartTonu.nar,
        baslik: Metin('Arkadaşın katılıyor', 'Friend going'),
        aciklama: Metin('Ece bu yürüyüşte', 'Ece is going'),
        x: 0.52,
        y: 0.47,
        aci: 3,
      ),
    ],
    hazirla: (tester, hedef) async {
      await _tayfaSec(tester, cumaId);
      await _git(tester, Adresler.kesfet);
      // Açıklama paragrafını geç: ilk kart ekranın üstünde başlasın.
      await _basaKaydir(
        tester,
        hedef,
        find.textContaining('Belgrad Ormanı'),
        bosluk: 118,
      );
    },
  ),
  MagazaEkrani(
    ad: '08-kulup',
    zemin: MagazaZemini.acik,
    etiket: const Metin('KULÜP', 'CLUBS'),
    baslik: const Metin('Büyük kulüp de sığar', 'Big clubs fit too'),
    altBaslik: const Metin(
      'Konvoy, roller ve davet linkiyle',
      'Convoys, roles and invite links',
    ),
    durumCubuguAcik: true,
    kartlar: const [
      KartTanimi(
        ikon: Icons.link,
        ton: KartTonu.marka,
        baslik: Metin('Davet linki hazır', 'Invite link ready'),
        aciklama: Metin('Tek dokunuşla katılım', 'Join with one tap'),
        x: 0.52,
        y: 0.255,
        aci: 3,
      ),
    ],
    hazirla: (tester, _) async {
      await _tayfaSec(tester, egeId);
      await _git(tester, Adresler.tayfa(egeId));
    },
  ),
];

/// Provider hatalarını toplar (yalnızca demo verisi; hata ayıklama için).
final class _HataGozlemcisi extends ProviderObserver {
  _HataGozlemcisi(this.hatalar);

  final List<String> hatalar;

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    hatalar.add('${context.provider.name ?? context.provider}: $error');
  }
}

Future<List<int>> _pngAl(
  WidgetTester tester,
  GlobalKey anahtar,
  double oran,
) async {
  final sinir =
      anahtar.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final png = await tester.runAsync(() async {
    final resim = await sinir.toImage(pixelRatio: oran);
    final genislik = resim.width;
    final yukseklik = resim.height;
    final veri = await resim.toByteData(format: ui.ImageByteFormat.rawRgba);
    resim.dispose();
    return rgbPngKodla(veri!.buffer.asUint8List(), genislik, yukseklik);
  });
  return png!;
}

void main() {
  final cikti = Platform.environment['MAGAZA_CIKTI'];

  setUpAll(uygulamaFontlariniYukle);

  test('sekiz kare, sırayla; etiketler büyük harf', () {
    expect(magazaEkranlari.map((e) => e.ad.substring(0, 2)), [
      '01',
      '02',
      '03',
      '04',
      '05',
      '06',
      '07',
      '08',
    ]);
    for (final ekran in magazaEkranlari) {
      // Türkçe büyük harf: küçük harf ve noktasız/noktalı karışıklığı yok.
      expect(ekran.etiket.tr, isNot(matches(RegExp('[a-zçğıöşü]'))));
      expect(ekran.etiket.en, isNot(matches(RegExp('[a-z]'))));
    }
  });

  test('gömülü font yüklendi', () {
    // Test fontunda (Ahem) her karakter puntosu kadar geniştir: "9:41"
    // 17 pt'de 68 px olurdu.
    final olcu = TextPainter(
      text: const TextSpan(
        text: '9:41',
        style: TextStyle(fontFamily: TayfamTypography.aile, fontSize: 17),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    expect(olcu.width, lessThan(17 * 3));
    olcu.dispose();
  });

  for (final dil in const ['tr', 'en']) {
    testWidgets('$dil: öne çıkan görsel (1024 × 500)', (tester) async {
      tester.view
        ..physicalSize = OneCikanGorsel.cikti
        ..devicePixelRatio = OneCikanGorsel.oran;
      addTearDown(tester.view.reset);
      final anahtar = GlobalKey();
      final en = dil == 'en';
      await tester.pumpWidget(
        RepaintBoundary(
          key: anahtar,
          child: OneCikanGorsel(
            slogan: en
                ? 'Plan meetups with your friends'
                : 'Arkadaş grubunla buluşma planla',
            haplar: [
              (Icons.event_outlined, en ? 'Events' : 'Etkinlik'),
              (Icons.how_to_vote_outlined, en ? 'Polls' : 'Anket'),
              (Icons.chat_bubble_outline, en ? 'Chat' : 'Sohbet'),
              (Icons.explore_outlined, en ? 'Discover' : 'Keşfet'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final png = await _pngAl(tester, anahtar, OneCikanGorsel.oran);
      final baslik = pngBasligi(png);
      expect(baslik.genislik, 1024);
      expect(baslik.yukseklik, 500);
      expect(baslik.renkTuru, 2, reason: 'RGB, saydamlık kanalı yok');
      if (cikti != null) {
        final dosya = File('$cikti/$dil/play/one-cikan-gorsel.png');
        await tester.runAsync(() async {
          await dosya.parent.create(recursive: true);
          await dosya.writeAsBytes(png);
        });
      }
    });

    for (final hedef in MagazaHedefi.values) {
      for (final ekran in magazaEkranlari) {
        testWidgets(
          '$dil/${hedef.klasor}: ${ekran.ad}',
          (tester) async {
            tester.view
              ..physicalSize = hedef.cikti
              ..devicePixelRatio = hedef.oran;
            addTearDown(tester.view.reset);
            WidgetsApp.debugAllowBannerOverride = false;
            addTearDown(() => WidgetsApp.debugAllowBannerOverride = true);

            final SahteTayfaTasima tasima = demoTasimasi();
            final hatalar = <String>[];
            final anahtar = GlobalKey();
            await uygulamayiAc(
              tester,
              locale: Locale(dil),
              tayfa: demoOverridelari(tasima),
              bildirim: demoBildirimOverridelari(tasima),
              birebir: demoBirebirOverridelari(tasima),
              kesfet: demoKesfetDeposu(tasima),
              gozlemciler: [_HataGozlemcisi(hatalar)],
              sarmala: (uygulama) => RepaintBoundary(
                key: anahtar,
                child: MagazaCercevesi(
                  hedef: hedef,
                  zemin: ekran.zemin,
                  etiket: ekran.etiket.dilde(dil),
                  baslik: ekran.baslik.dilde(dil),
                  altBaslik: ekran.altBaslik.dilde(dil),
                  kartlar: [for (final k in ekran.kartlar) k.dilde(dil)],
                  durumCubuguAcik: ekran.durumCubuguAcik,
                  durumCubuguZemini: ekran.durumCubuguZemini,
                  uygulama: uygulama,
                ),
              ),
            );
            await ekran.hazirla(tester, hedef);
            await tester.pumpAndSettle();

            // Telefon ekranının tuvalde görünen kısmı (telefon alttan taşar).
            final ekranAlani = tester
                .getRect(find.byKey(icerikAlaniAnahtari))
                .intersect(Offset.zero & hedef.tuval);
            final gorunmeyen = <String>[];
            for (final metin in ekran.gorunmeli) {
              final alanlar = [
                for (final e in find.textContaining(metin).evaluate())
                  tester.getRect(find.byElementPredicate((x) => x == e)),
              ];
              final icerde = alanlar.where(
                (a) => a.top >= ekranAlani.top && a.bottom <= ekranAlani.bottom,
              );
              if (icerde.isEmpty) gorunmeyen.add(metin);
            }

            // Ekrandaki bütün metinler yukarıdan aşağıya (yalnızca demo
            // verisi): görüntüyü açmadan düzeni okumak için.
            if (cikti != null) {
              final satirlar = <(double, String)>[];
              for (final e in find.byType(RichText).evaluate()) {
                final kutu = e.renderObject;
                if (kutu is! RenderBox || !kutu.hasSize) continue;
                final alan = kutu.localToGlobal(Offset.zero) & kutu.size;
                if (!alan.overlaps(ekranAlani)) continue;
                final metin = (e.widget as RichText).text.toPlainText();
                satirlar.add((
                  (alan.top - ekranAlani.top) / ekranAlani.height * 100,
                  metin.replaceAll('\n', ' '),
                ));
              }
              satirlar.sort((a, b) => a.$1.compareTo(b.$1));
              for (final (ust, metin) in satirlar) {
                debugPrint(
                  '[$dil/${hedef.klasor}/${ekran.ad}] '
                  '${ust.toStringAsFixed(0).padLeft(4)}% $metin',
                );
              }
            }

            final tanimsiz = tanimsizIstekler(tasima);
            for (final satir in [...tanimsiz, ...hatalar]) {
              debugPrint('[$dil/${hedef.klasor}/${ekran.ad}] $satir');
            }

            final png = await _pngAl(tester, anahtar, hedef.oran);
            final baslik = pngBasligi(png);
            expect(baslik.genislik, hedef.cikti.width.toInt());
            expect(baslik.yukseklik, hedef.cikti.height.toInt());
            expect(baslik.renkTuru, 2, reason: 'RGB, saydamlık kanalı yok');
            if (cikti != null) {
              final dosya = File('$cikti/$dil/${hedef.klasor}/${ekran.ad}.png');
              await tester.runAsync(() async {
                await dosya.parent.create(recursive: true);
                await dosya.writeAsBytes(png);
              });
              debugPrint('${dosya.path}: ${png.length} bayt');
            }

            expect(gorunmeyen, isEmpty, reason: 'görünmeyen içerik');
            expect(tanimsiz, isEmpty, reason: 'tanımsız istek');
            expect(hatalar, isEmpty, reason: 'provider hatası');
          },
          variant: TargetPlatformVariant.only(
            hedef == MagazaHedefi.ios
                ? TargetPlatform.iOS
                : TargetPlatform.android,
          ),
        );
      }
    }
  }
}
