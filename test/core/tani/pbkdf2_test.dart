import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:tayfam/core/tani/pbkdf2.dart';
import 'package:tayfam/core/tani/tani_bayragi.dart';
import 'package:tayfam/core/tani/tani_parolasi.dart';

String _hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

String _pbkdf2(String p, String s, int c, int n) => _hex(
  pbkdf2HmacSha256(
    parola: latin1.encode(p),
    tuz: latin1.encode(s),
    yineleme: c,
    uzunluk: n,
  ),
);

void main() {
  group('PBKDF2-HMAC-SHA256 bilinen test vektörleri', () {
    // RFC 7914 §11 (PBKDF2-HMAC-SHA256).
    test('RFC 7914: passwd / salt, c=1, 64 bayt', () {
      expect(
        _pbkdf2('passwd', 'salt', 1, 64),
        '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc'
        '49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783',
      );
    });

    test('RFC 7914: Password / NaCl, c=80000, 64 bayt', () {
      expect(
        _pbkdf2('Password', 'NaCl', 80000, 64),
        '4ddcd8f60b98be21830cee5ef22701f9641a4418d04c0414aeff08876b34ab56'
        'a1d425a1225833549adb841b51c9b3176a272bdebba1d078478f62b397f33c8d',
      );
    });

    // RFC 6070'in girdileri, SHA-256 ile (yaygın kullanılan karşılıklar).
    test('RFC 6070 girdileri (SHA-256)', () {
      expect(
        _pbkdf2('password', 'salt', 1, 32),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
      expect(
        _pbkdf2('password', 'salt', 2, 32),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
      expect(
        _pbkdf2('password', 'salt', 4096, 32),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      );
      expect(
        _pbkdf2(
          'passwordPASSWORDpassword',
          'saltSALTsaltSALTsaltSALTsaltSALTsalt',
          4096,
          40,
        ),
        '348c89dbcbd32b2f32d814b8116e84cf2b17347ebc1800181c4e2a1fb8dd53e1'
        'c635518c7dac47e9',
      );
      expect(
        _pbkdf2('pass\u0000word', 'sa\u0000lt', 4096, 16),
        '89b69d0516f829893c696226650a8687',
      );
    });

    test('geçersiz parametre reddedilir', () {
      expect(
        () => pbkdf2HmacSha256(parola: [1], tuz: [1], yineleme: 0, uzunluk: 32),
        throwsArgumentError,
      );
    });
  });

  test('sabit zamanlı karşılaştırma', () {
    expect(sabitZamanliEsit([1, 2, 3], [1, 2, 3]), isTrue);
    expect(sabitZamanliEsit([1, 2, 3], [1, 2, 4]), isFalse);
    expect(sabitZamanliEsit([1, 2], [1, 2, 3]), isFalse);
  });

  test('parola özeti biçimi: 16 bayt tuz, 32 bayt özet', () {
    expect(hexCoz(TaniParolasi.tuzHex), hasLength(16));
    expect(hexCoz(TaniParolasi.ozetHex), hasLength(32));
    expect(TaniParolasi.yineleme, 100000);
  });

  test('yanlış parola reddedilir', () {
    expect(TaniParolasi.dogrulaEszamanli('yanlış-parola'), isFalse);
  });

  test('bayrak verilmeyen derlemede (üretim, testler) tanı kapalıdır', () {
    expect(taniEtkin, isFalse);
  });
}
