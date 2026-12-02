import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/ceviri/dil_tercihi.dart';
import 'package:tayfam/features/tayfa/tayfa.dart';

import 'yardimcilar.dart';

void main() {
  testWidgets('uygulama Türkçe açılıyor; tayfası yokken karşılama', (
    tester,
  ) async {
    ekranBoyutu(tester);
    await uygulamayiAc(tester);

    expect(find.byType(KarsilamaEkrani), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    final context = tester.element(find.byType(KarsilamaEkrani));
    expect(Localizations.localeOf(context).languageCode, 'tr');
  });

  for (final mod in [ThemeMode.light, ThemeMode.dark]) {
    final beklenen = mod == ThemeMode.dark ? Brightness.dark : Brightness.light;

    testWidgets('${mod.name} temada 2× yazı ölçeğinde taşma yok', (
      tester,
    ) async {
      ekranBoyutu(tester);
      ikiKatYazi(tester);

      await uygulamayiAc(tester, themeMode: mod);

      final context = tester.element(find.byType(KarsilamaEkrani));
      expect(Theme.of(context).brightness, beklenen);
      expect(MediaQuery.textScalerOf(context).scale(10), 20);
      // Taşma (RenderFlex overflow vb.) bir hata olarak raporlanır.
      expect(tester.takeException(), isNull);
    });
  }

  group('dil çözümleme (ADR-0035)', () {
    Future<String> acilanDil(
      WidgetTester tester,
      List<Locale> cihaz, {
      DilTercihiDeposu? dil,
    }) async {
      ekranBoyutu(tester);
      tester.platformDispatcher.localesTestValue = cihaz;
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await uygulamayiAc(tester, locale: null, dil: dil);
      final context = tester.element(find.byType(KarsilamaEkrani));
      return Localizations.localeOf(context).languageCode;
    }

    testWidgets('cihaz Türkçeyse Türkçe', (tester) async {
      expect(await acilanDil(tester, const [Locale('tr', 'TR')]), 'tr');
      expect(find.text(arbMetni('gezinme_sekme_kesfet')), findsOneWidget);
    });

    testWidgets('cihaz İngilizceyse İngilizce', (tester) async {
      expect(await acilanDil(tester, const [Locale('en', 'GB')]), 'en');
      expect(
        find.text(arbMetni('gezinme_sekme_kesfet', dil: 'en')),
        findsOneWidget,
      );
    });

    testWidgets('desteklenmeyen dilde İngilizce', (tester) async {
      expect(await acilanDil(tester, const [Locale('de', 'DE')]), 'en');
    });

    testWidgets('kayıtlı "Türkçe" seçimi cihaz dilinin önüne geçer', (
      tester,
    ) async {
      final dil = BellekDilTercihiDeposu('tr');
      expect(await acilanDil(tester, const [Locale('fr')], dil: dil), 'tr');
    });

    for (final mod in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('İngilizce, ${mod.name} tema, 2× yazı: taşma yok', (
        tester,
      ) async {
        ekranBoyutu(tester, genislik: 320);
        ikiKatYazi(tester);
        await uygulamayiAc(tester, themeMode: mod, locale: const Locale('en'));
        expect(
          find.text(arbMetni('karsilama_baslik', dil: 'en')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        // Sekmeler İngilizce ve her sekme taşmadan açılıyor.
        for (final sekme in [
          'gezinme_sekme_sohbet',
          'gezinme_sekme_kesfet',
          'gezinme_sekme_profil',
          'gezinme_sekme_tayfa',
        ]) {
          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(arbMetni(sekme, dil: 'en')),
            ),
          );
          // Sekmelerde dönen yükleme göstergesi olabilir; yerleşimin
          // oturması için birkaç kare yeterli.
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull, reason: sekme);
        }
      });
    }
  });
}
