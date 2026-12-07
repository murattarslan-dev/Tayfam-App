/// tayfam.app/app-ads.txt (ADR-0037): AdMob yetkili satıcı beyanı. Mağaza
/// sayfalarındaki geliştirici sitesi tayfam.app olduğu için AdMob dosyayı
/// kök dizinde arar.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('app-ads.txt yalnızca Tayfam AdMob yayıncı satırını içerir', () {
    final satirlar = File('site/app-ads.txt')
        .readAsLinesSync()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && !s.startsWith('#'))
        .toList();
    expect(satirlar, [
      'google.com, pub-9517799786642441, DIRECT, f08c47fec0942fa0',
    ]);
  });

  test('app-ads.txt düz metin olarak sunulur', () {
    final basliklar = File('site/_headers').readAsStringSync();
    expect(
      basliklar,
      contains('/app-ads.txt\n  Content-Type: text/plain; charset=utf-8'),
    );
  });
}
