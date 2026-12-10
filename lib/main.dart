import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/app.dart';
import 'package:tayfam/core/cihaz/gecici_dosyalar.dart';
import 'package:tayfam/core/push/firebase_push_platformu.dart';
import 'package:tayfam/core/push/push_platformu.dart';
import 'package:tayfam/core/reklam/admob_reklam_platformu.dart';
import 'package:tayfam/core/reklam/reklam_karti.dart';
import 'package:tayfam/core/reklam/reklam_platformu.dart';
import 'package:tayfam/core/tani/dart_gunlukleri.dart';
import 'package:tayfam/core/tani/tani_bayragi.dart';
import 'package:tayfam/shell/kayitlar.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Tanı derlemesi (istemci ADR-0039): Dart günlükleri ve yakalanmamış
  // hatalar bellekteki tanı kaydına da düşer. Üretimde bu dal yoktur.
  if (taniEtkin) taniGunlukleriniBagla();
  // Önceki oturumdan kalmış paylaşım dosyaları (ADR-0022).
  unawaited(artikGeciciDosyalariTemizle());
  // Native reklamlar yalnızca mobilde (ADR-0037; ADR-0011): web geliştirme
  // derlemesinde reklam SDK'sı hiç başlatılmaz, kart çizilmez.
  final ReklamPlatformu reklam = kIsWeb
      ? const KapaliReklamPlatformu()
      : AdMobReklamPlatformu();
  reklamlariBaslat(reklam);
  runApp(
    ProviderScope(
      overrides: [
        ...kayitOverridelari,
        // Push yalnızca mobilde (istemci ADR-0019; ADR-0011): web
        // geliştirme derlemesinde Firebase başlatılmaz.
        if (!kIsWeb)
          pushPlatformuProvider.overrideWithValue(FirebasePushPlatformu()),
        reklamPlatformuProvider.overrideWithValue(reklam),
      ],
      child: const TayfamApp(),
    ),
  );
}
