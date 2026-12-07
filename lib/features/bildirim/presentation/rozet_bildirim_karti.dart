import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/core/api/gen/models.dart' hide Material;
import 'package:tayfam/core/bilesenler/bilesenler.dart';
import 'package:tayfam/core/tema/tema.dart';
import 'package:tayfam/features/bildirim/application/bildirim_gruplari.dart';
import 'package:tayfam/features/bildirim/application/bildirim_hedefi.dart';
import 'package:tayfam/features/bildirim/presentation/bildirim_tayfa_etiketi.dart';
import 'package:tayfam/features/tayfa/tayfa.dart';
import 'package:tayfam/l10n/app_localizations.dart';

/// `badge_earned` bildiriminin listedeki rozet kartı (ADR-0033 §3; PS
/// kararı 2026-12-07, `docs/tasarim/34-rozetler` §3).
///
/// Ortak satırın yerine geçer ama onunla aynı davranır: aynı dokunma alanı
/// ([ListeKartiSatiri]), okunmamışsa zemin tint, kalın başlık, sağda nokta
/// ve ekran okuyucuda "Okunmadı"; tayfa adı etiketi ve göreli zaman.
/// İçerik mango zeminli bir iç kartta: büyük madalya ikonu (süs), "Yeni
/// rozet!" başlığı, kişisel ya da tayfa açıklaması ve hedefe göre "Profilinde
/// gör" / "Tayfada gör" eylemi (hedef [bildirimAdresi]'nden; biçimsiz hedefte
/// eylem yazılmaz). Hareket yoktur.
///
/// Rozet **adlandırılmaz** (kesin kural 7): kart yalnızca bildirimin
/// türünden, hedef türünden ve tayfa adından kurulur; sunucu yanıtındaki
/// başka hiçbir alan okunmaz.
class RozetBildirimKarti extends ConsumerWidget {
  const RozetBildirimKarti({
    super.key,
    required this.bildirim,
    required this.simdi,
    this.onTap,
  });

  final Notification bildirim;

  /// Göreli zamanın hesaplandığı an.
  final DateTime simdi;

  /// Dokununca; `null` ise kart dokunulmaz.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = AppLocalizations.of(context);
    final r = context.renkler;
    final yazi = context.yazi;
    final okunmamis = !bildirim.read;
    final tayfaRozeti = bildirim.targetType == NotificationTargetType.tayfa;
    final tayfaId = bildirim.tayfaId;
    final tayfaAdi = tayfaId == null
        ? null
        : ref.watch(tayfaAdiProvider(tayfaId)) ?? m.tayfa_adi_bilinmiyor;
    final eylem = bildirimAdresi(bildirim) == null
        ? null
        : tayfaRozeti
        ? m.rozet_kart_tayfada_gor
        : m.rozet_kart_profilde_gor;

    final kart = DecoratedBox(
      decoration: BoxDecoration(
        color: r.tintMango,
        borderRadius: TayfamRadii.kartKoseleri,
      ),
      child: Padding(
        padding: const EdgeInsets.all(TayfamSpacing.s16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: r.kart,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: TayfamSizes.ikonKutusu,
                  child: Icon(
                    Icons.military_tech_outlined,
                    size: TayfamSizes.ikonKutusuIkonu,
                    color: r.tintMangoUstu,
                  ),
                ),
              ),
            ),
            const SizedBox(width: TayfamSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.rozet_kart_baslik,
                    style: yazi.titleMedium?.copyWith(
                      color: r.metin,
                      fontWeight: okunmamis ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: TayfamSpacing.s4),
                  Text(
                    tayfaRozeti ? m.rozet_bildirim_tayfa : m.rozet_bildirim,
                    style: yazi.bodyMedium?.copyWith(color: r.metin),
                  ),
                  const SizedBox(height: TayfamSpacing.s8),
                  Wrap(
                    spacing: TayfamSpacing.s8,
                    runSpacing: TayfamSpacing.s4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (tayfaAdi != null)
                        BildirimTayfaEtiketi(ad: tayfaAdi, kartZemini: true),
                      Text(
                        bildirimZamani(m, bildirim.createdAt, simdi),
                        style: yazi.labelSmall?.copyWith(
                          color: r.tintMangoUstu,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  if (eylem != null) ...[
                    const SizedBox(height: TayfamSpacing.s8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            eylem,
                            style: yazi.labelLarge?.copyWith(
                              color: r.tintMangoUstu,
                            ),
                          ),
                        ),
                        const SizedBox(width: TayfamSpacing.s4),
                        ExcludeSemantics(
                          child: Icon(
                            Icons.chevron_right,
                            size: TayfamSizes.ikonKucuk,
                            color: r.tintMangoUstu,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final icerik = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: kart),
        const SizedBox(width: TayfamSpacing.s12),
        if (okunmamis)
          Semantics(
            label: m.bildirim_okunmadi,
            child: Padding(
              padding: const EdgeInsets.only(top: TayfamSpacing.s8),
              child: SizedBox.square(
                dimension: TayfamSizes.nokta,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: r.marka,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          )
        else
          const SizedBox(width: TayfamSizes.nokta),
      ],
    );

    return Material(
      type: okunmamis ? MaterialType.canvas : MaterialType.transparency,
      color: okunmamis ? r.okunmamisSatir : null,
      child: ListeKartiSatiri(onTap: onTap, child: icerik),
    );
  }
}
