import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/core/bilesenler/bilesenler.dart';
import 'package:tayfam/core/surum/yeni_surum_karti.dart';
import 'package:tayfam/core/tema/tema.dart';
import 'package:tayfam/features/hesap/data/dis_baglanti.dart';
import 'package:tayfam/features/hesap/presentation/hesap_ortak.dart';
import 'package:tayfam/l10n/app_localizations.dart';

/// Önerilen güncelleme: kapatılabilir "Yeni sürüm" kartı (T-67).
///
/// Mağazada uygulamanınkinden yeni bir sürüm varsa (`client-config`'teki
/// `latest_version`; [yeniSurumKartiProvider]) görünür. Zorunlu güncellemeden
/// ("Güncelleme gerekli" ekranı) ayrıdır: kullanıcıyı durdurmaz. Eylem
/// zorunlu güncelleme ekranı ve etkinlikteki "Uygulamayı güncelle" kartıyla
/// aynıdır: Android'de Google Play, iOS'ta App Store sayfası
/// ([platformMagazaSayfasi]). Mağaza sayfası olmayan derlemede (web
/// geliştirme derlemesi; ADR-0011) yapılacak bir şey olmadığından kart hiç
/// görünmez. "Şimdi değil" kartı o sürüm için kapatır.
class YeniSurumKarti extends ConsumerWidget {
  const YeniSurumKarti({super.key, this.ustBosluk = TayfamSpacing.s16});

  /// Kart görünürken üstündeki boşluk (kart yokken yer kaplamaz).
  final double ustBosluk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surum = ref.watch(yeniSurumKartiProvider).value;
    final magaza = platformMagazaSayfasi();
    if (surum == null || magaza == null) return const SizedBox.shrink();
    final m = AppLocalizations.of(context);
    final r = context.renkler;
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    return Padding(
      padding: EdgeInsets.only(top: ustBosluk),
      child: Semantics(
        container: true,
        child: TayfamKart(
          oneCikan: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  // Süs: anlam başlıktadır.
                  ExcludeSemantics(
                    child: Icon(
                      Icons.system_update_outlined,
                      size: TayfamSizes.ikon,
                      color: r.marka,
                    ),
                  ),
                  const SizedBox(width: TayfamSpacing.s8),
                  Expanded(
                    child: Text(
                      m.hesap_yeni_surum_baslik,
                      style: context.yazi.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TayfamSpacing.s8),
              Text(
                m.hesap_yeni_surum_aciklama(surum.toString()),
                style: context.yazi.bodyMedium?.copyWith(color: r.metinIkincil),
              ),
              const SizedBox(height: TayfamSpacing.s16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: TayfamSpacing.s8,
                runSpacing: TayfamSpacing.s8,
                children: [
                  IkincilEylem(
                    etiket: m.hesap_yeni_surum_simdi_degil,
                    onPressed: () => unawaited(
                      ref.read(yeniSurumKartiProvider.notifier).kapat(),
                    ),
                  ),
                  BirincilEylem(
                    etiket: ios
                        ? m.hesap_yeni_surum_app_store
                        : m.hesap_yeni_surum_magaza,
                    onPressed: () =>
                        unawaited(disBaglantiyiAc(context, ref, magaza)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
