import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/katalog/katalog.dart';
import 'package:tayfam/core/reklam/reklam_ayarlari.dart';
import 'package:tayfam/core/reklam/reklam_baglami.dart';

import '../katalog/sahte_katalog.dart';

void main() {
  group('reklam birimi (ADR-0037 §6)', () {
    test('tanımlı değilse Google test birimi', () {
      expect(
        reklamBirimi(ReklamYeri.anaSayfa, TargetPlatform.android),
        TestReklamBirimleri.android,
      );
      expect(
        reklamBirimi(ReklamYeri.etkinlikDetayi, TargetPlatform.iOS),
        TestReklamBirimleri.ios,
      );
    });

    test('test birimleri Google yayıncısına ait', () {
      for (final b in [TestReklamBirimleri.android, TestReklamBirimleri.ios]) {
        expect(b, startsWith('ca-app-pub-3940256099942544/'));
      }
    });

    test('reklamın olmadığı platformda birim yok', () {
      for (final p in [
        TargetPlatform.linux,
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.fuchsia,
      ]) {
        expect(reklamBirimi(ReklamYeri.anaSayfa, p), isNull);
      }
    });

    test('tanımlı ve geçerli birim kullanılır; bozuk birimle reklam yok', () {
      const gecerli = 'ca-app-pub-1234567890123456/1234567890';
      expect(reklamBirimiSec(tanimli: gecerli, test: 't'), gecerli);
      expect(reklamBirimiSec(tanimli: '', test: 't'), 't');
      expect(reklamBirimiSec(tanimli: '  ', test: 't'), 't');
      for (final bozuk in [
        'ca-app-pub-123/1',
        'ca-app-pub-1234567890123456~1234567890',
        'https://ornek.test/ca-app-pub-1234567890123456/1234567890',
      ]) {
        expect(reklamBirimiSec(tanimli: bozuk, test: 't'), isNull);
      }
    });
  });

  group('reklam bağlamı yalnızca katalog anahtarları (ADR-0037 §4)', () {
    final katalog = testKatalogu();

    test('tür ve ilgi alanları katalogdaysa gider, sırayla', () {
      expect(
        reklamBaglami(
          katalog: katalog,
          turAnahtari: 'camp',
          ilgiAlanlari: ['nature', 'water'],
        ),
        ['camp', 'nature', 'water'],
      );
    });

    test('kullanıcı metni, konum ve katalog dışı değer gitmez', () {
      final baglam = reklamBaglami(
        katalog: katalog,
        turAnahtari: 'Cumartesi kamp, Belgrad ormanı',
        ilgiAlanlari: [
          'Ali\'nin doğum günü',
          '41.0082,28.9784',
          'kullanici@ornek.test',
          'uydurma_anahtar',
          // Tür anahtarı ilgi alanı yerine gelirse gitmez (yalnızca ilgi
          // alanı listesinden).
          'convoy',
          'automotive',
        ],
      );
      expect(baglam, ['automotive']);
      for (final k in baglam) {
        expect(katalogAnahtariMi(k), isTrue);
      }
    });

    test('genel tür bağlam taşımaz; tekrar yok; en çok 10', () {
      expect(
        reklamBaglami(
          katalog: katalog,
          turAnahtari: 'general',
          ilgiAlanlari: ['general', 'nature', 'nature'],
        ),
        ['nature'],
      );
      final cok = reklamBaglami(
        katalog: katalog,
        turAnahtari: 'hike',
        ilgiAlanlari: [for (final i in katalog.ilgiAlanlari) i.key],
      );
      expect(cok.length, lessThanOrEqualTo(enFazlaReklamAnahtari));
    });

    test('katalog yoksa bağlam boş', () {
      expect(
        reklamBaglami(
          katalog: null,
          turAnahtari: 'camp',
          ilgiAlanlari: ['nature'],
        ),
        isEmpty,
      );
    });
  });
}
