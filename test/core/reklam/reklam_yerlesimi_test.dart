import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Yerleşim kuralı (ADR-0037 §5; `tayfam/18-reklam.md`): reklam kartı
/// yalnızca tayfa ana sayfasında ve etkinlik detayında, her birinde tek
/// kez kullanılır. Sohbet, birebir mesaj, kayıt/giriş, ayarlar, yasal
/// ekranlar ve hesap silmede reklam yoktur; reklam koduna bu özellikler
/// hiç dokunmaz.
void main() {
  final kaynaklar = {
    for (final f in Directory('lib').listSync(recursive: true))
      if (f is File &&
          f.path.endsWith('.dart') &&
          !f.path.contains('/l10n/') &&
          !f.path.replaceAll(r'\', '/').startsWith('lib/core/reklam/'))
        f.path.replaceAll(r'\', '/'): f.readAsStringSync(),
  };

  test('ReklamKarti yalnızca iki ekranda, her birinde bir kez', () {
    final kullanimlar = <String, int>{
      for (final MapEntry(key: yol, value: kaynak) in kaynaklar.entries)
        if (RegExp(r'ReklamKarti\(').allMatches(kaynak).length case final n
            when n > 0)
          yol: n,
    };
    expect(kullanimlar, {
      'lib/features/tayfa/presentation/tayfa_ana_sayfa.dart': 1,
      'lib/features/etkinlik/presentation/etkinlik_detay_ekrani.dart': 1,
    });
  });

  test('reklamsız alanlar reklam koduna dokunmaz', () {
    const reklamsiz = [
      'lib/core/sohbet/',
      'lib/core/e2e/',
      'lib/features/sohbet/',
      'lib/features/birebir/',
      'lib/features/hesap/',
      'lib/features/profil/',
      'lib/features/hosgeldin/',
      'lib/features/cihazlar/',
      'lib/features/bildirim/',
    ];
    for (final MapEntry(key: yol, value: kaynak) in kaynaklar.entries) {
      if (!reklamsiz.any(yol.startsWith)) continue;
      expect(
        kaynak.contains('core/reklam/'),
        isFalse,
        reason: '$yol reklam kodu içermemeli',
      );
    }
  });

  test('AdMob SDK yalnızca reklam platformunda ve main.dart\'ta', () {
    final sdk = [
      for (final MapEntry(key: yol, value: kaynak) in kaynaklar.entries)
        if (kaynak.contains('package:google_mobile_ads/') ||
            kaynak.contains('admob_reklam_platformu.dart'))
          yol,
    ];
    expect(sdk, ['lib/main.dart']);
  });
}
