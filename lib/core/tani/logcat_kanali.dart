import 'dart:async';

import 'package:flutter/services.dart';

import 'package:tayfam/core/tani/redaksiyon.dart';

/// Uygulamanın kendi sürecinin logcat'i (yalnızca Android; istemci
/// ADR-0039 §3). Kotlin tarafı `MainActivity`'deki `tayfam/tani/logcat`
/// kanalıdır; `logcat --pid=<kendi pid>` dışında bir şey çalıştırmaz ve
/// izin gerektirmez. Her satır kayda girmeden önce [Redaksiyon]'dan geçer.
///
/// iOS'ta ve web'de kanal yoktur: [destekleniyor] `false` olur, logcat
/// sekmesi yalnızca Dart günlüklerini gösterir.
class LogcatKanali {
  LogcatKanali({
    this._kanal = const MethodChannel('tayfam/tani/logcat'),
    this._canli = const EventChannel('tayfam/tani/logcat/canli'),
  });

  final MethodChannel _kanal;
  final EventChannel _canli;

  /// `logcat -d --pid=<pid> -t <adet>` dökümü, redakte. Kanal yoksa
  /// `null`.
  Future<List<String>?> dokum({int adet = 2000}) async {
    try {
      final satirlar = await _kanal.invokeListMethod<String>('dokum', {
        'adet': adet,
      });
      return [for (final s in satirlar ?? const <String>[]) _redakte(s)];
    } on MissingPluginException {
      return null;
    }
  }

  /// Canlı satırlar (`logcat --pid=<pid> -T 1`), redakte. Dinleme
  /// bırakılınca süreç durdurulur.
  Stream<String> canli() => _canli
      .receiveBroadcastStream()
      .where((s) => s is String)
      .map((s) => _redakte(s as String));

  static String _redakte(String satir) => Redaksiyon.metinRedakte(satir);
}
