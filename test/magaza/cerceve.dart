import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:tayfam/core/bilesenler/tayfam_logo.dart';
import 'package:tayfam/core/tema/tayfam_colors.dart';
import 'package:tayfam/core/tema/tayfam_theme.dart';
import 'package:tayfam/core/tema/tayfam_typography.dart';
import 'package:tayfam/l10n/app_localizations.dart';

/// Mağaza görselinin hedefi: çıktı boyutu, telefon ekranının mantıksal
/// boyutu ve durum çubuğu ölçüleri.
enum MagazaHedefi {
  /// Google Play telefon: 1080 × 1920 (9:16). Ekran 412 × 915 dp.
  play(
    klasor: 'play',
    cikti: Size(1080, 1920),
    oran: 2,
    ekran: Size(412, 915),
    ustBosluk: 32,
    altBosluk: 20,
    kose: 36,
    telefonOrani: 0.74,
    telefonUstu: 0.285,
  ),

  /// App Store iPhone 6,9": 1320 × 2868. Ekran 390 × 844 pt.
  ios(
    klasor: 'ios',
    cikti: Size(1320, 2868),
    oran: 3,
    ekran: Size(390, 844),
    ustBosluk: 54,
    altBosluk: 30,
    kose: 52,
    telefonOrani: 0.8,
    telefonUstu: 0.275,
  );

  const MagazaHedefi({
    required this.klasor,
    required this.cikti,
    required this.oran,
    required this.ekran,
    required this.ustBosluk,
    required this.altBosluk,
    required this.kose,
    required this.telefonOrani,
    required this.telefonUstu,
  });

  /// Çıktı klasörünün adı.
  final String klasor;

  /// PNG'nin piksel boyutu.
  final Size cikti;

  /// Tuvalin mantıksal pikselinden PNG pikseline oran.
  final double oran;

  /// Telefon ekranının mantıksal boyutu (uygulama bu boyutta çizilir).
  final Size ekran;

  /// Durum çubuğu (üst güvenli alan) yüksekliği.
  final double ustBosluk;

  /// Alt güvenli alan (hareket çubuğu / ana ekran göstergesi).
  final double altBosluk;

  /// Ekranın köşe yarıçapı.
  final double kose;

  /// Telefon çerçevesinin genişliği, tuval genişliğine oranla.
  final double telefonOrani;

  /// Telefonun üst kenarı, tuval yüksekliğine oranla (alt kenar tuvalden
  /// taşar).
  final double telefonUstu;

  /// Tuvalin mantıksal boyutu.
  Size get tuval => cikti / oran;

  bool get iosMu => this == MagazaHedefi.ios;
}

/// İçerik alanının anahtarı: telefon ekranı (uygulamanın çizildiği alan).
const Key icerikAlaniAnahtari = ValueKey('magaza-icerik-alani');

/// Görselin zemini: kareden kareye dönüşümlü (`tayfam/19-aso-ve-magaza-gorselleri.md`
/// §4).
enum MagazaZemini { mor, acik }

/// Telefonun kenarına binen, hafif eğik bilgi kartı (Hanio'nun mağaza
/// görsellerindeki gibi). Ekrandaki gerçek bir öğeyi öne çıkarır.
final class YuzenKart {
  const YuzenKart({
    required this.ikon,
    required this.ton,
    required this.baslik,
    required this.aciklama,
    required this.x,
    required this.y,
    this.aci = 0,
  });

  final IconData ikon;

  /// İkon karosunun tonu.
  final KartTonu ton;

  final String baslik;
  final String aciklama;

  /// Kartın sol üst köşesi, tuvalin genişlik ve yüksekliğine oranla.
  /// Negatif ya da kart genişliğiyle 1'i aşan değer kartı kenardan taşırır.
  final double x;
  final double y;

  /// Derece cinsinden eğim.
  final double aci;
}

/// Yüzen kartın ikon karosu tonu (marka paletinin tint'leri).
enum KartTonu { marka, teal, mango, nar }

/// Mağaza görseli: dönüşümlü zemin, üstte büyük harf modül etiketi, iki
/// satır başlık ve alt başlık; altında telefon çerçevesi içinde uygulamanın
/// gerçek ekranı ([uygulama]). Telefon tuvalin alt kenarından taşar;
/// [kartlar] telefonun üstüne biner.
///
/// Uygulama, telefon ekranının boyutunda ([MagazaHedefi.ekran]) ve kendi
/// `MediaQuery`'siyle çizilir; çerçeve onu tuvale sığacak kadar ölçekler.
class MagazaCercevesi extends StatelessWidget {
  const MagazaCercevesi({
    super.key,
    required this.hedef,
    required this.zemin,
    required this.etiket,
    required this.baslik,
    required this.altBaslik,
    required this.uygulama,
    this.kartlar = const [],
    this.durumCubuguAcik = false,
    this.durumCubuguZemini = false,
  });

  final MagazaHedefi hedef;
  final MagazaZemini zemin;

  /// Üstteki küçük modül etiketi; büyük harfle yazılmış gelir (PS kararı
  /// 2026-12-12: yalnızca mağaza görsellerinde).
  final String etiket;

  /// İki satırlık büyük başlık.
  final String baslik;

  /// Tek satırlık alt başlık.
  final String altBaslik;

  /// Telefonun içindeki uygulama.
  final Widget uygulama;

  final List<YuzenKart> kartlar;

  /// Durum çubuğu yazısı beyaz mı (ekranın üstü mor olduğunda).
  final bool durumCubuguAcik;

  /// Durum çubuğunun arkası sayfa zemini mi (kaydırılmış ekranlarda içerik
  /// durum çubuğunun altında kalmasın diye).
  final bool durumCubuguZemini;

  @override
  Widget build(BuildContext context) {
    const r = TayfamColors.acik;
    final tuval = hedef.tuval;
    final w = tuval.width;
    final mor = zemin == MagazaZemini.mor;
    final zeminRengi = mor ? r.markaYuzey : r.zemin;
    final baslikRengi = mor ? r.markaYuzeyUstu : r.metin;
    final etiketRengi = mor ? r.mango : r.marka;
    final altRengi = mor ? r.tintMarka : r.metinIkincil;
    final telefonGenisligi = w * hedef.telefonOrani;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('tr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: TayfamTheme.acik(),
      home: MediaQuery(
        data: MediaQueryData(size: tuval, devicePixelRatio: hedef.oran),
        // Material: başlıklar "Material yok" sarı alt çizgisiyle çizilmesin.
        child: Material(
          color: zeminRengi,
          child: SizedBox.fromSize(
            size: tuval,
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _Izgara(
                      renk: (mor ? Colors.white : r.marka).withValues(
                        alpha: mor ? 0.06 : 0.05,
                      ),
                      aralik: w / 18,
                    ),
                  ),
                ),
                Positioned(
                  top: tuval.height * 0.052,
                  left: w * 0.07,
                  right: w * 0.07,
                  child: Column(
                    children: [
                      Text(
                        etiket,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: TayfamTypography.aile,
                          fontWeight: FontWeight.w800,
                          fontSize: w * 0.034,
                          letterSpacing: w * 0.034 * 0.22,
                          color: etiketRengi,
                        ),
                      ),
                      SizedBox(height: w * 0.018),
                      Text(
                        baslik,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(
                          fontFamily: TayfamTypography.aile,
                          fontWeight: FontWeight.w800,
                          fontSize: w * 0.084,
                          height: 1.04,
                          letterSpacing: -w * 0.084 * 0.02,
                          color: baslikRengi,
                        ),
                      ),
                      SizedBox(height: w * 0.022),
                      Text(
                        altBaslik,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(
                          fontFamily: TayfamTypography.aile,
                          fontWeight: FontWeight.w500,
                          fontSize: w * 0.036,
                          height: 1.3,
                          color: altRengi,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: tuval.height * hedef.telefonUstu,
                  left: (w - telefonGenisligi) / 2,
                  width: telefonGenisligi,
                  child: FittedBox(
                    fit: BoxFit.fitWidth,
                    alignment: Alignment.topCenter,
                    child: _Telefon(
                      hedef: hedef,
                      durumCubuguAcik: durumCubuguAcik,
                      durumCubuguZemini: durumCubuguZemini,
                      child: uygulama,
                    ),
                  ),
                ),
                for (final kart in kartlar)
                  Positioned(
                    left: w * kart.x,
                    top: tuval.height * kart.y,
                    width: w * 0.5,
                    child: Transform.rotate(
                      angle: kart.aci * math.pi / 180,
                      child: _KartGorunumu(kart: kart, w: w),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Google Play öne çıkan görseli (1024 × 500; tuval 512 × 250, oran 2):
/// mor zemin, ortada logo, altında slogan ve dört hap (Hanio'nun öne çıkan
/// görseli gibi; `tayfam/19-aso-ve-magaza-gorselleri.md` §4).
class OneCikanGorsel extends StatelessWidget {
  const OneCikanGorsel({super.key, required this.slogan, required this.haplar});

  /// PNG boyutu.
  static const Size cikti = Size(1024, 500);

  /// Tuvalin mantıksal pikselinden PNG pikseline oran.
  static const double oran = 2;

  final String slogan;

  /// Simge ve ad; dört tane.
  final List<(IconData, String)> haplar;

  @override
  Widget build(BuildContext context) {
    const r = TayfamColors.acik;
    const tuval = Size(512, 250);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('tr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: TayfamTheme.acik(),
      home: MediaQuery(
        data: const MediaQueryData(size: tuval, devicePixelRatio: oran),
        child: Material(
          color: r.markaYuzey,
          child: SizedBox.fromSize(
            size: tuval,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _Izgara(
                      renk: Colors.white.withValues(alpha: 0.06),
                      aralik: tuval.width / 24,
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TayfamLogo.yazili(boyut: 52, zemin: r.markaYuzey),
                      const SizedBox(height: 14),
                      Text(
                        slogan,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: TayfamTypography.aile,
                          fontWeight: FontWeight.w800,
                          fontSize: 24,
                          height: 1.1,
                          color: r.markaYuzeyUstu,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (i, (ikon, ad)) in haplar.indexed) ...[
                            if (i > 0) const SizedBox(width: 8),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(ikon, size: 13, color: r.mango),
                                    const SizedBox(width: 5),
                                    Text(
                                      ad,
                                      style: TextStyle(
                                        fontFamily: TayfamTypography.aile,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11.5,
                                        color: r.markaYuzeyUstu,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Zemindeki çok silik ızgara dokusu.
class _Izgara extends CustomPainter {
  const _Izgara({required this.renk, required this.aralik});

  final Color renk;
  final double aralik;

  @override
  void paint(Canvas canvas, Size size) {
    final kalem = Paint()
      ..color = renk
      ..strokeWidth = 0.5;
    for (var x = aralik; x < size.width; x += aralik) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), kalem);
    }
    for (var y = aralik; y < size.height; y += aralik) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), kalem);
    }
  }

  @override
  bool shouldRepaint(_Izgara eski) =>
      eski.renk != renk || eski.aralik != aralik;
}

class _KartGorunumu extends StatelessWidget {
  const _KartGorunumu({required this.kart, required this.w});

  final YuzenKart kart;
  final double w;

  @override
  Widget build(BuildContext context) {
    const r = TayfamColors.acik;
    final (zemin, ikonRengi) = switch (kart.ton) {
      KartTonu.marka => (r.tintMarka, r.marka),
      KartTonu.teal => (r.tintTeal, r.tintTealUstu),
      KartTonu.mango => (r.tintMango, r.tintMangoUstu),
      KartTonu.nar => (r.tintNar, r.narMetin),
    };
    final karo = w * 0.085;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: r.kart,
        borderRadius: BorderRadius.circular(w * 0.04),
        boxShadow: const [
          BoxShadow(
            color: Color(0x401B1036),
            blurRadius: 28,
            offset: Offset(0, 12),
            spreadRadius: -6,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(w * 0.03),
        child: Row(
          children: [
            Container(
              width: karo,
              height: karo,
              decoration: BoxDecoration(
                color: zemin,
                borderRadius: BorderRadius.circular(karo * 0.3),
              ),
              child: Icon(kart.ikon, size: karo * 0.55, color: ikonRengi),
            ),
            SizedBox(width: w * 0.028),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    kart.baslik,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: TayfamTypography.aile,
                      fontWeight: FontWeight.w800,
                      fontSize: w * 0.034,
                      height: 1.2,
                      color: r.metin,
                    ),
                  ),
                  Text(
                    kart.aciklama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: TayfamTypography.aile,
                      fontWeight: FontWeight.w500,
                      fontSize: w * 0.026,
                      height: 1.3,
                      color: r.metinIkincil,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Telefon extends StatelessWidget {
  const _Telefon({
    required this.hedef,
    required this.durumCubuguAcik,
    required this.durumCubuguZemini,
    required this.child,
  });

  final MagazaHedefi hedef;
  final bool durumCubuguAcik;
  final bool durumCubuguZemini;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const acik = TayfamColors.acik;
    const koyu = TayfamColors.koyu;
    const cerceve = 12.0;
    final ekran = hedef.ekran;
    final yazi = durumCubuguAcik ? acik.markaYuzeyUstu : acik.metin;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: koyu.zemin,
        borderRadius: BorderRadius.circular(hedef.kose + cerceve),
        border: Border.all(color: koyu.cizgi, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(cerceve),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(hedef.kose),
          child: SizedBox.fromSize(
            key: icerikAlaniAnahtari,
            size: ekran,
            child: Stack(
              children: [
                Positioned.fill(
                  child: MediaQuery(
                    data: MediaQueryData(
                      size: ekran,
                      devicePixelRatio: 3,
                      padding: EdgeInsets.only(
                        top: hedef.ustBosluk,
                        bottom: hedef.altBosluk,
                      ),
                      viewPadding: EdgeInsets.only(
                        top: hedef.ustBosluk,
                        bottom: hedef.altBosluk,
                      ),
                    ),
                    child: child,
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: hedef.ustBosluk,
                  child: _DurumCubugu(
                    hedef: hedef,
                    renk: yazi,
                    zemin: durumCubuguZemini ? acik.zemin : null,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: hedef.iosMu ? 8 : 6,
                  child: Center(
                    child: Container(
                      width: hedef.iosMu ? 134 : 108,
                      height: hedef.iosMu ? 5 : 4,
                      decoration: BoxDecoration(
                        color: acik.metin,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Telefonun durum çubuğu: saat solda, sinyal, kablosuz ve pil sağda;
/// iOS'ta ortada ada.
class _DurumCubugu extends StatelessWidget {
  const _DurumCubugu({
    required this.hedef,
    required this.renk,
    required this.zemin,
  });

  final MagazaHedefi hedef;
  final Color renk;
  final Color? zemin;

  @override
  Widget build(BuildContext context) {
    final ios = hedef.iosMu;
    final saat = Text(
      '9:41',
      style: TextStyle(
        fontFamily: TayfamTypography.aile,
        fontWeight: FontWeight.w700,
        fontSize: ios ? 17 : 14,
        color: renk,
      ),
    );
    final simgeler = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.signal_cellular_alt, size: ios ? 18 : 16, color: renk),
        const SizedBox(width: 4),
        Icon(Icons.wifi, size: ios ? 18 : 16, color: renk),
        const SizedBox(width: 4),
        Icon(Icons.battery_full, size: ios ? 20 : 16, color: renk),
      ],
    );
    return ColoredBox(
      color: zemin ?? Colors.transparent,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: ios ? 32 : 20),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (ios)
              Positioned(
                top: 11,
                child: Container(
                  width: 124,
                  height: 36,
                  decoration: BoxDecoration(
                    color: TayfamColors.koyu.zemin,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            Align(
              alignment: ios ? const Alignment(-1, 0.25) : Alignment.center,
              child: Row(children: [saat, const Spacer(), simgeler]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Uygulamanın gömülü fontlarını (Bricolage Grotesque) ve Material
/// simgelerini test ortamına yükler. `flutter test` varsayılan olarak her
/// metni kutularla çizen test fontunu kullanır; mağaza görselinde gerçek
/// fontlar gerekir. Font listesi Flutter'ın ürettiği `FontManifest.json`'dan
/// okunur (pubspec.yaml'daki fontlar ve `uses-material-design`).
Future<void> uygulamaFontlariniYukle() async {
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<Object?>;
  for (final aile in manifest.cast<Map<String, Object?>>()) {
    final yukleyici = FontLoader(aile['family']! as String);
    for (final font
        in (aile['fonts']! as List<Object?>).cast<Map<String, Object?>>()) {
      yukleyici.addFont(rootBundle.load(font['asset']! as String));
    }
    await yukleyici.load();
  }
}
