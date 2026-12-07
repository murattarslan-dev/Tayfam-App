import 'package:flutter/material.dart';

import 'package:tayfam/core/tema/tayfam_colors.dart';
import 'package:tayfam/core/tema/tayfam_radii.dart';
import 'package:tayfam/core/tema/tayfam_sizes.dart';
import 'package:tayfam/core/tema/tayfam_spacing.dart';
import 'package:tayfam/core/tema/tayfam_ilgi_renkleri.dart';
import 'package:tayfam/core/tema/tayfam_typography.dart';

/// Açık ve koyu `ThemeData` (Material 3, ADR-0004).
///
/// `ColorScheme` ve `TextTheme` token'lardan kurulur; [TayfamColors]
/// tema uzantısı olarak eklenir ve `context.renkler` ile okunur. İlgi alanı
/// paleti (etkinlik renkleri dahil, ADR-0038) [TayfamIlgiRenkleri]
/// uzantısındadır (`context.ilgiRenkleri`).
abstract final class TayfamTheme {
  /// Açık tema.
  static ThemeData acik() => _olustur(TayfamColors.acik, Brightness.light);

  /// Koyu tema (ADR-0004 §2).
  static ThemeData koyu() => _olustur(TayfamColors.koyu, Brightness.dark);

  /// Mor marka yüzeyinin (tayfa ana sayfasının üst bölümü, ADR-0004 §2a)
  /// altında geçerli tema: odak çerçevesi iki temada da mango
  /// ([TayfamColors.markaYuzeyOdak]). `MarkaYuzeyi` bileşeni kullanır.
  static ThemeData markaYuzeyi(ThemeData tema) {
    final r = tema.extension<TayfamColors>()!;
    // Mor yüzeyde brand dolgulu çip (oyun) görünmez; koyu temanın ilgi
    // alanı renkleri (mor brand-dark + ink) iki temada da kullanılır
    // (Design: Giriş, "Oyun gecesi" çipi #A98BFF; ADR-0038).
    return _olustur(
      r.markaYuzeyIcin(),
      tema.brightness,
      ilgiRenkleri: TayfamIlgiRenkleri.koyu,
    );
  }

  static ThemeData _olustur(
    TayfamColors r,
    Brightness parlaklik, {
    TayfamIlgiRenkleri? ilgiRenkleri,
  }) {
    final renkSemasi = ColorScheme(
      brightness: parlaklik,
      primary: r.marka,
      onPrimary: r.markaUstu,
      primaryContainer: r.tintMarka,
      onPrimaryContainer: r.tintMarkaUstu,
      secondary: r.teal,
      onSecondary: r.vurguUstu,
      tertiary: r.mango,
      onTertiary: r.vurguUstu,
      tertiaryContainer: r.tintMango,
      onTertiaryContainer: r.tintMangoUstu,
      // Nar zemin ve kenar olarak kullanılır (hata kenarı nar, 3:1). Alan
      // hata metni nar değil, kontrastı sağlayan `hataMetni` tonudur
      // (aşağıda `inputDecorationTheme.errorStyle`; ADR-0004 Notlar,
      // 2026-11-23).
      error: r.nar,
      onError: r.vurguUstu,
      errorContainer: r.nar,
      onErrorContainer: r.vurguUstu,
      surface: r.zemin,
      onSurface: r.metin,
      onSurfaceVariant: r.metinIkincil,
      surfaceContainerLowest: r.kart,
      surfaceContainerLow: r.kart,
      surfaceContainer: r.kart,
      surfaceContainerHigh: r.kart,
      surfaceContainerHighest: r.tintMarka,
      outline: r.girisKenari,
      outlineVariant: r.cizgi,
      inverseSurface: r.metin,
      onInverseSurface: r.zemin,
      shadow: r.golge,
    );
    final metinTemasi = TayfamTypography.metinTemasi(
      metin: r.metin,
      ikincil: r.metinIkincil,
    );
    final dugmeStili = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(
        Size(TayfamSizes.dokunmaMin, TayfamSizes.dokunmaMin),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: TayfamSpacing.s20,
          vertical: TayfamSpacing.s12,
        ),
      ),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: TayfamRadii.dugmeKoseleri),
      ),
      textStyle: WidgetStatePropertyAll(metinTemasi.labelLarge),
      // Odak çerçevesi: 3 px, renk yüzeye göre `odak` (ADR-0004 Notlar,
      // 2026-11-10). Dış boşluklu çerçeveyi ortak bileşenlerde
      // OdakCercevesi çizer; bu, bileşensiz Material düğmeleri içindir.
      side: WidgetStateProperty.resolveWith(
        (durum) => durum.contains(WidgetState.focused)
            ? BorderSide(
                color: r.odak,
                width: TayfamSizes.odakKalinligi,
                strokeAlign: BorderSide.strokeAlignOutside,
              )
            : null,
      ),
    );

    return ThemeData(
      brightness: parlaklik,
      colorScheme: renkSemasi,
      extensions: [
        r,
        ilgiRenkleri ??
            (parlaklik == Brightness.dark
                ? TayfamIlgiRenkleri.koyu
                : TayfamIlgiRenkleri.acik),
      ],
      fontFamily: TayfamTypography.aile,
      textTheme: metinTemasi,
      scaffoldBackgroundColor: r.zemin,
      dividerColor: r.cizgi,
      // Dokunma alanı en az 48 dp (Material varsayılanı korunur).
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      filledButtonTheme: FilledButtonThemeData(style: dugmeStili),
      outlinedButtonTheme: OutlinedButtonThemeData(style: dugmeStili),
      textButtonTheme: TextButtonThemeData(style: dugmeStili),
      // Alan hata metni: nar tonunda, iki temada da ≥4.5:1 (issue #308).
      inputDecorationTheme: InputDecorationThemeData(
        errorStyle: metinTemasi.bodySmall?.copyWith(color: r.hataMetni),
      ),
    );
  }
}
