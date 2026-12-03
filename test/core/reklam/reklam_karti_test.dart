import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/bilesenler/tayfam_kart.dart';
import 'package:tayfam/core/oturum/oturum_durumu.dart';
import 'package:tayfam/core/reklam/reklam_ayarlari.dart';
import 'package:tayfam/core/reklam/reklam_karti.dart';
import 'package:tayfam/core/reklam/reklam_platformu.dart';
import 'package:tayfam/core/tema/tayfam_colors.dart';

import '../../yardimcilar.dart';
import 'sahte_reklam.dart';

Future<void> _ac(
  WidgetTester tester,
  SahteReklamPlatformu platform, {
  ThemeMode themeMode = ThemeMode.light,
  Locale locale = const Locale('tr'),
  OturumDurumu oturum = OturumDurumu.acik,
  Widget? kart,
}) => widgetAc(
  tester,
  Scaffold(
    body: ListView(
      children: [
        const Text('ust'),
        kart ??
            const ReklamKarti(
              yer: ReklamYeri.etkinlikDetayi,
              turAnahtari: 'camp',
              ilgiAlanlari: ['nature', 'Gizli tayfa notu'],
              ustBosluk: 24,
            ),
        const Text('alt'),
      ],
    ),
  ),
  themeMode: themeMode,
  locale: locale,
  overrides: [
    reklamPlatformuProvider.overrideWithValue(platform),
    oturumDurumuProvider.overrideWith(() => SabitOturumDurumu(oturum)),
  ],
);

void main() {
  testWidgets('reklam yüklenirse kart çerçevesinde, etiketiyle görünür', (
    tester,
  ) async {
    ekranBoyutu(tester);
    final platform = SahteReklamPlatformu();
    await _ac(tester, platform);
    await tester.pump();

    expect(find.byType(TayfamKart), findsOneWidget);
    expect(find.byType(SahteReklamGorunumu), findsOneWidget);
    expect(find.text(arbMetni('reklam_etiketi')), findsOneWidget);
    expect(platform.istekler, hasLength(1));
    // Bağlam yalnızca katalog anahtarları: kullanıcı metni gitmez.
    expect(platform.istekler.single.anahtarKelimeler, ['camp', 'nature']);
    expect(platform.istekler.single.yer, ReklamYeri.etkinlikDetayi);
  });

  testWidgets('yüklenemezse kart hiç yer kaplamaz (boşluk, iskelet yok)', (
    tester,
  ) async {
    ekranBoyutu(tester);
    final platform = SahteReklamPlatformu(dolu: false);
    await _ac(tester, platform);
    await tester.pump();

    expect(platform.istekler, hasLength(1));
    expect(find.byType(TayfamKart), findsNothing);
    expect(tester.getSize(find.byType(ReklamKarti)).height, 0);
    // Üst ve alt öğe arasında boşluk kalmaz.
    expect(
      tester.getTopLeft(find.text('alt')).dy,
      tester.getBottomLeft(find.text('ust')).dy,
    );
  });

  testWidgets('reklam kapalı derlemede (web, test) istek yapılmaz', (
    tester,
  ) async {
    ekranBoyutu(tester);
    final platform = SahteReklamPlatformu(etkin: false);
    await _ac(tester, platform);
    await tester.pump();

    expect(platform.istekler, isEmpty);
    expect(tester.getSize(find.byType(ReklamKarti)).height, 0);
  });

  testWidgets('oturum kapalıyken istek yapılmaz', (tester) async {
    ekranBoyutu(tester);
    final platform = SahteReklamPlatformu();
    await _ac(tester, platform, oturum: OturumDurumu.girisYok);
    await tester.pump();

    expect(platform.istekler, isEmpty);
    expect(find.byType(TayfamKart), findsNothing);
  });

  testWidgets('kart ağaçtan çıkınca reklam bırakılır', (tester) async {
    ekranBoyutu(tester);
    final platform = SahteReklamPlatformu();
    await _ac(tester, platform);
    await tester.pump();
    expect(platform.reklamlar.single.birakma, 0);

    await _ac(tester, platform, kart: const SizedBox.shrink());
    await tester.pump();
    expect(platform.reklamlar.single.birakma, 1);
  });

  group('tema, dil ve 2× yazı', () {
    for (final mod in [ThemeMode.light, ThemeMode.dark]) {
      for (final dil in ['tr', 'en']) {
        testWidgets('${mod.name}, $dil, 2× yazı, 320 dp', (tester) async {
          ekranBoyutu(tester, genislik: 320);
          ikiKatYazi(tester);
          final platform = SahteReklamPlatformu();
          await _ac(tester, platform, themeMode: mod, locale: Locale(dil));
          await tester.pump();
          expect(tester.takeException(), isNull);

          final etiket = arbMetni('reklam_etiketi', dil: dil);
          expect(find.text(etiket), findsOneWidget);
          final gorunum = platform.istekler.single.gorunum;
          expect(gorunum.etiket, etiket);
          expect(gorunum.platformVerisi['etiket'], etiket);

          final renkler = mod == ThemeMode.dark
              ? TayfamColors.koyu
              : TayfamColors.acik;
          expect(gorunum.metinRengi, renkler.metin);
          expect(gorunum.govdeRengi, renkler.metinGovde);
          expect(gorunum.eylemZemini, renkler.birincilEylem);
          expect(
            gorunum.platformVerisi['eylemMetni'],
            renkler.birincilEylemUstu.toARGB32(),
          );
          // Yazı ölçeği yerel görünüme punto olarak gider (17 → 34).
          expect(gorunum.baslikPuntosu, 34);
          expect(gorunum.govdePuntosu, 30);

          // Yükseklik yazı ölçeğiyle büyür; kart taşmaz.
          final kart = tester.getSize(find.byType(TayfamKart));
          expect(kart.height, greaterThan(gorunum.icerikYuksekligi(0)));
        });
      }
    }

    testWidgets('2× yazıda içerik yüksekliği 1× yazıdakinden büyük', (
      tester,
    ) async {
      ekranBoyutu(tester);
      final platform = SahteReklamPlatformu();
      await _ac(tester, platform);
      await tester.pump();
      final tekKat = platform.istekler.single.gorunum.icerikYuksekligi(300);

      ikiKatYazi(tester);
      await tester.pump();
      await tester.pump();
      final ikiKat = platform.istekler.last.gorunum.icerikYuksekligi(300);
      expect(platform.istekler, hasLength(2));
      expect(ikiKat, greaterThan(tekKat));
      // Eski ayarla yüklenen reklam bırakıldı.
      expect(platform.reklamlar.first.birakma, 1);
    });
  });
}
