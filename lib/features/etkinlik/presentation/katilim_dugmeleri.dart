import 'package:flutter/material.dart';

import 'package:tayfam/core/api/gen/models.dart';
import 'package:tayfam/core/bilesenler/bilesenler.dart';
import 'package:tayfam/core/bilesenler/eylem_icerigi.dart';
import 'package:tayfam/core/tema/tema.dart';
import 'package:tayfam/l10n/app_localizations.dart';

/// Kullanıcının cevabına karşılık gelen seçili düğme. Bekleme listesindeki
/// kullanıcıda "Geliyorum" seçili görünür (sunucu cevabı bekleme listesine
/// almıştır).
RsvpRequestStatus? seciliKatilim(RsvpStatus? cevap) => switch (cevap) {
  RsvpStatus.going || RsvpStatus.waitlist => RsvpRequestStatus.going,
  RsvpStatus.maybe => RsvpRequestStatus.maybe,
  RsvpStatus.notGoing => RsvpRequestStatus.notGoing,
  RsvpStatus.unknown || null => null,
};

/// Geliyorum / Belki / Gelmiyorum (tasarım: Ana-Ilk-Ekran, Etkinlik-Detay):
/// üç eşit düğme; seçili olan dolu marka (koyu temada brand-dark) ve
/// işaretli, diğerleri çerçeveli. Tayfa ana sayfasının "Sıradaki" kartı ve
/// etkinlik detayının özet kartı aynı düğmeleri kullanır.
///
/// [onSecildi] `null` ise düğmeler devre dışıdır (gönderim sürerken).
class KatilimDugmeleri extends StatelessWidget {
  const KatilimDugmeleri({
    super.key,
    required this.cevap,
    required this.onSecildi,
  });

  /// Kullanıcının sunucudaki cevabı.
  final RsvpStatus? cevap;

  final ValueChanged<RsvpRequestStatus>? onSecildi;

  @override
  Widget build(BuildContext context) {
    final m = AppLocalizations.of(context);
    final secili = seciliKatilim(cevap);
    final onSecildi = this.onSecildi;
    final seciliEtiket = switch (secili) {
      RsvpRequestStatus.going => m.etkinlik_cevap_going,
      RsvpRequestStatus.maybe => m.etkinlik_cevap_maybe,
      RsvpRequestStatus.notGoing => m.etkinlik_cevap_not_going,
      _ => null,
    };
    return Semantics(
      container: true,
      label: m.etkinlik_ana_katilim_grubu,
      // Ölçüm IntrinsicHeight'ın dışında yapılır (LayoutBuilder içsel boyut
      // sorgusunu desteklemez).
      child: LayoutBuilder(
        builder: (context, kisit) => _satir(
          context,
          secili: secili,
          onSecildi: onSecildi,
          onayIkonu:
              seciliEtiket != null &&
              _onayIkonuSigar(context, seciliEtiket, kisit.maxWidth),
        ),
      ),
    );
  }

  /// Seçili düğmenin onay ikonu, [etiket] ile birlikte tek satıra sığıyorsa
  /// gösterilir. Sığmıyorsa gizlenir: dar ekranda (ör. 412 dp'de "Sıradaki"
  /// kartı) kelime "Geliyoru / m" diye bölünmez, büyük yazı ölçeğinde etiket
  /// düğmenin tüm genişliğinde sarılır. Seçili olduğu dolgu ve ekran
  /// okuyucunun "seçili" bilgisiyle anlaşılmaya devam eder (T-79).
  static bool _onayIkonuSigar(
    BuildContext context,
    String etiket,
    double satirGenisligi,
  ) {
    if (!satirGenisligi.isFinite) return true;
    final icerikGenisligi =
        (satirGenisligi - 2 * TayfamSpacing.s8) / 3 - _bosluk.horizontal;
    final boyaci = TextPainter(
      text: TextSpan(text: etiket, style: context.yazi.labelLarge),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final etiketGenisligi = boyaci.width;
    boyaci.dispose();
    return etiketGenisligi + TayfamSizes.ikon + TayfamSpacing.s8 <=
        icerikGenisligi;
  }

  Widget _satir(
    BuildContext context, {
    required RsvpRequestStatus? secili,
    required ValueChanged<RsvpRequestStatus>? onSecildi,
    required bool onayIkonu,
  }) {
    final m = AppLocalizations.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (sira, (durum, etiket)) in [
            (RsvpRequestStatus.going, m.etkinlik_cevap_going),
            (RsvpRequestStatus.maybe, m.etkinlik_cevap_maybe),
            (RsvpRequestStatus.notGoing, m.etkinlik_cevap_not_going),
          ].indexed) ...[
            if (sira > 0) const SizedBox(width: TayfamSpacing.s8),
            Expanded(
              child: _KatilimDugmesi(
                etiket: etiket,
                secili: secili == durum,
                onayIkonu: onayIkonu,
                onPressed: onSecildi == null ? null : () => onSecildi(durum),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Düğmelerin iç boşluğu; onay ikonunun sığıp sığmadığı hesabında da
/// kullanılır.
const EdgeInsets _bosluk = EdgeInsets.symmetric(
  horizontal: TayfamSpacing.s4,
  vertical: TayfamSpacing.s8,
);

class _KatilimDugmesi extends StatelessWidget {
  const _KatilimDugmesi({
    required this.etiket,
    required this.secili,
    required this.onayIkonu,
    required this.onPressed,
  });

  final String etiket;
  final bool secili;

  /// Seçiliyken onay ikonu gösterilsin mi (yer varsa).
  final bool onayIkonu;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.renkler;
    const sekil = RoundedRectangleBorder(
      borderRadius: TayfamRadii.dugmeKoseleri,
    );
    return OdakCercevesi(
      koseler: TayfamRadii.dugmeKoseleri,
      child: Semantics(
        selected: secili,
        child: secili
            ? FilledButton(
                onPressed: onPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: r.marka,
                  foregroundColor: r.markaUstu,
                  disabledBackgroundColor: r.marka,
                  disabledForegroundColor: r.markaUstu,
                  minimumSize: const Size.square(TayfamSizes.dokunmaMin),
                  padding: _bosluk,
                  shape: sekil,
                  side: BorderSide.none,
                  textStyle: context.yazi.labelLarge,
                ),
                child: EylemIcerigi(
                  etiket: etiket,
                  ikon: onayIkonu ? Icons.check : null,
                ),
              )
            : OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: r.metin,
                  disabledForegroundColor: r.pasifUstu,
                  minimumSize: const Size.square(TayfamSizes.dokunmaMin),
                  padding: _bosluk,
                  shape: sekil,
                  side: BorderSide(
                    color: r.girisKenari,
                    width: TayfamSizes.vurguKenari,
                  ),
                  textStyle: context.yazi.labelLarge,
                ),
                child: Text(etiket, textAlign: TextAlign.center),
              ),
      ),
    );
  }
}
