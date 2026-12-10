import 'package:flutter/widgets.dart';

import 'package:tayfam/core/tani/redaksiyon.dart';
import 'package:tayfam/core/tani/tani_kaydi.dart';

/// Tanı derlemesinde Dart günlüklerini tanı kaydına bağlar (istemci
/// ADR-0039 §3). Yalnızca `main`'den `if (taniEtkin)` arkasından çağrılır.
///
/// - `debugPrint` (Flutter ve paketlerin hata ayıklama çıktısı): satır
///   kayda da düşer; önceki davranış korunur.
/// - `FlutterError.onError` (çerçeve hataları) ve
///   `PlatformDispatcher.onError` (yakalanmamış eşzamansız hatalar): hata
///   türü, redakte mesajı ve yığının ilk satırları kayda yazılır; önceki
///   işleyiciler yine çağrılır.
///
/// `developer.log` çağrıları kendi altyapısından (`varsayilanApiGunlugu`,
/// realtime ve medya günlükleri) zaten kayda yazılır.
void taniGunlukleriniBagla() {
  final oncekiPrint = debugPrint;
  debugPrint = (String? mesaj, {int? wrapWidth}) {
    if (mesaj != null) TaniKaydi.gunluk('debugPrint', mesaj);
    oncekiPrint(mesaj, wrapWidth: wrapWidth);
  };

  final oncekiFlutter = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails ayrinti) {
    TaniKaydi.ekle(
      TaniTuru.gunluk,
      'FlutterError',
      Redaksiyon.hataOzeti(ayrinti.exception),
      seviye: TaniSeviyesi.hata,
      ayrinti: _yigin(ayrinti.stack),
    );
    oncekiFlutter?.call(ayrinti);
  };

  final dagitici = WidgetsBinding.instance.platformDispatcher;
  final oncekiPlatform = dagitici.onError;
  dagitici.onError = (Object hata, StackTrace yigin) {
    TaniKaydi.ekle(
      TaniTuru.gunluk,
      'yakalanmamış',
      Redaksiyon.hataOzeti(hata),
      seviye: TaniSeviyesi.hata,
      ayrinti: _yigin(yigin),
    );
    return oncekiPlatform?.call(hata, yigin) ?? false;
  };
}

String? _yigin(StackTrace? yigin) {
  if (yigin == null) return null;
  return yigin.toString().split('\n').take(12).join('\n    ');
}
