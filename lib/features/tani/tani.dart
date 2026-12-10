/// Tanı araçları özelliğinin dışa açık dosyası (istemci ADR-0039).
///
/// Yalnızca Play dahili test derlemesinde (`--dart-define=TAYFAM_TANI=true`)
/// erişilir: profil başlığı [TaniTetikleyici] ile yalnızca
/// `if (taniEtkin)` arkasında sarılır, üretim derlemesinde bu özelliğin
/// hiçbir kodu bulunmaz.
library;

export 'package:tayfam/features/tani/presentation/tani_ekrani.dart'
    show TaniEkrani;
export 'package:tayfam/features/tani/presentation/tani_tetikleyici.dart'
    show TaniTetikleyici, taniAc;
