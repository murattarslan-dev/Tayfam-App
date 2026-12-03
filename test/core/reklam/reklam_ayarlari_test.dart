import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/api/gen/models.dart';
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

  group('reklam bağlamı yalnızca katalogdaki adlar (ADR-0037 §4)', () {
    final katalog = testKatalogu();

    /// Katalogdaki bütün tür ve ilgi alanı etiketleri (tr + en).
    final katalogEtiketleri = {
      for (final t in katalog.turler) ...t.labels.values,
      for (final i in katalog.ilgiAlanlari) ...i.labels.values,
    };

    test('tür ve ilgi alanlarının adları gider, sırayla; anahtar gitmez', () {
      final baglam = reklamBaglami(
        katalog: katalog,
        turAnahtari: 'camp',
        ilgiAlanlari: ['nature', 'water'],
      );
      expect(baglam, ['Kamp', 'Doğa', 'Su']);
      for (final anahtar in ['camp', 'nature', 'water']) {
        expect(baglam, isNot(contains(anahtar)));
      }
    });

    test('tr ve en etiketleri birlikte gider', () {
      final json = testKataloguJson();
      final ilgiler = (json['interests']! as List).cast<Map<String, Object?>>();
      ilgiler.add({
        ...ilgiler.firstWhere((i) => i['key'] == 'automotive'),
        'key': 'classic_cars',
        'labels': {'tr': 'Klasik otomobil', 'en': 'Classic cars'},
      });
      final k = Katalog(Catalog.fromJson(json));
      expect(
        reklamBaglami(
          katalog: k,
          turAnahtari: 'convoy',
          ilgiAlanlari: ['classic_cars'],
        ),
        ['Konvoy', 'Convoy', 'Klasik otomobil', 'Classic cars'],
      );
    });

    test('kullanıcı metni, konum ve katalog dışı değer gitmez', () {
      const girdiler = [
        'Ali\'nin doğum günü',
        '41.0082,28.9784',
        'kullanici@ornek.test',
        'uydurma_anahtar',
        // Tür anahtarı ilgi alanı yerine gelirse gitmez (yalnızca ilgi
        // alanı listesinden).
        'convoy',
        'automotive',
      ];
      final baglam = reklamBaglami(
        katalog: katalog,
        turAnahtari: 'Cumartesi kamp, Belgrad ormanı',
        ilgiAlanlari: girdiler,
      );
      expect(baglam, ['Otomobil ve motor', 'Cars and motorbikes']);
      for (final e in baglam) {
        expect(katalogEtiketleri, contains(e));
        expect(girdiler, isNot(contains(e)));
      }
    });

    test('genel ad gitmez; tekrar yok; en çok 10', () {
      expect(
        reklamBaglami(
          katalog: katalog,
          turAnahtari: 'general',
          ilgiAlanlari: ['general', 'nature', 'nature'],
        ),
        ['Doğa'],
      );
      // Aynı ad iki dilde ya da iki kayıtta aynıysa bir kez gider.
      final json = testKataloguJson();
      final ilgiler = (json['interests']! as List).cast<Map<String, Object?>>();
      ilgiler.firstWhere((i) => i['key'] == 'water')['labels'] = {
        'tr': 'Doğa',
        'en': 'Doğa',
      };
      expect(
        reklamBaglami(
          katalog: Katalog(Catalog.fromJson(json)),
          ilgiAlanlari: ['nature', 'water'],
        ),
        ['Doğa'],
      );
      final buyuk = testKataloguJson();
      final buyukIlgiler = (buyuk['interests']! as List)
          .cast<Map<String, Object?>>();
      final ornek = buyukIlgiler.firstWhere((i) => i['key'] == 'nature');
      for (var n = 0; n < 8; n++) {
        buyukIlgiler.add({
          ...ornek,
          'key': 'ilgi_$n',
          'labels': {'tr': 'İlgi $n', 'en': 'Interest $n'},
        });
      }
      final cok = reklamBaglami(
        katalog: Katalog(Catalog.fromJson(buyuk)),
        turAnahtari: 'convoy',
        ilgiAlanlari: [for (var n = 0; n < 8; n++) 'ilgi_$n'],
      );
      expect(cok, hasLength(enFazlaReklamAnahtari));
      expect(cok.take(2), ['Konvoy', 'Convoy']);
      expect(cok.toSet(), hasLength(cok.length));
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
