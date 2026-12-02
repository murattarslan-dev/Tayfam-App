/// tayfam.app'in iki dili birlikte ilerler (ADR-0036 §6): her Türkçe
/// sayfanın `/en/` altında İngilizcesi vardır (ya da çevirisi olmayan eski
/// yasal sürüm `_redirects` ile Türkçe aslına gider), sayfalar birbirine
/// `hreflang` ve TR | EN bağlantısıyla bağlıdır, yasal metinlerin
/// güncel sürümü çevrilmiştir ve uygulamanın açtığı İngilizce adresler
/// sitede vardır.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/features/hesap/data/hukuki_metinler.dart';

const String _kok = 'site';

/// Sitenin tam adresi; hreflang bağlantıları bununla yazılır (ADR-0036 §2).
const String _site = 'https://tayfam.app';

/// `site/` altındaki sayfa yolları (`/`, `/hesap-silme/`, ...).
List<String> _sayfalar() {
  final sonuc = <String>[];
  for (final dosya in Directory(_kok).listSync(recursive: true)) {
    if (dosya is! File || !dosya.path.endsWith('index.html')) continue;
    final goreli = dosya.path
        .substring(_kok.length)
        .replaceAll(r'\', '/')
        .replaceFirst(RegExp(r'index\.html$'), '');
    sonuc.add(goreli);
  }
  return sonuc..sort();
}

String _oku(String yol) => File('$_kok${yol}index.html').readAsStringSync();

bool _sayfaVar(String yol) => File('$_kok${yol}index.html').existsSync();

/// `_redirects`: kaynak → hedef (sondaki `/` aynen).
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

final RegExp _yasalSurum = RegExp(r'^/yasal/([a-z-]+)/([^/]+)/$');

void main() {
  final sayfalar = _sayfalar();
  final turkce = sayfalar.where((s) => !s.startsWith('/en/')).toList();
  final ingilizce = sayfalar.where((s) => s.startsWith('/en/')).toList();
  final yonlendirmeler = _yonlendirmeler();

  test('sitede iki dilde de sayfa var', () {
    expect(turkce, contains('/'));
    expect(ingilizce, contains('/en/'));
  });

  test('her Türkçe sayfanın İngilizcesi ya da Türkçeye yönlendirmesi var', () {
    for (final tr in turkce) {
      final en = '/en$tr';
      if (_sayfaVar(en)) continue;
      // Çevirisi olmayan yalnızca eski yasal sürüm olabilir; adresi
      // uygulama açabildiği için Türkçe aslına yönlenir (iki biçimde).
      expect(_yasalSurum.hasMatch(tr), isTrue, reason: '$tr için $en yok');
      expect(yonlendirmeler[en], tr, reason: '$en yönlendirmesi');
      expect(
        yonlendirmeler[en.substring(0, en.length - 1)],
        tr,
        reason: '$en (sondaki / olmadan) yönlendirmesi',
      );
    }
  });

  test('her İngilizce sayfanın Türkçesi var; yönlendirme sayfayı '
      'gölgelemiyor', () {
    for (final en in ingilizce) {
      final tr = en.substring('/en'.length);
      expect(_sayfaVar(tr), isTrue, reason: '$en için $tr yok');
      expect(yonlendirmeler.containsKey(en), isFalse, reason: en);
      expect(
        yonlendirmeler.containsKey(en.substring(0, en.length - 1)),
        isFalse,
        reason: en,
      );
    }
  });

  test('eşli sayfalarda lang, hreflang ve TR | EN bağlantısı', () {
    for (final en in ingilizce) {
      final tr = en.substring('/en'.length);
      final trMetin = _oku(tr);
      final enMetin = _oku(en);
      expect(trMetin, contains('<html lang="tr">'), reason: tr);
      expect(enMetin, contains('<html lang="en">'), reason: en);
      for (final (yol, metin) in [(tr, trMetin), (en, enMetin)]) {
        // hreflang tam adresle yazılır (ADR-0036 §2).
        expect(
          metin,
          contains('<link rel="alternate" hreflang="tr" href="$_site$tr">'),
          reason: yol,
        );
        expect(
          metin,
          contains('<link rel="alternate" hreflang="en" href="$_site$en">'),
          reason: yol,
        );
        expect(
          metin,
          contains(
            '<link rel="alternate" hreflang="x-default" href="$_site$tr">',
          ),
          reason: yol,
        );
        expect(metin, contains('<nav class="dil"'), reason: yol);
        expect(metin, contains('<a href="$tr" hreflang="tr"'), reason: yol);
        expect(metin, contains('<a href="$en" hreflang="en"'), reason: yol);
      }
    }
  });

  test('yasal metinlerin güncel sürümü çevrilmiş; kısa adresler eşli', () {
    for (final (trKisa, enKisa) in [
      ('/gizlilik', '/en/privacy'),
      ('/kullanim-kosullari', '/en/terms'),
      ('/kosullar', '/en/terms'),
    ]) {
      final tr = yonlendirmeler[trKisa]!;
      expect(_yasalSurum.hasMatch(tr), isTrue, reason: trKisa);
      expect(yonlendirmeler[enKisa], '/en$tr', reason: enKisa);
      expect(_sayfaVar('/en$tr'), isTrue, reason: '/en$tr');
    }
    expect(yonlendirmeler['/en/account-deletion'], '/en/hesap-silme/');
    expect(yonlendirmeler['/en/child-safety'], '/en/cocuk-guvenligi/');
  });

  test('İngilizce yasal sayfa: çeviri notu, Türkçe aslına bağlantı, '
      'aynı sürüm', () {
    for (final en in ingilizce) {
      final eslesme = _yasalSurum.firstMatch(en.substring('/en'.length));
      if (eslesme == null) continue;
      final metin = _oku(en);
      expect(
        metin,
        contains(
          'This is a translation provided for convenience. The Turkish '
          'version is the legally binding text; in case of conflict, the '
          'Turkish version prevails.',
        ),
        reason: en,
      );
      expect(
        metin,
        contains('<a href="${en.substring('/en'.length)}" hreflang="tr">'),
        reason: en,
      );
      expect(metin, contains('Version: ${eslesme.group(2)}'), reason: en);
      expect(_oku(en.substring('/en'.length)), contains(eslesme.group(2)));
    }
  });

  test('uygulamanın İngilizcede açtığı adresler sitede var', () {
    String yol(Uri adres) => dildekiSiteAdresi(adres, SiteDili.en).path;

    bool ulasir(String p) =>
        yonlendirmeler.containsKey(p) ||
        yonlendirmeler.containsKey('$p/') ||
        _sayfaVar(p.endsWith('/') ? p : '$p/');

    for (final metin in HukukiMetin.values) {
      expect(ulasir(yol(guncelHukukiMetinAdresi(metin))), isTrue);
    }
    // Sitedeki her yasal sürüm için uygulamanın kuracağı İngilizce adres.
    for (final tr in turkce) {
      final eslesme = _yasalSurum.firstMatch(tr);
      if (eslesme == null) continue;
      final metin = HukukiMetin.values.singleWhere(
        (m) => hukukiMetinAdresi(m, 'x')!.pathSegments[1] == eslesme.group(1),
      );
      final adres = hukukiMetinAdresi(metin, eslesme.group(2)!)!;
      expect(ulasir(yol(adres)), isTrue, reason: tr);
    }
    for (final p in ['/hesap-silme/', '/cocuk-guvenligi/']) {
      expect(ulasir(yol(Uri.https('tayfam.app', p))), isTrue, reason: p);
    }
  });
}
