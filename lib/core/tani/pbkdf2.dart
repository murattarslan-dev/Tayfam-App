import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// PBKDF2-HMAC-SHA256 (RFC 8018 §5.2).
///
/// Kendi kriptografisi değildir (CLAUDE.md kesin kural 4): HMAC-SHA256
/// `package:crypto`'nun (Dart ekibi) standart uygulamasıdır; burada
/// yalnızca RFC 8018'deki PBKDF2 tanımı (U1 = PRF(P, S || INT(i)),
/// Uj = PRF(P, Uj-1), T = U1 ^ … ^ Uc) yazılıdır. RFC 7914 §11 ve
/// RFC 6070'in SHA-256 karşılıklarıyla test edilir.
Uint8List pbkdf2HmacSha256({
  required List<int> parola,
  required List<int> tuz,
  required int yineleme,
  required int uzunluk,
}) {
  if (yineleme < 1) throw ArgumentError.value(yineleme, 'yineleme');
  if (uzunluk < 1) throw ArgumentError.value(uzunluk, 'uzunluk');
  const ozetUzunlugu = 32;
  final hmac = Hmac(sha256, parola);
  final blokSayisi = (uzunluk + ozetUzunlugu - 1) ~/ ozetUzunlugu;
  final cikti = Uint8List(blokSayisi * ozetUzunlugu);
  for (var i = 1; i <= blokSayisi; i++) {
    final ilk = hmac.convert([
      ...tuz,
      (i >> 24) & 0xff,
      (i >> 16) & 0xff,
      (i >> 8) & 0xff,
      i & 0xff,
    ]).bytes;
    final blok = Uint8List.fromList(ilk);
    var u = ilk;
    for (var j = 1; j < yineleme; j++) {
      u = hmac.convert(u).bytes;
      for (var k = 0; k < ozetUzunlugu; k++) {
        blok[k] ^= u[k];
      }
    }
    cikti.setRange((i - 1) * ozetUzunlugu, i * ozetUzunlugu, blok);
  }
  return Uint8List.sublistView(cikti, 0, uzunluk);
}

/// [a] ile [b]'yi uzunluk dışında içerikten bağımsız sürede karşılaştırır.
bool sabitZamanliEsit(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var fark = 0;
  for (var i = 0; i < a.length; i++) {
    fark |= a[i] ^ b[i];
  }
  return fark == 0;
}

/// Onaltılık metni baytlara çevirir; geçersizse [FormatException].
Uint8List hexCoz(String hex) {
  if (hex.length.isOdd) throw const FormatException('hex');
  final sonuc = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < sonuc.length; i++) {
    sonuc[i] = int.parse(hex.substring(2 * i, 2 * i + 2), radix: 16);
  }
  return sonuc;
}
