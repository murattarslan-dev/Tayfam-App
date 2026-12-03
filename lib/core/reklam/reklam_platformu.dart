import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tayfam/core/reklam/reklam_ayarlari.dart';
import 'package:tayfam/core/reklam/reklam_gorunumu.dart';

/// Reklam ağına giden bir native reklam isteği (ADR-0037 §4).
///
/// Yalnızca yer, katalogdaki adlardan bağlam ([anahtarKelimeler];
/// bkz. `reklamBaglami`) ve görünüm ayarı taşır. Kullanıcı kimliği,
/// kullanıcının yazdığı metin ya da konum hiçbir zaman bu nesneye girmez.
@immutable
final class ReklamIstegi {
  const ReklamIstegi({
    required this.yer,
    required this.anahtarKelimeler,
    required this.gorunum,
  });

  final ReklamYeri yer;

  /// Katalogdaki adlar, `tr` ve `en` (etkinlik türü, tayfa ilgi alanları).
  final List<String> anahtarKelimeler;

  final ReklamGorunumAyari gorunum;

  @override
  bool operator ==(Object other) =>
      other is ReklamIstegi &&
      other.yer == yer &&
      listEquals(other.anahtarKelimeler, anahtarKelimeler) &&
      other.gorunum == gorunum;

  @override
  int get hashCode =>
      Object.hash(yer, Object.hashAll(anahtarKelimeler), gorunum);
}

/// Yüklenmiş bir native reklam. [gorunum] ağaçta en çok bir kez yer alır;
/// [birak] yerel kaynakları serbest bırakır (bir kez çağrılır).
abstract interface class YuklenenReklam {
  /// Reklamın yerel görünümü (platform view). Çevresindeki kart çerçevesini
  /// çağıran çizer.
  Widget gorunum();

  /// Reklamı bırakır.
  void birak();
}

/// Reklam ağının uygulamaya bakan yüzü (ADR-0037 §2). AdMob'a yalnızca
/// `AdMobReklamPlatformu` dokunur; testler ve web geliştirme derlemesi
/// [KapaliReklamPlatformu] ya da sahte bir uygulama kullanır.
abstract interface class ReklamPlatformu {
  /// Bu derlemede reklam var mı. `false` ise kart hiç çizilmez.
  bool get etkin;

  /// SDK'yı (bir kez) başlatır ve istek yapılandırmasını (en yüksek içerik
  /// derecesi T) uygular. Hata fırlatmaz.
  Future<void> baslat();

  /// [istek] için bir native reklam yükler; yüklenemezse `null`. Hata
  /// fırlatmaz, hata ayrıntısını loglamaz.
  Future<YuklenenReklam?> yukle(ReklamIstegi istek);
}

/// Reklamın olmadığı derleme: web geliştirme derlemesi (ADR-0011) ve
/// testlerin varsayılanı. Hiçbir istek yapmaz.
final class KapaliReklamPlatformu implements ReklamPlatformu {
  const KapaliReklamPlatformu();

  @override
  bool get etkin => false;

  @override
  Future<void> baslat() async {}

  @override
  Future<YuklenenReklam?> yukle(ReklamIstegi istek) async => null;
}

/// Uygulamanın reklam platformu. Varsayılanı [KapaliReklamPlatformu]'dur;
/// `main.dart` Android ve iOS'ta AdMob uygulamasıyla değiştirir.
final reklamPlatformuProvider = Provider<ReklamPlatformu>(
  (ref) => const KapaliReklamPlatformu(),
  name: 'reklamPlatformuProvider',
);
