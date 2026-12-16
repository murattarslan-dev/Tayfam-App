import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/surum/guncelleme.dart';
import 'package:tayfam/core/surum/surum.dart';
import 'package:tayfam/core/surum/yeni_surum_karti.dart';
import 'package:tayfam/features/hesap/hesap.dart';

import '../../yardimcilar.dart';
import 'sahteler.dart';

/// "Yeni sürüm" kartı (T-67): görünme, mağaza düğmesi, kapatma ve
/// kapatmanın sürüm başına saklanması.
final class _Kurulum {
  _Kurulum({String? yeniSurum = '0.9.0', String? kapatilan})
    : denetleyici = SahteSurumDenetleyici(yeniSurum: yeniSurum),
      depo = BellekYeniSurumKartiDeposu(kapatilan);

  final SahteSurumDenetleyici denetleyici;
  final BellekYeniSurumKartiDeposu depo;
  final SahteAcici acici = SahteAcici();

  List<Override> get overrides => [
    surumDenetleyiciProvider.overrideWithValue(denetleyici),
    yeniSurumKartiDeposuProvider.overrideWithValue(depo),
    disBaglantiAciciProvider.overrideWithValue(acici),
  ];
}

/// Okunamayan / yazılamayan güvenli depo.
final class _BozukDepo implements YeniSurumKartiDeposu {
  @override
  Future<String?> oku() async => throw PlatformException(code: 'bozuk');

  @override
  Future<void> yaz(String surum) async =>
      throw PlatformException(code: 'bozuk');
}

const Widget _ekran = Scaffold(
  body: SingleChildScrollView(child: YeniSurumKarti()),
);

const _temalar = [ThemeMode.light, ThemeMode.dark];

String _aciklama(String dil, String surum) => arbMetni(
  'hesap_yeni_surum_aciklama',
  dil: dil,
).replaceAll('{surum}', surum);

Future<void> _dokun(WidgetTester tester, Finder bul) async {
  await tester.ensureVisible(bul);
  await tester.pumpAndSettle();
  await tester.tap(bul);
  await tester.pumpAndSettle();
}

void main() {
  group('YeniSurumKarti', () {
    const magazalar = {
      TargetPlatform.android: (
        anahtar: 'hesap_yeni_surum_magaza',
        adres: 'https://play.google.com/store/apps/details?id=com.murattarslan.tayfam',
      ),
      TargetPlatform.iOS: (
        anahtar: 'hesap_yeni_surum_app_store',
        adres: 'https://apps.apple.com/app/id6838638908',
      ),
    };
    for (final MapEntry(key: platform, value: beklenen) in magazalar.entries) {
      for (final dil in const ['tr', 'en']) {
        for (final tema in _temalar) {
          testWidgets(
            '${platform.name} $dil ${tema.name} 2×: kart görünüyor, düğme '
            'mağazayı açıyor',
            (tester) async {
              ekranBoyutu(tester);
              ikiKatYazi(tester);
              final k = _Kurulum();
              await widgetAc(
                tester,
                _ekran,
                themeMode: tema,
                overrides: k.overrides,
                locale: Locale(dil),
              );

              expect(
                find.text(arbMetni('hesap_yeni_surum_baslik', dil: dil)),
                findsOneWidget,
              );
              expect(find.text(_aciklama(dil, '0.9.0')), findsOneWidget);
              expect(
                find.text(arbMetni('hesap_yeni_surum_simdi_degil', dil: dil)),
                findsOneWidget,
              );
              final dugme = find.text(arbMetni(beklenen.anahtar, dil: dil));
              expect(dugme, findsOneWidget);
              expect(tester.takeException(), isNull);

              await _dokun(tester, dugme);
              expect(k.acici.acilan.map((a) => a.toString()), [beklenen.adres]);
              // Mağazayı açmak kartı kapatmaz.
              expect(
                find.text(arbMetni('hesap_yeni_surum_baslik', dil: dil)),
                findsOneWidget,
              );
              expect(k.depo.kayit, isNull);
            },
            variant: TargetPlatformVariant.only(platform),
          );
        }
      }
    }

    testWidgets('"Şimdi değil" kartı kapatır ve sürümü saklar', (tester) async {
      final k = _Kurulum();
      await widgetAc(tester, _ekran, overrides: k.overrides);

      await _dokun(tester, find.text(arbMetni('hesap_yeni_surum_simdi_degil')));

      expect(find.text(arbMetni('hesap_yeni_surum_baslik')), findsNothing);
      expect(k.depo.kayit, '0.9.0');
      expect(k.acici.acilan, isEmpty);
    });

    testWidgets('mağazada yeni sürüm yoksa kart yok', (tester) async {
      final k = _Kurulum(yeniSurum: null);
      await widgetAc(tester, _ekran, overrides: k.overrides);

      expect(find.text(arbMetni('hesap_yeni_surum_baslik')), findsNothing);
      expect(k.denetleyici.cagri, 1);
    });

    testWidgets('mağaza sayfası olmayan platformda kart yok', (tester) async {
      final k = _Kurulum();
      await widgetAc(tester, _ekran, overrides: k.overrides);

      expect(find.text(arbMetni('hesap_yeni_surum_baslik')), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  });

  group('yeniSurumKartiProvider', () {
    Future<Surum?> oku(ProviderContainer kap) =>
        kap.read(yeniSurumKartiProvider.future);

    ProviderContainer kap({
      String? yeniSurum = '0.9.0',
      YeniSurumKartiDeposu? depo,
    }) => ProviderContainer.test(
      overrides: [
        surumDenetleyiciProvider.overrideWithValue(
          SahteSurumDenetleyici(yeniSurum: yeniSurum),
        ),
        yeniSurumKartiDeposuProvider.overrideWithValue(
          depo ?? BellekYeniSurumKartiDeposu(),
        ),
      ],
    );

    test('kapatılmamışsa yeni sürüm', () async {
      expect(await oku(kap()), Surum.coz('0.9.0'));
    });

    test('aynı sürüm için kapatılmışsa kart yok', () async {
      final depo = BellekYeniSurumKartiDeposu('0.9.0');
      expect(await oku(kap(depo: depo)), isNull);
    });

    test(
      'daha eski bir sürüm için kapatılmışsa kart yeniden görünür',
      () async {
        final depo = BellekYeniSurumKartiDeposu('0.8.5');
        expect(await oku(kap(depo: depo)), Surum.coz('0.9.0'));
      },
    );

    test('bozuk kayıt yok sayılır', () async {
      final depo = BellekYeniSurumKartiDeposu('bozuk');
      expect(await oku(kap(depo: depo)), Surum.coz('0.9.0'));
    });

    test('kapat: durum hemen null, sürüm depoya yazılır; yeniden açılışta '
        'kart yok', () async {
      final depo = BellekYeniSurumKartiDeposu();
      final ilk = kap(depo: depo);
      expect(await oku(ilk), Surum.coz('0.9.0'));
      await ilk.read(yeniSurumKartiProvider.notifier).kapat();
      expect(ilk.read(yeniSurumKartiProvider).value, isNull);
      expect(depo.kayit, '0.9.0');

      // Uygulamanın yeniden açılması: yeni kap, aynı depo.
      expect(await oku(kap(depo: depo)), isNull);
      // Mağazaya daha yeni sürüm gelince kart döner.
      expect(await oku(kap(yeniSurum: '0.10.0', depo: depo)), isNotNull);
    });

    test('depo okunamazsa kart görünür, yazılamazsa bu süreçte kapalı '
        'kalır', () async {
      final k = kap(depo: _BozukDepo());
      expect(await oku(k), Surum.coz('0.9.0'));
      await k.read(yeniSurumKartiProvider.notifier).kapat();
      expect(k.read(yeniSurumKartiProvider).value, isNull);
    });
  });
}
