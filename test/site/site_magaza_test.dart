/// tayfam.app'teki mağaza bağlantıları (ADR-0013 Notlar 2026-12-07):
/// ana sayfa ve `/indir/` App Store ve Google Play rozetlerini iki dilde
/// gösterir; uygulama kurulu değilken açılan davet, QR ve referans linkleri
/// `/indir/`'e gider ve token taşıyan fragment hedefe geçmez.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const String _kok = 'site';
const String _appStore = 'https://apps.apple.com/app/id6838638908';
const String _googlePlay =
    'https://play.google.com/store/apps/details?id=com.murattarslan.tayfam';

Map<String, String> _yonlendirmeler() {
  final sonuc = <String, String>{};
  for (final satir in File('$_kok/_redirects').readAsLinesSync()) {
    final s = satir.trim();
    if (s.isEmpty || s.startsWith('#')) continue;
    final parcalar = s.split(RegExp(r'\s+'));
    sonuc[parcalar[0]] = parcalar[1];
  }
  return sonuc;
}

String _oku(String yol) => File('$_kok${yol}index.html').readAsStringSync();

void main() {
  final yonlendirmeler = _yonlendirmeler();

  test('davet ve QR linki /indir/e gider; boş fragment token\'ı düşürür', () {
    for (final kaynak in ['/davet', '/davet/', '/q', '/q/']) {
      expect(yonlendirmeler[kaynak], '/indir/#', reason: kaynak);
    }
    expect(yonlendirmeler['/r/*'], '/indir/');
  });

  test('App Store rozeti iki dilde, Apple\'ın dosyasıyla', () {
    for (final (yol, rozet, alt) in [
      ('/', '/rozet/app-store-tr.svg', "App Store'dan İndirin"),
      ('/indir/', '/rozet/app-store-tr.svg', "App Store'dan İndirin"),
      ('/en/', '/rozet/app-store-en.svg', 'Download on the App Store'),
      ('/en/indir/', '/rozet/app-store-en.svg', 'Download on the App Store'),
    ]) {
      final metin = _oku(yol);
      expect(
        metin,
        contains(
          '<a class="magaza" href="$_appStore"><img src="$rozet" '
          'alt="$alt"',
        ),
        reason: yol,
      );
      expect(File('$_kok$rozet').existsSync(), isTrue, reason: rozet);
    }
  });

  test('Google Play rozeti iki dilde, doğru adresle, App Store\'dan sonra', () {
    for (final (yol, rozet, alt) in [
      ('/', '/rozet/google-play-tr.png', "Google Play'den alın"),
      ('/indir/', '/rozet/google-play-tr.png', "Google Play'den alın"),
      ('/en/', '/rozet/google-play-en.png', 'Get it on Google Play'),
      ('/en/indir/', '/rozet/google-play-en.png', 'Get it on Google Play'),
    ]) {
      final metin = _oku(yol);
      const play = '<a class="magaza" href="$_googlePlay"><img ';
      expect(metin, contains(play), reason: yol);
      expect(metin, contains('src="$rozet" alt="$alt"'), reason: yol);
      // Apple: birden çok mağaza rozetinde App Store önce gelir.
      expect(
        metin.indexOf(_appStore) < metin.indexOf(play),
        isTrue,
        reason: yol,
      );
      expect(metin, isNot(contains('yakında')), reason: yol);
      expect(metin, isNot(contains('Coming soon')), reason: yol);
      expect(File('$_kok$rozet').existsSync(), isTrue, reason: rozet);
    }
  });

  test('sitedeki her Play bağlantısı uygulamanın mağaza sayfası', () {
    final adres = RegExp(r'https://play\.google\.com/[^"\s]*');
    for (final dosya in Directory(_kok).listSync(recursive: true)) {
      if (dosya is! File) continue;
      if (!RegExp(r'(\.html|_redirects)$').hasMatch(dosya.path)) continue;
      for (final m in adres.allMatches(dosya.readAsStringSync())) {
        expect(m.group(0), _googlePlay, reason: dosya.path);
      }
    }
  });
}
