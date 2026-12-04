import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 0.7.0 açılışta çöktü: R8, Google Mobile Ads SDK'sının getirdiği
/// WorkManager'ın Room veritabanı kurucusunu (WorkDatabase_Impl) sildi.
/// Kural ve sürüm derlemesindeki bağlantısı burada sabitlenir; sürüm
/// iş akışı da APK'nın dex'inde kurucuyu ayrıca denetler.
void main() {
  test('proguard-rules.pro RoomDatabase alt sınıflarının kurucusunu tutar', () {
    final kurallar = File('android/app/proguard-rules.pro').readAsStringSync();
    final kural = RegExp(
      r'-keep\s+class\s+\*\s+extends\s+androidx\.room\.RoomDatabase\s*\{\s*<init>\(\);\s*\}',
    );
    expect(kural.hasMatch(kurallar), isTrue);
  });

  test('sürüm derlemesi proguard-rules.pro dosyasını kullanır', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final surum = gradle.substring(gradle.indexOf('release {'));
    expect(surum, contains('"proguard-rules.pro"'));
  });

  test(
    'sürüm iş akışı APK dex\'inde WorkDatabase_Impl kurucusunu denetler',
    () {
      final akis = File('.github/workflows/play-dahili.yml').readAsStringSync();
      expect(akis, contains('Landroidx/work/impl/WorkDatabase_Impl;'));
      expect(akis, contains('dexdump'));
    },
  );
}
