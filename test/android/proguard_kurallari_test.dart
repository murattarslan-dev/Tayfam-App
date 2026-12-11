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

  test('proguard-rules.pro libsignal sınıflarını ve üyelerini tutar', () {
    // 0.8.1: R8 libsignal'in JNI ile adıyla aradığı sınıfları bozunca
    // birebir mesaj paket işlemede "bilinmeyen" hatayla düşüyordu.
    final kurallar = File('android/app/proguard-rules.pro').readAsStringSync();
    expect(
      kurallar,
      contains('-keep class org.signal.libsignal.** { *; }'),
    );
  });

  test('FCM kaydı Firebase Installation ID ile açılır (Android ve iOS)', () {
    // Bayrak yoksa register() eski token akışında kalır, onRegistered hiç
    // gelmez ve sunucuya push kaydı gitmez (0.8.1 tanı derlemesi).
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(
      RegExp(
        r'android:name="firebase_messaging_installation_id_enabled"\s*'
        r'android:value="true"',
      ).hasMatch(manifest),
      isTrue,
    );
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(
      RegExp(
        r'<key>FirebaseMessagingInstallationIdEnabled</key>\s*<true/>',
      ).hasMatch(plist),
      isTrue,
    );
  });
}
