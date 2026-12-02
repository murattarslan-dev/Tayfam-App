import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/ceviri/dil_tercihi.dart';
import 'package:tayfam/l10n/app_localizations.dart';

void main() {
  group('dilCoz (ADR-0035 §1)', () {
    test('Türkçe cihaz: Türkçe; bölge ve yazı yok sayılır', () {
      expect(dilCoz(const [Locale('tr', 'TR')]), const Locale('tr'));
      expect(dilCoz(const [Locale('tr', 'CY')]), const Locale('tr'));
      expect(
        dilCoz(const [
          Locale.fromSubtags(languageCode: 'tr', scriptCode: 'Latn'),
        ]),
        const Locale('tr'),
      );
    });

    test('İngilizce ve diğer her dil: İngilizce', () {
      expect(dilCoz(const [Locale('en', 'US')]), const Locale('en'));
      expect(dilCoz(const [Locale('de', 'DE')]), const Locale('en'));
      expect(dilCoz(const [Locale('ar')]), const Locale('en'));
      expect(dilCoz(const []), const Locale('en'));
      expect(dilCoz(null), const Locale('en'));
    });

    test('tercih listesinde ilk desteklenen dil seçilir', () {
      expect(
        dilCoz(const [Locale('de'), Locale('tr', 'TR'), Locale('en')]),
        const Locale('tr'),
      );
      expect(
        dilCoz(const [Locale('fr'), Locale('en'), Locale('tr')]),
        const Locale('en'),
      );
    });

    test('etkinDil: seçim cihaz dilinin önüne geçer', () {
      const cihaz = [Locale('tr', 'TR')];
      expect(etkinDil(DilTercihi.sistem, cihaz), const Locale('tr'));
      expect(etkinDil(DilTercihi.en, cihaz), const Locale('en'));
      expect(etkinDil(DilTercihi.tr, const [Locale('ja')]), const Locale('tr'));
    });

    test('desteklenen diller gen_l10n çıktısıyla aynı', () {
      expect(
        AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet(),
        desteklenenDiller.map((l) => l.languageCode).toSet(),
      );
    });

    test('Android locales_config.xml aynı dilleri listeler', () {
      final xml = File('android/app/src/main/res/xml/locales_config.xml')
          .readAsStringSync();
      for (final dil in desteklenenDiller) {
        expect(xml, contains('android:name="${dil.languageCode}"'));
      }
    });

    test('iOS CFBundleLocalizations aynı dilleri listeler', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<key>CFBundleLocalizations</key>'));
      for (final dil in desteklenenDiller) {
        expect(plist, contains('<string>${dil.languageCode}</string>'));
      }
    });
  });

  group('DilTercihi kaydı', () {
    test('coz: bilinmeyen ya da boş kayıt sistem', () {
      expect(DilTercihi.coz('en'), DilTercihi.en);
      expect(DilTercihi.coz('tr'), DilTercihi.tr);
      expect(DilTercihi.coz('sistem'), DilTercihi.sistem);
      expect(DilTercihi.coz('de'), DilTercihi.sistem);
      expect(DilTercihi.coz(null), DilTercihi.sistem);
    });

    ProviderContainer kap(DilTercihiDeposu depo) {
      final c = ProviderContainer(
        overrides: [dilTercihiDeposuProvider.overrideWithValue(depo)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('kayıtlı seçim açılışta okunur', () async {
      final c = kap(BellekDilTercihiDeposu('en'));
      expect(c.read(dilTercihiProvider), DilTercihi.sistem);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(dilTercihiProvider), DilTercihi.en);
    });

    test('seçim kalıcı depoya yazılır ve yeni açılışta geri gelir', () async {
      final depo = BellekDilTercihiDeposu();
      final c = kap(depo);
      await c.read(dilTercihiProvider.notifier).sec(DilTercihi.tr);
      expect(depo.kayit, 'tr');

      final yeni = kap(depo);
      yeni.read(dilTercihiProvider);
      await Future<void>.delayed(Duration.zero);
      expect(yeni.read(dilTercihiProvider), DilTercihi.tr);
    });

    test('okuma sürerken yapılan seçim kaydı ezmez', () async {
      final c = kap(BellekDilTercihiDeposu('en'));
      c.read(dilTercihiProvider);
      await c.read(dilTercihiProvider.notifier).sec(DilTercihi.tr);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(dilTercihiProvider), DilTercihi.tr);
    });

    test('depo hata verirse seçim bellekte geçerli kalır', () async {
      final c = kap(_BozukDepo());
      await c.read(dilTercihiProvider.notifier).sec(DilTercihi.en);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(dilTercihiProvider), DilTercihi.en);
    });
  });
}

final class _BozukDepo implements DilTercihiDeposu {
  @override
  Future<String?> oku() async => throw Exception('okunamadı');

  @override
  Future<void> yaz(String deger) async => throw Exception('yazılamadı');
}
