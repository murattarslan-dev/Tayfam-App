import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/tema/tema_tercihi.dart';
import 'package:tayfam/features/arkadas/data/arkadas_deposu.dart';
import 'package:tayfam/features/hesap/application/kayit_karsilamasi.dart';
import 'package:tayfam/features/hesap/hesap.dart';
import 'package:tayfam/features/profil/data/profil_deposu.dart';
import 'package:tayfam/features/profil/profil.dart';
import 'package:tayfam/features/tayfa/tayfa.dart';
import 'package:tayfam/shell/kabuk_iskeleti.dart';

import '../features/arkadas/sahteler.dart' show arkadasTasimasi;
import '../features/profil/sahteler.dart' show SahteTasima, profilYanitlari;
import '../yardimcilar.dart';

/// Kayıt az önce bitmiş (hoş geldin bayrağı açık) kullanıcı.
class _YeniKayit extends KayitKarsilamasiNotifier {
  @override
  KayitKarsilamasi? build() => const KayitKarsilamasi(ad: 'Deniz');
}

/// Tayfası olmayan, kaydı yeni bitmiş, davet linki olmadan gelen
/// kullanıcının ilk girişi (T-72): sayılan çıkış ve Profil sekmesinin
/// sahteleri (gerçek ağ yok).
final class _IlkGiris {
  int cikis = 0;

  List<Override> get overridelar => [
    kayitKarsilamasiProvider.overrideWith(_YeniKayit.new),
    profilDeposuProvider.overrideWithValue(
      ProfilDeposu(SahteTasima(profilYanitlari())),
    ),
    temaTercihiDeposuProvider.overrideWithValue(BellekTemaTercihiDeposu()),
    arkadasDeposuProvider.overrideWithValue(ArkadasDeposu(arkadasTasimasi())),
    uygulamadanCikProvider.overrideWithValue(() async {
      cikis++;
    }),
  ];
}

String _yol(WidgetTester tester) =>
    yonlendiriciyiAl(tester).routerDelegate.currentConfiguration.uri.path;

Finder _metin(String anahtar, {String dil = 'tr'}) =>
    find.text(arbMetni(anahtar, dil: dil));

Finder _sekme(String anahtar) => find.descendant(
  of: find.byType(NavigationBar),
  matching: find.text(arbMetni(anahtar)),
);

Future<bool> _geriTusu(WidgetTester tester) async {
  final islendi = await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  return islendi;
}

void main() {
  testWidgets('linksiz yeni kullanıcı hoş geldinden sekmeli kabuğa geçiyor', (
    tester,
  ) async {
    ekranBoyutu(tester);
    final o = _IlkGiris();
    await uygulamayiAc(tester, overrides: o.overridelar);

    expect(find.byType(KayitHosGeldinEkrani), findsOneWidget);
    expect(_yol(tester), '/tanisma-tamam');

    expect(_metin('hesap_kayit_tayfa_kodum_var'), findsOneWidget);
    expect(_metin('hesap_kayit_tayfa_kur'), findsOneWidget);
    await tester.tap(_metin('hesap_kayit_basla'));
    await tester.pumpAndSettle();

    // Tayfa sekmesinde boş durum (karşılama); sekmeler görünür.
    expect(_yol(tester), '/karsilama');
    expect(find.byType(KayitHosGeldinEkrani), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(KarsilamaEkrani), findsOneWidget);
    expect(_metin('karsilama_kodum_var'), findsOneWidget);
    expect(_metin('karsilama_tayfa_kur'), findsOneWidget);
    expect(tester.container().read(kayitKarsilamasiProvider), isNull);

    // Diğer sekmeler tayfasız da çalışıyor.
    await tester.tap(_sekme('gezinme_sekme_profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilEkrani), findsOneWidget);
  });

  testWidgets('hoş geldinde geri tuşu uygulamayı kapatmıyor, kabuğa dönüyor', (
    tester,
  ) async {
    ekranBoyutu(tester);
    final o = _IlkGiris();
    await uygulamayiAc(tester, overrides: o.overridelar);
    expect(find.byType(KayitHosGeldinEkrani), findsOneWidget);

    // Önceden: tek sayfalık üst düzey rota geri tuşunu işlemiyordu
    // (uygulama kapanıyordu) ve bayrak açıkken her adres buraya dönüyordu.
    expect(await _geriTusu(tester), isTrue);
    expect(o.cikis, 0);
    expect(_yol(tester), '/karsilama');
    expect(find.byType(NavigationBar), findsOneWidget);

    // Kabukta geri tuşu davranışı korunuyor (T-52): ilk basış uyarı,
    // uyarı görünürken ikinci basış çıkış.
    expect(await _geriTusu(tester), isTrue);
    expect(_metin('gezinme_cikis_uyarisi'), findsOneWidget);
    expect(o.cikis, 0);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(o.cikis, 1);
  });

  // Tayfa sekmesinin boş durumu (karşılama) ve hoş geldin: açık/koyu
  // tema, tr/en, 2× yazı ölçeği.
  for (final tema in [ThemeMode.light, ThemeMode.dark]) {
    for (final dil in ['tr', 'en']) {
      testWidgets('${tema.name}, $dil, 2×: hoş geldin → boş Tayfa sekmesi', (
        tester,
      ) async {
        ekranBoyutu(tester);
        ikiKatYazi(tester);
        final o = _IlkGiris();
        await uygulamayiAc(
          tester,
          themeMode: tema,
          locale: Locale(dil),
          overrides: o.overridelar,
        );

        expect(
          _metin('hesap_kayit_hosgeldin_aciklama', dil: dil),
          findsOneWidget,
        );
        // Tasarımdaki iki seçenek korunuyor; "Başlayalım" ek düğmedir.
        expect(_metin('hesap_kayit_tayfa_kodum_var', dil: dil), findsOneWidget);
        expect(_metin('hesap_kayit_tayfa_kur', dil: dil), findsOneWidget);
        expect(tester.takeException(), isNull);

        final basla = _metin('hesap_kayit_basla', dil: dil);
        await tester.ensureVisible(basla);
        await tester.pumpAndSettle();
        await tester.tap(basla);
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(KarsilamaEkrani));
        expect(
          Theme.of(context).brightness,
          tema == ThemeMode.dark ? Brightness.dark : Brightness.light,
        );
        expect(MediaQuery.textScalerOf(context).scale(10), 20);
        expect(_metin('karsilama_baslik', dil: dil), findsOneWidget);
        expect(_metin('karsilama_kodum_var', dil: dil), findsOneWidget);
        expect(_metin('karsilama_tayfa_kur', dil: dil), findsOneWidget);
        expect(_sekmeDilde('gezinme_sekme_kesfet', dil), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

Finder _sekmeDilde(String anahtar, String dil) => find.descendant(
  of: find.byType(NavigationBar),
  matching: find.text(arbMetni(anahtar, dil: dil)),
);
