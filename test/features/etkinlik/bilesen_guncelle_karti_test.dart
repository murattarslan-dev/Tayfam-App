import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/features/etkinlik/bilesenler/bilesen_bolumleri.dart';
import 'package:tayfam/features/etkinlik/data/dis_uygulamalar.dart';

import '../../yardimcilar.dart';
import 'sahteler.dart';

/// "Uygulamayı güncelle" kartı (ADR-0024 §3): mağaza bağlantısı Android'de
/// Google Play'i, iOS'ta App Store'u açar; diğer platformlarda yoktur
/// (T-54).
void main() {
  Future<SahteBaglantiAcici> ac(
    WidgetTester tester, {
    ThemeMode tema = ThemeMode.light,
    String dil = 'tr',
  }) async {
    ekranBoyutu(tester);
    final baglanti = SahteBaglantiAcici();
    await widgetAc(
      tester,
      const Scaffold(
        body: SingleChildScrollView(child: BilesenGuncelleKarti(sayi: 2)),
      ),
      themeMode: tema,
      locale: Locale(dil),
      overrides: [etkinlikBaglantiAciciProvider.overrideWithValue(baglanti)],
    );
    return baglanti;
  }

  const magazalar = {
    TargetPlatform.android: (
      anahtar: 'bilesen_guncelle_magaza',
      adres: 'https://play.google.com/store/apps/details?id=com.murattarslan.tayfam',
    ),
    TargetPlatform.iOS: (
      anahtar: 'bilesen_guncelle_app_store',
      adres: 'https://apps.apple.com/app/id6838638908',
    ),
  };

  for (final MapEntry(key: platform, value: beklenen) in magazalar.entries) {
    for (final dil in const ['tr', 'en']) {
      for (final tema in const [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          '${platform.name} $dil ${tema.name} 2×: bağlantı doğru mağazayı '
          'açar',
          (tester) async {
            ikiKatYazi(tester);
            final baglanti = await ac(tester, tema: tema, dil: dil);

            expect(
              find.text(arbMetni('bilesen_guncelle_aciklama', dil: dil)),
              findsOneWidget,
            );
            final bulucu = find.text(arbMetni(beklenen.anahtar, dil: dil));
            expect(bulucu, findsOneWidget);
            await tester.ensureVisible(bulucu);
            await tester.tap(bulucu);
            await tester.pumpAndSettle();

            expect(baglanti.adresler.map((a) => a.toString()), [
              beklenen.adres,
            ]);
            expect(tester.takeException(), isNull);
          },
          variant: TargetPlatformVariant.only(platform),
        );
      }
    }
  }

  testWidgets('masaüstü platformda mağaza bağlantısı yok', (tester) async {
    await ac(tester);

    expect(find.text(arbMetni('bilesen_guncelle_aciklama')), findsOneWidget);
    expect(find.text(arbMetni('bilesen_guncelle_magaza')), findsNothing);
    expect(find.text(arbMetni('bilesen_guncelle_app_store')), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
