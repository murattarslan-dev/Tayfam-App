import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/gezinme/adresler.dart';
import 'package:tayfam/core/oturum/oturum_durumu.dart';
import 'package:tayfam/core/zaman/zamanlayici.dart';
import 'package:tayfam/features/bildirim/presentation/bildirim_satiri.dart';
import 'package:tayfam/features/bildirim/presentation/bildirimler_ekrani.dart';
import 'package:tayfam/features/bildirim/presentation/rozet_bildirim_karti.dart';

import '../../yardimcilar.dart';
import '../tayfa/sahteler.dart';
import 'sahteler.dart';

/// `badge_earned` rozet kartı (ADR-0033 §3; PS kararı 2026-12-07).

TayfaYaniti _yanit(Object? deger) =>
    (_) => deger;

final DateTime _simdi = DateTime(2026, 12, 7, 15);

/// Sunucu sözleşmesinde olmayan, rozeti adlandırabilecek alanlar: kart
/// bunları hiçbir durumda göstermemeli.
const String _rozetAdi = 'İlk kamp';
const String _rozetAnahtari = 'ilk_kamp';

Map<String, Object?> _rozet({
  required bool tayfa,
  bool okundu = false,
  String? tayfaId = bildirimTayfaId,
  String? hedef,
}) => {
  ...bildirimJson(
    tayfa ? bildirimId1 : bildirimId2,
    tur: 'badge_earned',
    tayfaId: tayfaId,
    hedefTuru: tayfa ? 'tayfa' : 'user',
    hedef: hedef ?? (tayfa ? bildirimTayfaId : kisiId),
    okundu: okundu,
    zaman: DateTime(2026, 12, 7, 13).toUtc().toIso8601String(),
  ),
  // Beklenmedik alanlar (sözleşmede yok).
  'badge_key': _rozetAnahtari,
  'badge_name': _rozetAdi,
  'labels': {'tr': _rozetAdi, 'en': 'First camp'},
  'title': _rozetAdi,
};

SahteTayfaTasima _liste(List<Map<String, Object?>> bildirimler) =>
    SahteTayfaTasima({
      'GET $bildirimlerYolu': _yanit(bildirimListesiJson(bildirimler)),
      'GET $okunmamisYolu': _yanit(okunmamisJson(1)),
    });

List<Override> _tayfa() => tayfaOverridelari(
  tasima: SahteTayfaTasima({
    'GET /v1/tayfas': _yanit(listeJson([etkinJson(bildirimTayfaId)])),
  }),
);

Future<void> _ekraniAc(
  WidgetTester tester,
  SahteTayfaTasima tasima, {
  ThemeMode themeMode = ThemeMode.light,
  Locale locale = testDili,
  bool yonlendirici = false,
}) => widgetAc(
  tester,
  const BildirimlerEkrani(),
  themeMode: themeMode,
  locale: locale,
  yonlendirici: yonlendirici,
  tayfa: _tayfa(),
  overrides: [
    ...bildirimOverridelari(tasima: tasima),
    simdiProvider.overrideWithValue(() => _simdi),
    oturumDurumuProvider.overrideWith(
      () => SabitOturumDurumu(OturumDurumu.acik),
    ),
    profilSahtesi({kisiId: 'Ayşe'}),
  ],
);

Finder _okunmadi() => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.label == arbMetni('bildirim_okunmadi'),
);

void _rozetAdiYok() {
  expect(find.textContaining(_rozetAdi), findsNothing);
  expect(find.textContaining('First camp'), findsNothing);
  expect(find.textContaining(_rozetAnahtari), findsNothing);
  expect(find.textContaining('Ayşe'), findsNothing);
}

void main() {
  group('rozet kartı', () {
    testWidgets('kişisel rozet: başlık, açıklama, eylem; ad yok', (
      tester,
    ) async {
      await _ekraniAc(tester, _liste([_rozet(tayfa: false)]));
      expect(find.byType(RozetBildirimKarti), findsOneWidget);
      expect(find.text(arbMetni('rozet_kart_baslik')), findsOneWidget);
      expect(find.text(arbMetni('rozet_bildirim')), findsOneWidget);
      expect(find.text(arbMetni('rozet_kart_profilde_gor')), findsOneWidget);
      expect(find.text(arbMetni('rozet_kart_tayfada_gor')), findsNothing);
      expect(find.byIcon(Icons.military_tech_outlined), findsOneWidget);
      _rozetAdiYok();
    });

    testWidgets('tayfa rozeti: tayfa açıklaması, tayfa adı ve eylem', (
      tester,
    ) async {
      await _ekraniAc(tester, _liste([_rozet(tayfa: true)]));
      expect(find.text(arbMetni('rozet_bildirim_tayfa')), findsOneWidget);
      expect(find.text(arbMetni('rozet_kart_tayfada_gor')), findsOneWidget);
      expect(find.text('Klasikçiler'), findsOneWidget);
      _rozetAdiYok();
    });

    testWidgets('biçimsiz hedefte eylem yazılmıyor', (tester) async {
      await _ekraniAc(
        tester,
        _liste([_rozet(tayfa: false, tayfaId: null, hedef: 'gecersiz')]),
      );
      expect(find.text(arbMetni('rozet_bildirim')), findsOneWidget);
      expect(find.text(arbMetni('rozet_kart_profilde_gor')), findsNothing);
      _rozetAdiYok();
    });

    testWidgets('okunmamışta "Okunmadı" ve tek dokunma alanı; okunmuşta yok', (
      tester,
    ) async {
      final semantik = tester.ensureSemantics();
      await _ekraniAc(
        tester,
        _liste([
          _rozet(tayfa: false),
          {..._rozet(tayfa: true, okundu: true), 'id': bildirimId3},
        ]),
      );
      final kartlar = find.byType(RozetBildirimKarti);
      expect(kartlar, findsNWidgets(2));
      expect(
        find.descendant(of: kartlar.first, matching: _okunmadi()),
        findsOneWidget,
      );
      expect(
        find.descendant(of: kartlar.last, matching: _okunmadi()),
        findsNothing,
      );
      // Kart ortak satır gibi tek düğmedir (ListeKartiSatiri); metinler
      // ve "Okunmadı" aynı düğümde okunur.
      final dugum = tester.getSemantics(
        find.descendant(of: kartlar.first, matching: find.byType(InkWell)),
      );
      expect(dugum, isSemantics(isButton: true, hasTapAction: true));
      expect(dugum.label, contains(arbMetni('rozet_kart_baslik')));
      expect(dugum.label, contains(arbMetni('rozet_kart_profilde_gor')));
      expect(dugum.label, contains(arbMetni('bildirim_okunmadi')));
      semantik.dispose();
    });

    testWidgets('kişisel rozet okundu işaretlenip kendi profilini açıyor', (
      tester,
    ) async {
      final tasima = _liste([_rozet(tayfa: false, tayfaId: null)]);
      await _ekraniAc(tester, tasima, yonlendirici: true);
      await tester.tap(find.text(arbMetni('rozet_kart_profilde_gor')));
      await tester.pumpAndSettle();
      expect(tasima.giden('PUT', okunduYolu), hasLength(1));
      expect(kisiSayfasi(kisiId), findsOneWidget);
    });

    for (final mod in [ThemeMode.light, ThemeMode.dark]) {
      for (final dil in ['tr', 'en']) {
        testWidgets('${mod.name} temada, $dil, 2× yazıda 320 dp taşmıyor', (
          tester,
        ) async {
          ekranBoyutu(tester, genislik: 320, yukseklik: 1200);
          ikiKatYazi(tester);
          await _ekraniAc(
            tester,
            _liste([
              _rozet(tayfa: false),
              {..._rozet(tayfa: true, okundu: true), 'id': bildirimId3},
            ]),
            themeMode: mod,
            locale: Locale(dil),
          );
          expect(tester.takeException(), isNull);
          expect(find.byType(RozetBildirimKarti), findsNWidgets(2));
          expect(
            find.text(arbMetni('rozet_kart_baslik', dil: dil)),
            findsNWidgets(2),
          );
          expect(
            find.text(arbMetni('rozet_kart_profilde_gor', dil: dil)),
            findsOneWidget,
          );
          expect(
            find.text(arbMetni('rozet_kart_tayfada_gor', dil: dil)),
            findsOneWidget,
          );
          _rozetAdiYok();
        });
      }
    }
  });

  group('uygulamada hedef', () {
    Finder zil() => find.byKey(const ValueKey('bildirim-zili'));
    String yol(WidgetTester tester) => yonlendiriciyiAl(tester).state.uri.path;

    List<Override> tayfaUyesi() => tayfaOverridelari(
      tasima: SahteTayfaTasima({
        'GET /v1/tayfas': _yanit(listeJson([etkinJson(ornekTayfaId)])),
      }),
    );

    Future<SahteTayfaTasima> ac(
      WidgetTester tester,
      Map<String, Object?> bildirim,
    ) async {
      ekranBoyutu(tester, yukseklik: 1200);
      final tasima = _liste([bildirim]);
      await uygulamayiAc(
        tester,
        tayfa: tayfaUyesi(),
        bildirim: bildirimOverridelari(tasima: tasima),
      );
      await tester.tap(zil());
      await tester.pumpAndSettle();
      expect(find.byType(BildirimSatiri), findsOneWidget);
      return tasima;
    }

    testWidgets('tayfa rozeti tayfanın ana sayfasını açıyor', (tester) async {
      final tasima = await ac(
        tester,
        _rozet(tayfa: true, tayfaId: ornekTayfaId, hedef: ornekTayfaId),
      );
      await tester.tap(find.byType(RozetBildirimKarti));
      await tester.pumpAndSettle();
      expect(tasima.giden('PUT', okunduYolu), hasLength(1));
      expect(yol(tester), Adresler.tayfa(ornekTayfaId));
    });
  });
}
