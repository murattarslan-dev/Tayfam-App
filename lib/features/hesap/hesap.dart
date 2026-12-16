/// Hesap özelliğinin dışa açık dosyası (ADR-0002): açılış, güncelleme
/// gerekli, giriş, kayıt sihirbazı, kayıt sonrası hoş geldin, yaş engeli
/// ve yeniden onay ekranları (ADR-0012); önerilen güncelleme için
/// kapatılabilir "Yeni sürüm" kartı (T-67). Yönlendirici hoş geldin ve yaş
/// engeli durumunu, kabuk kayıt sonrası davet işlemini
/// ([KayitDavetNotifier]) buradan alır. Google ve Apple
/// kimlik sağlayıcıları, giriş ucu, hukuki metin sürümleri ve dış bağlantı
/// açıcısı profildeki hesap silme ve hukuki bağlantılar için dışa açıktır
/// (ADR-0018 §2).
library;

export 'package:tayfam/features/hesap/application/hesap_engeli.dart'
    show HesapEngeli, hesapEngeliProvider;
export 'package:tayfam/features/hesap/application/kayit_karsilamasi.dart'
    show
        KayitDavetDurumu,
        KayitDavetNotifier,
        KayitDavetSonucu,
        kayitDavetProvider,
        kayitKarsilamasiProvider;
export 'package:tayfam/features/hesap/data/apple_kimligi.dart'
    show
        AppleGirisHatasi,
        AppleKimligi,
        AppleKimlikSaglayici,
        appleKimlikSaglayiciProvider;
export 'package:tayfam/features/hesap/data/dis_baglanti.dart'
    show
        DisBaglantiAcici,
        appStoreAdresi,
        disBaglantiAciciProvider,
        magazaSayfasi,
        platformMagazaSayfasi,
        playMagazaAdresi;
export 'package:tayfam/features/hesap/data/giris_saglayicisi.dart'
    show
        GirisSaglayicisi,
        GirisSaglayicisiHafizasi,
        girisSaglayicisiHafizasiProvider;
export 'package:tayfam/features/hesap/data/google_kimligi.dart'
    show
        GoogleGirisHatasi,
        GoogleKimligi,
        GoogleKimlikSaglayici,
        googleKimlikSaglayiciProvider;
export 'package:tayfam/features/hesap/data/hesap_deposu.dart'
    show HesapDeposu, hesapDeposuProvider, hesapPlatformuProvider;
export 'package:tayfam/features/hesap/data/hukuki_metinler.dart'
    show HukukiMetin, OnaySurumleri;
export 'package:tayfam/features/hesap/presentation/acilis_ekrani.dart';
export 'package:tayfam/features/hesap/presentation/giris_ekrani.dart';
export 'package:tayfam/features/hesap/presentation/guncelleme_ekrani.dart';
export 'package:tayfam/features/hesap/presentation/hesap_ortak.dart'
    show disBaglantiyiAc, hesapHatasiMetni;
export 'package:tayfam/features/hesap/presentation/kayit_ekrani.dart';
export 'package:tayfam/features/hesap/presentation/kayit_hosgeldin_ekrani.dart';
export 'package:tayfam/features/hesap/presentation/onay_ekrani.dart';
export 'package:tayfam/features/hesap/presentation/yas_engeli_ekrani.dart';
export 'package:tayfam/features/hesap/presentation/yeni_surum_karti.dart';
