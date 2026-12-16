import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:tayfam/app.dart';
import 'package:tayfam/core/ceviri/dil_tercihi.dart';
import 'package:tayfam/core/cihaz/cihaz_ayarlari.dart';
import 'package:tayfam/core/gezinme/adresler.dart';
import 'package:tayfam/core/gezinme/bildirim_zili.dart';
import 'package:tayfam/core/moduller/tayfa_module.dart';
import 'package:tayfam/core/oturum/oturum_durumu.dart';
import 'package:tayfam/core/surum/guncelleme.dart';
import 'package:tayfam/core/surum/surum.dart';
import 'package:tayfam/core/tema/tayfam_theme.dart';
import 'package:tayfam/features/kesfet/data/kesfet_deposu.dart';
import 'package:tayfam/features/arkadas/presentation/kisi_profili_ekrani.dart';
import 'package:tayfam/features/garaj/data/garaj_deposu.dart';
import 'package:tayfam/features/hosgeldin/hosgeldin.dart';
import 'package:tayfam/l10n/app_localizations.dart';
import 'package:tayfam/shell/okunmamis.dart';
import 'package:tayfam/shell/yonlendirici.dart';

import 'features/bildirim/sahteler.dart';
import 'features/birebir/sahteler.dart';
import 'features/tayfa/sahteler.dart';

/// Testlerde kullanılan, biçimi geçerli örnek tayfa kimlikleri.
const String ornekTayfaId = '0b8f6a52-3c1d-4e7a-9f20-6d5b4c3a2e10';
const String ikinciTayfaId = 'A3C9E1F0-7B2D-4C6E-8A1F-0E9D8C7B6A54';

/// Çeviri dosyasındaki (`lib/l10n/app_<dil>.arb`; varsayılan Türkçe şablon)
/// bir anahtarın metni. Test, ekrandaki metnin koda gömülü değil bu
/// dosyadan geldiğini doğrular.
String arbMetni(String anahtar, {String dil = 'tr'}) {
  final kaynak = File('lib/l10n/app_$dil.arb').readAsStringSync();
  final arb = jsonDecode(kaynak) as Map<String, Object?>;
  return arb[anahtar]! as String;
}

/// Ekranı [genislik] × [yukseklik] dp yapar ve test sonunda geri alır.
void ekranBoyutu(
  WidgetTester tester, {
  double genislik = 360,
  double yukseklik = 640,
}) {
  tester.view
    ..physicalSize = Size(genislik * 3, yukseklik * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Yazı ölçeğini 2× yapar ve test sonunda geri alır.
void ikiKatYazi(WidgetTester tester) {
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Oturum durumunu `SessionStore`'a bağlamadan sabit bir değerle başlatan
/// notifier (güvenli depo ve ağ yok).
class SabitOturumDurumu extends OturumDurumuNotifier {
  SabitOturumDurumu(this._ilk);

  final OturumDurumu _ilk;

  @override
  OturumDurumu build() => _ilk;
}

/// Tanıtım durumunu güvenli depoya bağlanmadan sabit bir değerle başlatan
/// notifier; `tamamla` yine çalışır (deposu testte bellektir).
class SabitTanitimDurumu extends TanitimNotifier {
  SabitTanitimDurumu(this._ilk);

  final TanitimDurumu _ilk;

  @override
  TanitimDurumu build() => _ilk;
}

/// Açılıştaki sürüm denetiminin sahtesi; ağ yok.
final class SahteSurumDenetleyici implements SurumDenetleyici {
  SahteSurumDenetleyici({this.gerekli = false, this.yeniSurum});

  final bool gerekli;

  /// Mağazadaki yeni sürüm ("Yeni sürüm" kartı); `null` ise kart yok.
  final String? yeniSurum;
  int cagri = 0;

  @override
  Future<SurumDenetimi> denetle() async {
    cagri++;
    final yeni = yeniSurum;
    return SurumDenetimi(
      guncellemeGerekli: gerekli,
      yeniSurum: yeni == null ? null : Surum.coz(yeni),
    );
  }
}

/// Bütün uygulamayı (yönlendirici dahil) açar.
///
/// Oturum [oturum] ile başlar (`null` ise override edilmez; test kendi
/// override'ını verir); sürüm denetimi [surumDenetleyici] ile (verilmezse
/// güncelleme gerekmez). Tayfa uçları ve son tayfa deposu [tayfa] ile
/// (verilmezse tayfa listesi boş); bildirim uçları [bildirim] ile
/// (verilmezse bildirim yok); birebir mesaj uçları [birebir] ile
/// (verilmezse konuşma yok). Hoş geldin tanıtımı [tanitim] ile başlar
/// (`null` ise override edilmez; varsayılan: gösterildi); cihaz ayarları
/// [cihazAyarlari] deposundadır (verilmezse boş bellek deposu); kendi
/// garajın [garaj] deposundan (verilmezse boş garaj). [sarmala] verilirse
/// uygulama onun döndürdüğü widget'ın içinde çizilir (mağaza görselleri:
/// telefon çerçevesi); [gozlemciler] provider gözlemcileridir. Gerçek
/// güvenli depo ve ağ kullanılmaz.
Future<void> uygulamayiAc(
  WidgetTester tester, {
  ThemeMode themeMode = ThemeMode.light,
  List<Override> overrides = const [],
  OturumDurumu? oturum = OturumDurumu.acik,
  SurumDenetleyici? surumDenetleyici,
  List<Override>? tayfa,
  List<Override>? bildirim,
  List<Override>? birebir,
  KesfetDeposu? kesfet,
  TanitimDurumu? tanitim = TanitimDurumu.gosterildi,
  CihazAyarlariDeposu? cihazAyarlari,
  GarajDeposu? garaj,
  Widget Function(Widget uygulama)? sarmala,
  List<ProviderObserver>? gozlemciler,
  Locale? locale = testDili,
  DilTercihiDeposu? dil,
}) async {
  final uygulama = ProviderScope(
    observers: gozlemciler,
    overrides: [
      // Dil seçimi yalnızca bellekte (gerçek güvenli depo yok; ADR-0035).
      dilTercihiDeposuProvider.overrideWithValue(
        dil ?? BellekDilTercihiDeposu(),
      ),
      ...tayfa ?? tayfaOverridelari(),
      ...bildirim ?? bildirimOverridelari(),
      ...birebir ?? birebirOverridelari(),
      if (oturum != null)
        oturumDurumuProvider.overrideWith(() => SabitOturumDurumu(oturum)),
      if (tanitim != null)
        tanitimProvider.overrideWith(() => SabitTanitimDurumu(tanitim)),
      cihazAyarlariDeposuProvider.overrideWithValue(
        cihazAyarlari ?? BellekCihazAyarlariDeposu(),
      ),
      surumDenetleyiciProvider.overrideWithValue(
        surumDenetleyici ?? SahteSurumDenetleyici(),
      ),
      // Keşfet sekmesi (ADR-0030): boş akış; gerçek ağ yok.
      kesfetDeposuProvider.overrideWithValue(
        kesfet ??
            KesfetDeposu(
              SahteTayfaTasima({
                'GET /v1/discover/events': (_) => {'items': <Object?>[]},
              }),
            ),
      ),
      // Profildeki Garajım ve araç formundaki "Garajımdan seç": boş
      // garaj; gerçek ağ yok.
      garajDeposuProvider.overrideWithValue(
        garaj ??
            GarajDeposu(
              SahteTayfaTasima({
                'GET /v1/me/garage': (_) => {
                  'vehicles': <Object?>[],
                  'caller_can_add': true,
                },
              }),
            ),
      ),
      // Bildirim zilinin rozeti (`shell/kayitlar.dart` ile aynı; ADR-0030).
      okunmamisBildirimYuvasiProvider.overrideWith(
        (ref) => ref.watch(okunmamisBildirimSayisiProvider),
      ),
      ...overrides,
    ],
    child: TayfamApp(themeMode: themeMode, locale: locale),
  );
  await tester.pumpWidget(sarmala?.call(uygulama) ?? uygulama);
  await tester.pumpAndSettle();
}

/// Testlerin varsayılan arayüz dili: Türkçe (şablon dil). İngilizce
/// testler `locale: const Locale('en')` verir (ADR-0035).
const Locale testDili = Locale('tr');

/// Uygulamanın yönlendiricisi.
GoRouter yonlendiriciyiAl(WidgetTester tester) =>
    tester.container().read(yonlendiriciProvider);

/// [kisiSayfasi]'nın gösterdiği metnin öneki.
const String _kisiSayfasiOneki = 'kisi-sayfasi:';

/// [widgetAc] ile açılan ekrandan `Adresler.kisi(kullaniciId)`'ye
/// gidildiyse görünen yer tutucu sayfa (issue #185).
Finder kisiSayfasi(String kullaniciId) =>
    find.text('$_kisiSayfasiOneki$kullaniciId');

/// [widgetAc] ile açılan ekrandan anlık etkinlik sihirbazına gidildiyse
/// görünen yer tutucunun öneki; ardından adresin sorgu metni gelir.
const String anlikSayfasiOneki = 'anlik-sayfasi:';

/// [widgetAc] ile açılan ekrandan Şimdi başlat ekranına gidildiyse görünen
/// yer tutucunun öneki; ardından adresin sorgu metni gelir.
const String simdiSayfasiOneki = 'simdi-sayfasi:';

/// Herhangi bir kişi profili yer tutucusu açık mı.
Finder herhangiKisiSayfasi() => find.textContaining(_kisiSayfasiOneki);

/// Bütün uygulamayla ([uygulamayiAc]) açılan testte [kullaniciId]'nin
/// kişi profili ekranı (issue #185).
Finder uygulamadaKisiProfili(String kullaniciId) => find.byWidgetPredicate(
  (w) => w is KisiProfiliEkrani && w.kullaniciId == kullaniciId,
);

/// Açık kişi profili yer tutucusunu kapatıp önceki ekrana döner.
Future<void> kisiSayfasindanDon(WidgetTester tester) async {
  Navigator.of(tester.element(herhangiKisiSayfasi())).pop();
  await tester.pumpAndSettle();
}

/// Tek bir widget'ı uygulamanın çeviri ve tema ayarlarıyla açar (ekran ve
/// bileşen testleri için; uygulamanın yönlendiricisi yok). [yonlendirici]
/// `true` ise ekran, yalnızca kendisini ve kişi profili adresinin yer
/// tutucusunu ([kisiSayfasi]) bilen bir `GoRouter`'la açılır. [dur]
/// `false` ise animasyonun bitmesi beklenmez (dönen ilerleme göstergesi).
/// Tayfa uçları [tayfa] ile (verilmezse tayfa listesi boş); gerçek ağ
/// yok.
Future<void> widgetAc(
  WidgetTester tester,
  Widget widget, {
  ThemeMode themeMode = ThemeMode.light,
  List<Override> overrides = const [],
  bool dur = true,
  List<Override>? tayfa,
  bool yonlendirici = false,
  Locale locale = testDili,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...tayfa ?? tayfaOverridelari(), ...overrides],
      child: yonlendirici
          ? MaterialApp.router(
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: TayfamTheme.acik(),
              darkTheme: TayfamTheme.koyu(),
              themeMode: themeMode,
              routerConfig: GoRouter(
                routes: [
                  GoRoute(path: '/', builder: (_, _) => widget),
                  GoRoute(
                    path: '${Adresler.kisiOneki}/:id',
                    builder: (_, durum) => Scaffold(
                      body: Text(
                        '$_kisiSayfasiOneki${durum.pathParameters['id']}',
                      ),
                    ),
                  ),
                  // Anlık etkinlik sihirbazının yer tutucusu (ADR-0026): sorgu
                  // metni görünür ("Bir şey yapalım").
                  GoRoute(
                    path: Adresler.anlikEtkinlikYolu,
                    builder: (_, durum) => Scaffold(
                      body: Text('$anlikSayfasiOneki${durum.uri.query}'),
                    ),
                  ),
                  // Şimdi başlat ekranının yer tutucusu (App ADR-0032).
                  GoRoute(
                    path: Adresler.simdiYolu,
                    builder: (_, durum) => Scaffold(
                      body: Text('$simdiSayfasiOneki${durum.uri.query}'),
                    ),
                  ),
                ],
              ),
            )
          : MaterialApp(
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: TayfamTheme.acik(),
              darkTheme: TayfamTheme.koyu(),
              themeMode: themeMode,
              home: widget,
            ),
    ),
  );
  if (dur) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Testlerde kullanılan sahte bir tayfa modülü: `/t/<tayfaId>/deneme`
/// altında tek bir sayfası vardır.
class DenemeModulu implements TayfaModule {
  const DenemeModulu({this.sunucuAnahtari = 'events'});

  static const String sayfaMetni = 'deneme-modulu-sayfasi';

  @override
  final String sunucuAnahtari;

  @override
  List<RouteBase> get rotalar => [
    GoRoute(
      path: 'deneme',
      builder: (context, state) =>
          const Scaffold(body: Center(child: Text(sayfaMetni))),
    ),
  ];

  @override
  Widget anaSayfaKarti(BuildContext context, String tayfaId) =>
      const SizedBox.shrink();

  @override
  Future<void> anaSayfayiYenile(WidgetRef ref, String tayfaId) async {}

  @override
  Widget? anaSayfaOneCikan(BuildContext context, String tayfaId) => null;

  @override
  OlusturmaSecenegi? get olusturmaSecenegi => null;

  @override
  KurulumAdimi? get kurulumAdimi => null;
}
