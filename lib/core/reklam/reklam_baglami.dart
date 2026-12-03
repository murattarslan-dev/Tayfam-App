import 'package:tayfam/core/katalog/katalog.dart';

/// Bir reklam isteğiyle giden en çok bağlam anahtarı.
const int enFazlaReklamAnahtari = 10;

/// Reklam isteğinin bağlamı (ADR-0037 §4; `tayfam/18-reklam.md`): yalnızca
/// **katalog anahtarları**: etkinlik türünün anahtarı ([turAnahtari]) ve
/// tayfanın ilgi alanlarının anahtarları ([ilgiAlanlari]).
///
/// Bir değer ancak [katalog]da gerçekten bir tür ya da ilgi alanı
/// anahtarıysa gider; böylece kullanıcının yazdığı hiçbir metin (başlık,
/// açıklama, mesaj, yer adı, konum) reklam ağına ulaşamaz. Katalog henüz
/// yüklenmediyse bağlam boştur (reklam yine bağlamsız istenir). "Genel"
/// tür bağlam taşımadığı için gönderilmez. Sıra: önce tür, sonra ilgi
/// alanları; tekrar yok; en çok [enFazlaReklamAnahtari].
List<String> reklamBaglami({
  required Katalog? katalog,
  String? turAnahtari,
  Iterable<String> ilgiAlanlari = const [],
}) {
  if (katalog == null) return const [];
  final turler = {for (final t in katalog.turler) t.key};
  final ilgiler = {for (final i in katalog.ilgiAlanlari) i.key};
  final sonuc = <String>[];
  void ekle(String anahtar, Set<String> gecerli) {
    if (sonuc.length >= enFazlaReklamAnahtari) return;
    if (anahtar == genelTurAnahtari) return;
    if (!katalogAnahtariMi(anahtar) || !gecerli.contains(anahtar)) return;
    if (!sonuc.contains(anahtar)) sonuc.add(anahtar);
  }

  if (turAnahtari != null) ekle(turAnahtari, turler);
  for (final ilgi in ilgiAlanlari) {
    ekle(ilgi, ilgiler);
  }
  return List.unmodifiable(sonuc);
}
