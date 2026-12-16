import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:tayfam/core/guvenli_depo/guvenli_okuma.dart';
import 'package:tayfam/core/surum/guncelleme.dart';
import 'package:tayfam/core/surum/surum.dart';

/// "Yeni sürüm" kartının kapatıldığı sürümün tek kalıcı yeri (T-67).
///
/// Yalnızca bir sürüm numarası (`0.9.0`) tutulur: mağazadaki sürüm herkese
/// aynıdır, kim olduğun ya da ne yaptığın hakkında bilgi taşımaz; içerik
/// değildir. ADR-0006'nın "kullanıcı ayarları" istisnasıdır (tema, dil ve
/// bildirim izni kartı bayrağı gibi; ADR-0016, ADR-0019 §3). Cihaza aittir:
/// oturum kapanınca silinmez. Mağazaya daha yeni bir sürüm gelince kart
/// yeniden görünür.
abstract interface class YeniSurumKartiDeposu {
  /// Kartın kapatıldığı sürümü okur; yoksa `null`.
  Future<String?> oku();

  /// Kartın [surum] için kapatıldığını yazar (öncekinin yerine).
  Future<void> yaz(String surum);
}

/// Mobil: Android Keystore / iOS Keychain (`flutter_secure_storage`).
/// Çözülemeyen kayıt okunurken silinir ve yok sayılır ([guvenliOku]).
///
/// iOS'ta token kaydıyla aynı erişim sınıfı (`first_unlock_this_device`):
/// yedeğe ve başka cihaza geçmez.
final class GuvenliYeniSurumKartiDeposu implements YeniSurumKartiDeposu {
  GuvenliYeniSurumKartiDeposu([FlutterSecureStorage? depo])
    : _depo =
          depo ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _depo;

  static const String _anahtar = 'tayfam.cihaz.yeni_surum_karti_kapatildi';

  @override
  Future<String?> oku() => guvenliOku(_depo, _anahtar);

  @override
  Future<void> yaz(String surum) => _depo.write(key: _anahtar, value: surum);
}

/// Web geliştirme derlemesi ve testler: yalnızca bellek; tarayıcı deposuna
/// hiçbir şey yazılmaz (ADR-0011).
final class BellekYeniSurumKartiDeposu implements YeniSurumKartiDeposu {
  BellekYeniSurumKartiDeposu([this._kayit]);

  String? _kayit;

  /// Testlerde kaydı görmek için.
  String? get kayit => _kayit;

  @override
  Future<String?> oku() async => _kayit;

  @override
  Future<void> yaz(String surum) async {
    _kayit = surum;
  }
}

/// Platforma göre depo: web'de bellek, mobilde güvenli depo.
final yeniSurumKartiDeposuProvider = Provider<YeniSurumKartiDeposu>(
  (ref) =>
      kIsWeb ? BellekYeniSurumKartiDeposu() : GuvenliYeniSurumKartiDeposu(),
  name: 'yeniSurumKartiDeposuProvider',
);

/// "Yeni sürüm" kartında gösterilecek sürüm (T-67); kart yoksa `null`.
///
/// Açılıştaki sürüm denetimi ([surumDenetimiProvider]) mağazada daha yeni
/// bir sürüm bildirdiyse ve kart o sürüm için kapatılmadıysa o sürümdür.
/// Depo okunamazsa kart gösterilir; kapatma yazılamazsa kart yalnızca bu
/// süreçte kapalı kalır. Uygulama süreci boyunca yaşar (kalıcı).
class YeniSurumKartiNotifier extends AsyncNotifier<Surum?> {
  YeniSurumKartiDeposu get _depo => ref.read(yeniSurumKartiDeposuProvider);

  @override
  Future<Surum?> build() async {
    final denetim = await ref.watch(surumDenetimiProvider.future);
    final yeni = denetim.yeniSurum;
    if (yeni == null) return null;
    final String? kapatilan;
    try {
      kapatilan = await _depo.oku();
    } on PlatformException {
      return yeni;
    }
    if (kapatilan != null && Surum.coz(kapatilan) == yeni) return null;
    return yeni;
  }

  /// Kartı bu sürüm için kapatır; mağazaya daha yeni sürüm gelene kadar
  /// görünmez.
  Future<void> kapat() async {
    final yeni = state.value;
    if (yeni == null) return;
    state = const AsyncData(null);
    try {
      await _depo.yaz(yeni.toString());
    } on PlatformException {
      // Yazılamadı: kart bu süreçte kapalı kalır, sonraki açılışta döner.
    }
  }
}

/// Uygulama boyunca yaşayan "Yeni sürüm" kartı durumu (kalıcı).
final yeniSurumKartiProvider =
    AsyncNotifierProvider<YeniSurumKartiNotifier, Surum?>(
      YeniSurumKartiNotifier.new,
      name: 'yeniSurumKartiProvider',
    );
