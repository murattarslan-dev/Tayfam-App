import 'package:tayfam/core/katalog/katalog.dart';

/// Bir reklam isteğiyle giden en çok anahtar kelime (etiket) sayısı.
const int enFazlaReklamAnahtari = 10;

/// Reklam bağlamına giren etiket dilleri; sıra: önce Türkçe, sonra İngilizce.
const List<String> reklamEtiketDilleri = ['tr', 'en'];

/// Bir etiketin bağlama girebilmesi için en çok uzunluğu (karakter).
const int _enUzunEtiket = 80;

/// Reklam isteğinin bağlamı (ADR-0037 §4; `tayfam/18-reklam.md`): yalnızca
/// **katalogdaki adlar**: etkinlik türünün ([turAnahtari]) ve tayfanın
/// ilgi alanlarının ([ilgiAlanlari]) katalogdaki `labels` değerleri,
/// Türkçe ve İngilizce (ör. "Klasik otomobil", "Classic cars").
///
/// Bir anahtar ancak [katalog]da gerçekten bir tür ya da ilgi alanı
/// anahtarıysa kullanılır ve giden metin yalnızca o kaydın platform
/// sahibinin yazdığı etiketidir; anahtarın kendisi veya istemciden gelen
/// hiçbir metin (başlık, açıklama, mesaj, tayfa/etkinlik adı, yer adı,
/// konum) reklam ağına ulaşamaz. Katalog henüz yüklenmediyse bağlam boştur
/// (reklam yine bağlamsız istenir). "Genel" tür ve ilgi alanı bağlam
/// taşımadığı için gönderilmez. Sıra: önce tür, sonra ilgi alanları; her
/// kayıtta önce `tr`, sonra `en`; boş, çok uzun ya da satır sonu içeren
/// etiket atlanır; tekrar yok; en çok [enFazlaReklamAnahtari].
List<String> reklamBaglami({
  required Katalog? katalog,
  String? turAnahtari,
  Iterable<String> ilgiAlanlari = const [],
}) {
  if (katalog == null) return const [];
  final turler = {for (final t in katalog.turler) t.key: t.labels};
  final ilgiler = {for (final i in katalog.ilgiAlanlari) i.key: i.labels};
  final sonuc = <String>[];
  void ekle(String anahtar, Map<String, Map<String, String>> gecerli) {
    if (anahtar == genelTurAnahtari) return;
    if (!katalogAnahtariMi(anahtar)) return;
    final etiketler = gecerli[anahtar];
    if (etiketler == null) return;
    for (final dil in reklamEtiketDilleri) {
      if (sonuc.length >= enFazlaReklamAnahtari) return;
      final etiket = etiketler[dil]?.trim();
      if (etiket == null || etiket.isEmpty) continue;
      if (etiket.length > _enUzunEtiket || etiket.contains('\n')) continue;
      if (!sonuc.contains(etiket)) sonuc.add(etiket);
    }
  }

  if (turAnahtari != null) ekle(turAnahtari, turler);
  for (final ilgi in ilgiAlanlari) {
    ekle(ilgi, ilgiler);
  }
  return List.unmodifiable(sonuc);
}
