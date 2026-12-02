import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:tayfam/core/guvenli_depo/guvenli_okuma.dart';

/// Arayüzün desteklediği diller (ADR-0035): Türkçe ve İngilizce.
const List<Locale> desteklenenDiller = [Locale('tr'), Locale('en')];

/// Cihaz dili desteklenmiyorsa kullanılan dil (ADR-0035).
const Locale varsayilanDil = Locale('en');

/// Kullanıcının dil seçimi (ADR-0035): cihaz dilini izle, Türkçe ya da
/// English.
enum DilTercihi {
  /// Cihazın dil ayarını izler (varsayılan).
  sistem('sistem', null),

  /// Her zaman Türkçe.
  tr('tr', Locale('tr')),

  /// Her zaman İngilizce.
  en('en', Locale('en'));

  const DilTercihi(this.kayit, this.yerelAyar);

  /// Depoya yazılan değer.
  final String kayit;

  /// `MaterialApp.locale` karşılığı; [sistem] için `null` (cihaz dili
  /// [dilCoz] ile çözülür).
  final Locale? yerelAyar;

  /// Depodaki [metin]'i okur; yoksa ya da tanınmıyorsa [sistem].
  static DilTercihi coz(String? metin) {
    for (final tercih in values) {
      if (tercih.kayit == metin) return tercih;
    }
    return sistem;
  }
}

/// Cihazın tercih ettiği dillerden ([cihaz], öncelik sırasıyla) arayüz
/// dilini seçer (ADR-0035 §1): listedeki ilk Türkçe ya da İngilizce dil;
/// hiçbiri yoksa [varsayilanDil]. Bölge (`tr_TR`, `en_GB`) ve yazı
/// (`Latn`) yok sayılır. Android ve iOS da yerel kaynakları (push
/// metinleri) aynı biçimde, tercih listesinde ilk desteklenen dille seçer.
Locale dilCoz(Iterable<Locale>? cihaz) {
  for (final yerel in cihaz ?? const <Locale>[]) {
    for (final dil in desteklenenDiller) {
      if (yerel.languageCode == dil.languageCode) return dil;
    }
  }
  return varsayilanDil;
}

/// Seçime ve cihaz dillerine göre etkin arayüz dili.
Locale etkinDil(DilTercihi tercih, Iterable<Locale>? cihaz) =>
    tercih.yerelAyar ?? dilCoz(cihaz);

/// Dil seçiminin tek kalıcı yeri.
///
/// Yalnızca üç değerden biri tutulur; ADR-0006'nın "kullanıcı ayarları"
/// istisnasıdır. Seçim cihaza aittir: kişisel veri değildir, sunucuya
/// gönderilmez, oturum kapanınca silinmez.
abstract interface class DilTercihiDeposu {
  /// Kayıtlı değeri okur; yoksa `null`.
  Future<String?> oku();

  /// Değeri yazar (öncekinin yerine).
  Future<void> yaz(String deger);
}

/// Mobil: Android Keystore / iOS Keychain (`flutter_secure_storage`).
/// Çözülemeyen kayıt okunurken silinir ve yok sayılır ([guvenliOku]).
///
/// iOS'ta öteki kayıtlarla aynı erişim sınıfı (`first_unlock_this_device`):
/// yedeğe ve başka cihaza geçmez.
final class GuvenliDilTercihiDeposu implements DilTercihiDeposu {
  GuvenliDilTercihiDeposu([FlutterSecureStorage? depo])
    : _depo =
          depo ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _depo;

  static const String _anahtar = 'tayfam.dil';

  @override
  Future<String?> oku() => guvenliOku(_depo, _anahtar);

  @override
  Future<void> yaz(String deger) => _depo.write(key: _anahtar, value: deger);
}

/// Web geliştirme derlemesi ve testler: yalnızca bellek; tarayıcı deposuna
/// hiçbir şey yazılmaz (ADR-0011).
final class BellekDilTercihiDeposu implements DilTercihiDeposu {
  BellekDilTercihiDeposu([this._kayit]);

  String? _kayit;

  /// Testlerde kaydı görmek için.
  String? get kayit => _kayit;

  @override
  Future<String?> oku() async => _kayit;

  @override
  Future<void> yaz(String deger) async {
    _kayit = deger;
  }
}

/// Platforma göre depo: web'de bellek, mobilde güvenli depo.
final dilTercihiDeposuProvider = Provider<DilTercihiDeposu>(
  (ref) => kIsWeb ? BellekDilTercihiDeposu() : GuvenliDilTercihiDeposu(),
  name: 'dilTercihiDeposuProvider',
);

/// Uygulamanın dil seçimi.
///
/// İlk değer [DilTercihi.sistem]'dir; depodaki kayıt okununca ona geçer.
/// Depo okunamazsa ya da yazılamazsa seçim bu çalışmada bellekte geçerli
/// kalır; hata gösterilmez (dil içerik değildir).
class DilTercihiNotifier extends Notifier<DilTercihi> {
  bool _secildi = false;

  @override
  DilTercihi build() {
    unawaited(_yukle(ref.watch(dilTercihiDeposuProvider)));
    return DilTercihi.sistem;
  }

  Future<void> _yukle(DilTercihiDeposu depo) async {
    DilTercihi kayitli;
    try {
      kayitli = DilTercihi.coz(await depo.oku());
    } on Exception {
      return;
    }
    // Okuma sürerken kullanıcı seçtiyse onun seçimi daha yenidir.
    if (ref.mounted && !_secildi) state = kayitli;
  }

  /// Dili [tercih] yapar ve kaydeder.
  Future<void> sec(DilTercihi tercih) async {
    _secildi = true;
    state = tercih;
    try {
      await ref.read(dilTercihiDeposuProvider).yaz(tercih.kayit);
    } on Exception {
      // Bu çalışmada bellekteki seçim geçerli kalır.
    }
  }
}

/// Uygulama boyunca yaşayan dil seçimi (kalıcı; ADR-0001 kural 4).
final dilTercihiProvider = NotifierProvider<DilTercihiNotifier, DilTercihi>(
  DilTercihiNotifier.new,
  name: 'dilTercihiProvider',
);
