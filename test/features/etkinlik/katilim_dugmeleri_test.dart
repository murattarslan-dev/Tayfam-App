import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/api/gen/models.dart';
import 'package:tayfam/core/tema/tayfam_colors.dart';
import 'package:tayfam/core/tema/tayfam_theme.dart';
import 'package:tayfam/core/tema/tayfam_typography.dart';
import 'package:tayfam/features/etkinlik/presentation/katilim_dugmeleri.dart';
import 'package:tayfam/l10n/app_localizations.dart';

import '../../core/bilesenler/bilesen_test_yardimcisi.dart'
    show erisilebilirlikDenetle, temalar;
import '../../yardimcilar.dart' show arbMetni;

/// 412 dp genişlikteki ekranda (ör. Pixel 7) katılım düğmelerinin satırına
/// kalan genişlik: tayfa ana sayfasının "Sıradaki" kartında 340 dp, etkinlik
/// detayının özet kartında 348 dp (sayfa ve kart iç boşlukları düşülünce).
const Map<String, double> _satirGenislikleri = {
  'Sıradaki kartı': 340,
  'etkinlik detayı': 348,
};

/// Uygulamanın gömülü fontu (ADR-0004). Test fontu (FlutterTest) her harfi
/// 1 em genişlikte çizdiği için satır sonu ancak gerçek fontla yeniden
/// üretilir.
Future<void> _fontuYukle() async {
  final yukleyici = FontLoader(TayfamTypography.aile);
  for (final dosya in ['Regular', 'SemiBold', 'Bold', 'Baslik750']) {
    final bayt = File('assets/fonts/BricolageGrotesque-$dosya.ttf')
        .readAsBytesSync();
    yukleyici.addFont(Future.value(ByteData.sublistView(bayt)));
  }
  await yukleyici.load();
}

/// Düğmeleri [genislik] dp genişliğinde bir satırda açar (412 dp ekran).
Future<void> _ac(
  WidgetTester tester, {
  RsvpStatus? cevap = RsvpStatus.going,
  double genislik = 340,
  ThemeMode mod = ThemeMode.light,
  double yaziOlcegi = 1,
  Locale locale = const Locale('tr'),
}) async {
  tester.view
    ..physicalSize = const Size(412 * 3, 915 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = yaziOlcegi;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: TayfamTheme.acik(),
      darkTheme: TayfamTheme.koyu(),
      themeMode: mod,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: genislik,
            child: KatilimDugmeleri(cevap: cevap, onSecildi: (_) {}),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Metnin çizildiği satır sayısı.
int _satirSayisi(WidgetTester tester, String metin) {
  final paragraf = tester.renderObject<RenderParagraph>(find.text(metin));
  final kutular = paragraf.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: metin.length),
  );
  return {for (final k in kutular) k.top.round()}.length;
}

String _geliyorum(Locale locale) =>
    arbMetni('etkinlik_cevap_going', dil: locale.languageCode);

void main() {
  setUpAll(_fontuYukle);

  const diller = [Locale('tr'), Locale('en')];

  // Hata (T-79): seçili "Geliyorum" düğmesi 412 dp'de normal yazı ölçeğinde
  // "Geliyoru / m" diye ikiye bölünüyordu (onay ikonu metne yer bırakmıyor).
  for (final MapEntry(key: yer, value: genislik)
      in _satirGenislikleri.entries) {
    for (final mod in temalar) {
      for (final locale in diller) {
        testWidgets(
          '$yer, ${mod.name}, ${locale.languageCode}, 1×: seçili düğmenin '
          'etiketi tek satır',
          (tester) async {
            await _ac(tester, genislik: genislik, mod: mod, locale: locale);

            expect(tester.takeException(), isNull);
            expect(_satirSayisi(tester, _geliyorum(locale)), 1);
            // Diğer etiketler de bölünmez.
            for (final anahtar in [
              'etkinlik_cevap_maybe',
              'etkinlik_cevap_not_going',
            ]) {
              final metin = arbMetni(anahtar, dil: locale.languageCode);
              expect(_satirSayisi(tester, metin), 1, reason: metin);
            }
          },
        );
      }
    }
  }

  testWidgets('tr, 1×, 412 dp: sığmayan onay ikonu gizlenir', (tester) async {
    await _ac(tester);
    expect(find.byIcon(Icons.check), findsNothing);
  });

  testWidgets('tr, 1×, 412 dp: seçili "Gelmiyorum" da bölünmez', (
    tester,
  ) async {
    await _ac(tester, cevap: RsvpStatus.notGoing);
    expect(tester.takeException(), isNull);
    expect(_satirSayisi(tester, arbMetni('etkinlik_cevap_not_going')), 1);
    expect(find.byIcon(Icons.check), findsNothing);
  });

  testWidgets('en, 1×, 412 dp: sığan onay ikonu görünür', (tester) async {
    await _ac(tester, locale: const Locale('en'));
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(_satirSayisi(tester, _geliyorum(const Locale('en'))), 1);
  });

  testWidgets('geniş satırda onay ikonu ve etiket yan yana', (tester) async {
    await _ac(tester, genislik: 400);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(_satirSayisi(tester, _geliyorum(const Locale('tr'))), 1);
  });

  for (final mod in temalar) {
    final r = mod == ThemeMode.dark ? TayfamColors.koyu : TayfamColors.acik;

    for (final locale in diller) {
      testWidgets(
        '${mod.name}, ${locale.languageCode}, 2×: taşma yok, düğmeler aynı '
        'yükseklikte, erişilebilirlik kuralları',
        (tester) async {
          await _ac(tester, mod: mod, locale: locale, yaziOlcegi: 2);

          expect(tester.takeException(), isNull);
          final yukseklikler = {
            for (final e in tester.elementList(
              find.byWidgetPredicate((w) => w is ButtonStyleButton),
            ))
              e.size!.height,
          };
          expect(yukseklikler, hasLength(1));
          await erisilebilirlikDenetle(tester);
        },
      );
    }

    testWidgets('${mod.name}, tr, 2×: etiket iki satıra iner (korunur)', (
      tester,
    ) async {
      await _ac(tester, mod: mod, yaziOlcegi: 2);
      // Büyük yazıda tek satıra sığmayan etiket iki satıra sarılır; ikon
      // metne yer bırakmak için gizlenir (yoksa üç satır olurdu).
      expect(_satirSayisi(tester, _geliyorum(const Locale('tr'))), 2);
      expect(find.byIcon(Icons.check), findsNothing);
    });

    testWidgets('${mod.name}: seçili düğme dolu marka, ekran okuyucuya '
        'seçili', (tester) async {
      await _ac(tester, mod: mod);
      final dugme = find.ancestor(
        of: find.text(_geliyorum(const Locale('tr'))),
        matching: find.byType(FilledButton),
      );
      expect(dugme, findsOneWidget);
      final stil = tester.widget<FilledButton>(dugme).style!;
      expect(stil.backgroundColor!.resolve(const {}), r.marka);
      expect(stil.foregroundColor!.resolve(const {}), r.markaUstu);

      // Seçili durumu ekran okuyucuya düğmeyi saran Semantics bildirir.
      final secim = tester.widget<Semantics>(
        find
            .ancestor(
              of: dugme,
              matching: find.byWidgetPredicate(
                (w) => w is Semantics && w.properties.selected != null,
              ),
            )
            .first,
      );
      expect(secim.properties.selected, isTrue);
    });
  }
}
