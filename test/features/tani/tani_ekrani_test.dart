import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/tani/logcat_kanali.dart';
import 'package:tayfam/core/tani/tani_kaydi.dart';
import 'package:tayfam/core/zaman/zamanlayici.dart';
import 'package:tayfam/features/tani/application/tani_kayitlari.dart';
import 'package:tayfam/features/tani/application/tani_kilidi.dart';
import 'package:tayfam/features/tani/tani.dart';

import '../../yardimcilar.dart';

class _SabitDurum extends TaniDurumuNotifier {
  @override
  Future<Map<String, String>> build() async => {
    'api': 'https://api.ornek.test',
    'e2e.durum': 'hazir',
  };
}

/// Kanalı olmayan (iOS gibi) logcat.
class _KanalsizLogcat extends LogcatKanali {
  @override
  Future<List<String>?> dokum({int adet = 2000}) async => null;
}

/// Döküm veren logcat.
class _SahteLogcat extends LogcatKanali {
  @override
  Future<List<String>?> dokum({int adet = 2000}) async => [
    '12-10 12:00:00.000  100  101 E DartMessenger: Uncaught exception',
    '12-10 12:00:00.001  100  101 I flutter: tamam',
  ];
}

List<Override> _overrides({
  LogcatKanali? logcat,
  bool dogru = true,
  DateTime Function()? saat,
}) => [
  taniDurumuProvider.overrideWith(_SabitDurum.new),
  logcatKanaliProvider.overrideWithValue(logcat ?? _SahteLogcat()),
  taniParolaDogrulayiciProvider.overrideWithValue((p) async => dogru),
  if (saat != null) simdiProvider.overrideWithValue(saat),
];

/// Seçilebilir tanı satırı ([SelectableText.rich]) metninde [parca] geçen.
Future<void> _gor(WidgetTester tester, Finder f) async {
  await tester.dragUntilVisible(
    f,
    find.byType(ListView).first,
    const Offset(0, -200),
  );
  await tester.pumpAndSettle();
}

Future<void> _sekme(WidgetTester tester, String anahtar) async {
  final f = find.text(arbMetni(anahtar));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Finder _satir(String parca) => find.byWidgetPredicate(
  (w) =>
      w is SelectableText &&
      (w.textSpan?.toPlainText().contains(parca) ?? false),
);

void _ornekKayitlar() {
  TaniKaydi.testteEtkin = true;
  TaniKaydi.ekle(
    TaniTuru.rest,
    'POST',
    '/v1/direct-messages → 409 type=e2e-devices-changed',
    seviye: TaniSeviyesi.uyari,
    ayrinti: '→ {"envelopes":"[gizli]"}',
  );
  TaniKaydi.adimHatasi('e2e.paketIsle.motor', StateError('bozuk'));
  TaniKaydi.adim('dm.gonder', 'başladı');
}

void main() {
  tearDown(() {
    TaniKaydi.testteEtkin = false;
    TaniKaydi.temizle();
  });

  for (final tema in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('tanı ekranı sekmeleri ve satırları (${tema.name}, 2×)', (
      tester,
    ) async {
      ekranBoyutu(tester);
      ikiKatYazi(tester);
      _ornekKayitlar();
      await widgetAc(
        tester,
        const TaniEkrani(),
        themeMode: tema,
        overrides: _overrides(),
      );
      expect(find.text(arbMetni('tani_baslik')), findsOneWidget);
      expect(find.text(arbMetni('tani_sekme_logcat')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Logcat: döküm al → satırlar seviyesiyle.
      await tester.tap(find.text(arbMetni('tani_logcat_dokum')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await _gor(tester, _satir('DartMessenger'));
      expect(_satir('DartMessenger'), findsOneWidget);

      // REST sekmesi.
      await _sekme(tester, 'tani_sekme_rest');
      await tester.pumpAndSettle();
      await _gor(tester, _satir('/v1/direct-messages'));
      expect(_satir('/v1/direct-messages'), findsOneWidget);

      // Adımlar: yalnızca hatalar süzgeci.
      await _sekme(tester, 'tani_sekme_adimlar');
      await tester.pumpAndSettle();
      await _gor(tester, _satir('dm.gonder'));
      expect(_satir('dm.gonder'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
      await tester.pumpAndSettle();
      await tester.tap(find.text(arbMetni('tani_seviye_hata')).last);
      await tester.pumpAndSettle();
      expect(_satir('dm.gonder'), findsNothing);
      await _gor(tester, _satir('e2e.paketIsle.motor'));
      expect(_satir('e2e.paketIsle.motor'), findsOneWidget);

      // Durum.
      await _sekme(tester, 'tani_sekme_durum');
      await tester.pumpAndSettle();
      await _gor(tester, _satir('e2e.durum'));
      expect(_satir('e2e.durum'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('İngilizce ve logcat olmayan platform notu', (tester) async {
    await widgetAc(
      tester,
      const TaniEkrani(),
      locale: const Locale('en'),
      overrides: _overrides(logcat: _KanalsizLogcat()),
    );
    expect(find.text(arbMetni('tani_baslik', dil: 'en')), findsOneWidget);
    await tester.tap(find.text(arbMetni('tani_logcat_dokum', dil: 'en')));
    await tester.pumpAndSettle();
    expect(
      find.text(arbMetni('tani_logcat_desteklenmiyor', dil: 'en')),
      findsOneWidget,
    );
  });

  testWidgets('kopyala redakte metni panoya verir', (tester) async {
    _ornekKayitlar();
    String? pano;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          pano = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await widgetAc(tester, const TaniEkrani(), overrides: _overrides());
    await tester.tap(find.byTooltip(arbMetni('tani_kopyala')));
    await tester.pumpAndSettle();
    expect(pano, contains('tayfam-tani-izi'));
    expect(pano, contains('e2e.durum: hazir'));
    expect(pano, contains('/v1/direct-messages'));
    expect(find.text(arbMetni('tani_kopyalandi')), findsOneWidget);
  });

  group('tetikleyici ve parola', () {
    Widget sarilmis() => Scaffold(
      body: TaniTetikleyici(child: Text(arbMetni('gezinme_sekme_profil'))),
    );

    Future<void> dokun(WidgetTester tester, int kez) async {
      for (var i = 0; i < kez; i++) {
        await tester.tap(find.text(arbMetni('gezinme_sekme_profil')));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    for (final tema in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('7 dokunuş parola penceresini açar (${tema.name}, 2×)', (
        tester,
      ) async {
        ekranBoyutu(tester);
        ikiKatYazi(tester);
        var simdi = DateTime.utc(2026, 12, 10);
        await widgetAc(
          tester,
          sarilmis(),
          themeMode: tema,
          overrides: _overrides(
            saat: () => simdi = simdi.add(const Duration(milliseconds: 200)),
          ),
        );
        await dokun(tester, 6);
        expect(find.text(arbMetni('tani_parola_baslik')), findsNothing);
        await dokun(tester, 1);
        await tester.pumpAndSettle();
        expect(find.text(arbMetni('tani_parola_baslik')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('parola penceresi dışarı dokununca kapanmaz', (tester) async {
      var simdi = DateTime.utc(2026, 12, 10);
      await widgetAc(
        tester,
        sarilmis(),
        overrides: _overrides(
          saat: () => simdi = simdi.add(const Duration(milliseconds: 200)),
        ),
      );
      await dokun(tester, 7);
      await tester.pumpAndSettle();
      expect(find.text(arbMetni('tani_parola_baslik')), findsOneWidget);
      // Pencerenin dışına (sol üst köşe, perde) dokun.
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.text(arbMetni('tani_parola_baslik')), findsOneWidget);
      // "Vazgeç" kapatır.
      await tester.tap(find.text(arbMetni('tani_vazgec')));
      await tester.pumpAndSettle();
      expect(find.text(arbMetni('tani_parola_baslik')), findsNothing);
    });

    testWidgets('dokunuşlar 2 sn\'ye yayılırsa açılmaz', (tester) async {
      var simdi = DateTime.utc(2026, 12, 10);
      await widgetAc(
        tester,
        sarilmis(),
        overrides: _overrides(
          saat: () => simdi = simdi.add(const Duration(milliseconds: 400)),
        ),
      );
      await dokun(tester, 10);
      await tester.pumpAndSettle();
      expect(find.text(arbMetni('tani_parola_baslik')), findsNothing);
    });

    testWidgets('doğru parola tanı ekranını açar', (tester) async {
      var simdi = DateTime.utc(2026, 12, 10);
      await widgetAc(
        tester,
        sarilmis(),
        overrides: _overrides(
          saat: () => simdi = simdi.add(const Duration(milliseconds: 100)),
        ),
      );
      await dokun(tester, 7);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('tani-parola')), 'x');
      await tester.tap(find.byKey(const ValueKey('tani-parola-ac')));
      await tester.pumpAndSettle();
      expect(find.byType(TaniEkrani), findsOneWidget);
    });

    testWidgets('yanlış parola hata ve kalan deneme gösterir', (tester) async {
      var simdi = DateTime.utc(2026, 12, 10);
      await widgetAc(
        tester,
        sarilmis(),
        overrides: _overrides(
          dogru: false,
          saat: () => simdi = simdi.add(const Duration(milliseconds: 100)),
        ),
      );
      await dokun(tester, 7);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('tani-parola')), 'x');
      await tester.tap(find.byKey(const ValueKey('tani-parola-ac')));
      await tester.pumpAndSettle();
      expect(find.byType(TaniEkrani), findsNothing);
      expect(
        find.text(arbMetni('tani_parola_yanlis').replaceAll('{kalan}', '4')),
        findsOneWidget,
      );
    });
  });
}
