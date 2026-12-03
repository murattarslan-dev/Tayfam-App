import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tayfam/core/tema/tayfam_radii.dart';
import 'package:tayfam/core/tema/tayfam_sizes.dart';
import 'package:tayfam/core/tema/tayfam_spacing.dart';
import 'package:tayfam/core/tema/tema_baglami.dart';
import 'package:tayfam/l10n/app_localizations.dart';

/// Reklam görselinin (MediaView) en/boy oranı: yatay 16:9 (ADR-0037 §3).
const double reklamMedyaOrani = 16 / 9;

/// Yerel görünümün satır yüksekliği tahmini (tasarım ölçeğindeki 1.4'ün
/// biraz üstü). Fazla tahmin edilen yükseklik yerel tarafta görsele
/// verilir; metin hiçbir zaman kesilmez.
const double _satirTahmini = 1.5;

/// Native reklam kartının yerel (Android/iOS) görünümüne giden ayarlar
/// (ADR-0037 §3): tema token'larından renkler, yazı ölçeği uygulanmış
/// punto, ölçüler ve çeviri dosyasından "Reklam" etiketi. Kart çerçevesi
/// (`TayfamKart`) Flutter'da çizilir; yerel görünüm yalnızca içini çizer.
///
/// Tek kaynak Flutter temasıdır: yerel kodda renk, punto ya da boşluk
/// sabiti yoktur. Tema, dil ya da yazı ölçeği değişince ayar değişir ve
/// reklam yeni ayarla yeniden yüklenir.
@immutable
final class ReklamGorunumAyari {
  const ReklamGorunumAyari({
    required this.etiket,
    required this.metinRengi,
    required this.govdeRengi,
    required this.ikincilRenk,
    required this.etiketZemini,
    required this.etiketMetni,
    required this.eylemZemini,
    required this.eylemMetni,
    required this.cizgiRengi,
    required this.baslikPuntosu,
    required this.govdePuntosu,
    required this.etiketPuntosu,
    required this.eylemPuntosu,
  });

  /// Etkin temadan, dilden ve yazı ölçeğinden.
  factory ReklamGorunumAyari.baglamdan(BuildContext context) {
    final r = context.renkler;
    final yazi = context.yazi;
    final olcek = MediaQuery.textScalerOf(context);
    double punto(TextStyle? stil) => olcek.scale(stil?.fontSize ?? 0);
    return ReklamGorunumAyari(
      etiket: AppLocalizations.of(context).reklam_etiketi,
      metinRengi: r.metin,
      govdeRengi: r.metinGovde,
      ikincilRenk: r.metinIkincil,
      etiketZemini: r.tintMango,
      etiketMetni: r.tintMangoUstu,
      eylemZemini: r.birincilEylem,
      eylemMetni: r.birincilEylemUstu,
      cizgiRengi: r.cizgi,
      baslikPuntosu: punto(yazi.titleMedium),
      govdePuntosu: punto(yazi.bodySmall),
      etiketPuntosu: punto(yazi.labelMedium),
      eylemPuntosu: punto(yazi.labelLarge),
    );
  }

  /// Görünür "Reklam" / "Ad" etiketi.
  final String etiket;

  /// Başlık (headline) rengi.
  final Color metinRengi;

  /// Gövde (body) rengi.
  final Color govdeRengi;

  /// Reklamveren adı rengi.
  final Color ikincilRenk;

  /// Etiket hapının zemini ve metni.
  final Color etiketZemini;
  final Color etiketMetni;

  /// Eylem düğmesinin (call to action) zemini ve metni.
  final Color eylemZemini;
  final Color eylemMetni;

  /// Görsel ve ikon çevresindeki ince çizgi.
  final Color cizgiRengi;

  /// Yazı ölçeği uygulanmış puntolar (mantıksal piksel).
  final double baslikPuntosu;
  final double govdePuntosu;
  final double etiketPuntosu;
  final double eylemPuntosu;

  /// Kartın içinin (iç boşluk hariç) yüksekliği; [genislik] içerik
  /// genişliğidir. Düzen (yukarıdan aşağıya): etiket satırı, 16:9 görsel,
  /// ikon + başlık (2 satır) + reklamveren (1 satır), gövde (2 satır),
  /// eylem düğmesi. Yerel görünüm aynı sırayı kullanır; artan yükseklik
  /// görsele gider.
  double icerikYuksekligi(double genislik) {
    final etiketSatiri = math.max(
      etiketPuntosu * _satirTahmini + 2 * TayfamSpacing.s4,
      TayfamSizes.ikon,
    );
    final medya = genislik / reklamMedyaOrani;
    final baslikBlogu = math.max(
      TayfamSpacing.s40,
      2 * baslikPuntosu * _satirTahmini + govdePuntosu * _satirTahmini,
    );
    final govde = 2 * govdePuntosu * _satirTahmini;
    final eylem = math.max(
      TayfamSizes.dokunmaMin,
      eylemPuntosu * _satirTahmini + 2 * TayfamSpacing.s12,
    );
    return etiketSatiri +
        TayfamSpacing.s12 +
        medya +
        TayfamSpacing.s12 +
        baslikBlogu +
        TayfamSpacing.s8 +
        govde +
        TayfamSpacing.s12 +
        eylem;
  }

  /// Yerel fabrikaya giden `customOptions` (ADR-0037 §3). Renkler ARGB
  /// tamsayı, ölçüler mantıksal pikseldir. Yalnızca görünüm ayarıdır;
  /// kullanıcı verisi taşımaz.
  Map<String, Object> get platformVerisi => {
    'etiket': etiket,
    'metinRengi': metinRengi.toARGB32(),
    'govdeRengi': govdeRengi.toARGB32(),
    'ikincilRenk': ikincilRenk.toARGB32(),
    'etiketZemini': etiketZemini.toARGB32(),
    'etiketMetni': etiketMetni.toARGB32(),
    'eylemZemini': eylemZemini.toARGB32(),
    'eylemMetni': eylemMetni.toARGB32(),
    'cizgiRengi': cizgiRengi.toARGB32(),
    'baslikPuntosu': baslikPuntosu,
    'govdePuntosu': govdePuntosu,
    'etiketPuntosu': etiketPuntosu,
    'eylemPuntosu': eylemPuntosu,
    'satirOrani': _satirTahmini,
    'bosluk4': TayfamSpacing.s4,
    'bosluk8': TayfamSpacing.s8,
    'bosluk12': TayfamSpacing.s12,
    'ikonBoyutu': TayfamSpacing.s40,
    'dugmeYuksekligi': TayfamSizes.dokunmaMin,
    'hapYaricapi': TayfamRadii.hap,
    'medyaYaricapi': TayfamRadii.onizleme,
    'dugmeYaricapi': TayfamRadii.dugme,
    'kenar': TayfamSizes.kenar,
  };

  @override
  bool operator ==(Object other) =>
      other is ReklamGorunumAyari &&
      other.etiket == etiket &&
      other.metinRengi == metinRengi &&
      other.govdeRengi == govdeRengi &&
      other.ikincilRenk == ikincilRenk &&
      other.etiketZemini == etiketZemini &&
      other.etiketMetni == etiketMetni &&
      other.eylemZemini == eylemZemini &&
      other.eylemMetni == eylemMetni &&
      other.cizgiRengi == cizgiRengi &&
      other.baslikPuntosu == baslikPuntosu &&
      other.govdePuntosu == govdePuntosu &&
      other.etiketPuntosu == etiketPuntosu &&
      other.eylemPuntosu == eylemPuntosu;

  @override
  int get hashCode => Object.hash(
    etiket,
    metinRengi,
    govdeRengi,
    ikincilRenk,
    etiketZemini,
    etiketMetni,
    eylemZemini,
    eylemMetni,
    cizgiRengi,
    baslikPuntosu,
    govdePuntosu,
    etiketPuntosu,
    eylemPuntosu,
  );
}
