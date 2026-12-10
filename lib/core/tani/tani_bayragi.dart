/// Tanı araçları derleme bayrağı (istemci ADR-0039).
///
/// Yalnızca Play dahili test derlemesinde
/// `--dart-define=TAYFAM_TANI=true` verilir. Üretim derlemesinde `false`
/// sabitidir: tanı koduna giden her yol `if (taniEtkin)` koşulunun
/// arkasındadır ve derleyici bu dalları (ve yalnızca onlardan ulaşılan
/// sınıfları, metinleri) ağaçtan atar.
const bool taniEtkin = bool.fromEnvironment('TAYFAM_TANI');

/// Tanı kodunun derlemedeki izi. Yalnızca tanı kodundan (dışa aktarılan
/// metnin başlığı) ulaşılır; CI üretim derlemesinin `libapp.so`'sunda bu
/// metnin bulunmadığını, tanı derlemesinde bulunduğunu denetler
/// (ADR-0039 §1).
const String taniIzi = 'tayfam-tani-izi-0039';
