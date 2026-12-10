import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:tayfam/core/tani/pbkdf2.dart';

/// Tanı ekranının parolası (istemci ADR-0039 §2).
///
/// Repo public'tir; kodda parolanın kendisi değil yalnızca
/// PBKDF2-HMAC-SHA256 özeti (100 000 yineleme, 16 bayt tuz, 32 bayt
/// çıktı) bulunur. Parola bir yetki sınırı değildir; tanı ekranını yanlışlıkla
/// ya da meraktan açılmaya karşı kapatır. Ekrandaki veriler zaten
/// redaktedir.
abstract final class TaniParolasi {
  static const int yineleme = 100000;
  static const int uzunluk = 32;
  static const String tuzHex = '4afc88d1b0a911c781a9ef648561e3a2';
  static const String ozetHex =
      '97723ecf69b6c7f54238b3d5fa54343dc76afc14b23f065081a2e11eb83597c1';

  /// [parola]'nın özeti [ozetHex] ile aynı mı. Hesap arayüzü kilitlememek
  /// için ayrı isolate'te yapılır (`compute`, mobilde `Isolate.run`).
  static Future<bool> dogrula(String parola) =>
      compute(dogrulaEszamanli, parola);

  /// Eşzamanlı doğrulama (isolate içinde çalışır; testler için açık).
  @visibleForTesting
  static bool dogrulaEszamanli(String parola) {
    final ozet = pbkdf2HmacSha256(
      parola: utf8.encode(parola),
      tuz: hexCoz(tuzHex),
      yineleme: yineleme,
      uzunluk: uzunluk,
    );
    return sabitZamanliEsit(ozet, hexCoz(ozetHex));
  }
}
