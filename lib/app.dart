import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/core/butunluk/butunluk_kaniti.dart';
import 'package:tayfam/core/ceviri/dil_tercihi.dart';
import 'package:tayfam/core/push/push_kaydi.dart';
import 'package:tayfam/core/push/push_platformu.dart';
import 'package:tayfam/core/tema/tayfam_theme.dart';
import 'package:tayfam/core/tema/tema_tercihi.dart';
import 'package:tayfam/l10n/app_localizations.dart';
import 'package:tayfam/shell/yonlendirici.dart';

/// Uygulamanın kökü.
///
/// Gezinme iskeleti (ADR-0003) `shell/yonlendirici.dart`'tan, tema
/// (ADR-0004) `core/tema/`'dan gelir.
class TayfamApp extends ConsumerWidget {
  const TayfamApp({super.key, this.themeMode, this.locale});

  /// Açık / koyu tema seçimi. Verilmezse kullanıcının profildeki seçimi
  /// ([temaTercihiProvider]; varsayılanı sistemi izlemek) kullanılır;
  /// testler iki temayı da bu alanla dener.
  final ThemeMode? themeMode;

  /// Arayüz dili. Verilmezse kullanıcının profildeki seçimi
  /// ([dilTercihiProvider]); o da "Sistem" ise cihaz dili [dilCoz] ile
  /// çözülür: Türkçe ise Türkçe, diğer her dilde İngilizce (ADR-0035).
  /// Testler iki dili de bu alanla dener.
  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Push (istemci ADR-0019): uygulama açılınca altyapı başlar, kanallar
    // kurulur ve token oturumla eşitlenir. Push'suz derlemede (web, test)
    // hiç kurulmaz.
    if (ref.watch(pushPlatformuProvider).etkin) ref.watch(pushKaydiProvider);
    // Uygulama bütünlüğü (istemci ADR-0023): Play Integrity token
    // sağlayıcısı açılışta hazırlanır; Android dışında bir şey yapmaz.
    ref.watch(butunlukHazirligiProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).uygulama_adi,
      locale: locale ?? ref.watch(dilTercihiProvider).yerelAyar,
      localeListResolutionCallback: (cihaz, _) => dilCoz(cihaz),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: TayfamTheme.acik(),
      darkTheme: TayfamTheme.koyu(),
      themeMode: themeMode ?? ref.watch(temaTercihiProvider).themeMode,
      routerConfig: ref.watch(yonlendiriciProvider),
    );
  }
}
