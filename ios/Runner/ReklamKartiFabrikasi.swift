import CoreText
import Flutter
import GoogleMobileAds
import UIKit
import google_mobile_ads

/// Native reklam kartının içi (istemci ADR-0037 §3); Android'deki
/// `ReklamKartiFabrikasi.kt` ile aynı düzen. Flutter'daki `TayfamKart`
/// çerçevesinin içinde, yukarıdan aşağıya:
///
/// 1. görünür "Reklam" / "Ad" etiketi (tıklanmaz; AdChoices'ı SDK sağ üstte
///    çizer),
/// 2. 16:9 görsel/video (MediaView; artan yükseklik buraya gider),
/// 3. ikon + başlık (en çok 2 satır) + reklamveren (1 satır),
/// 4. gövde (en çok 2 satır),
/// 5. eylem düğmesi.
///
/// Renk, punto ve ölçülerin hepsi Dart'tan `customOptions` ile gelir
/// (`ReklamGorunumAyari.platformVerisi`). Yalnızca reklam öğeleri
/// NativeAdView'a kaydedilir; tıklamayı SDK yönetir (öğelerde kullanıcı
/// etkileşimi kapalı). Reklamın içeriği loglanmaz.
final class ReklamKartiFabrikasi: NSObject, FLTNativeAdFactory {
  /// Dart'taki fabrika kimliği (`reklamFabrikasiKimligi`).
  static let kimlik = "tayfamReklamKarti"

  func createNativeAd(
    _ nativeAd: NativeAd,
    customOptions: [AnyHashable: Any]? = nil
  ) -> NativeAdView? {
    let a = Ayar(customOptions ?? [:])
    let kalin = ReklamFontu.yukle("assets/fonts/BricolageGrotesque-Bold.ttf")
    let normal = ReklamFontu.yukle("assets/fonts/BricolageGrotesque-Regular.ttf")

    let reklamGorunumu = NativeAdView()
    let sutun = UIStackView()
    sutun.axis = .vertical
    sutun.alignment = .fill
    sutun.translatesAutoresizingMaskIntoConstraints = false
    reklamGorunumu.addSubview(sutun)
    NSLayoutConstraint.activate([
      sutun.leadingAnchor.constraint(equalTo: reklamGorunumu.leadingAnchor),
      sutun.trailingAnchor.constraint(equalTo: reklamGorunumu.trailingAnchor),
      sutun.topAnchor.constraint(equalTo: reklamGorunumu.topAnchor),
      sutun.bottomAnchor.constraint(equalTo: reklamGorunumu.bottomAnchor),
    ])

    // 1. Etiket (hap biçiminde), solda.
    let etiket = DolguluEtiket(
      yatay: a.olcu("bosluk8"), dikey: a.olcu("bosluk4"))
    etiket.backgroundColor = a.renk("etiketZemini")
    etiket.enBuyukYaricap = a.olcu("hapYaricapi")
    etiket.layer.masksToBounds = true
    metniYaz(etiket, a.metin("etiket"), punto: a.olcu("etiketPuntosu"),
             renk: a.renk("etiketMetni"), font: kalin, a: a)
    let etiketKabi = UIView()
    etiket.translatesAutoresizingMaskIntoConstraints = false
    etiketKabi.addSubview(etiket)
    NSLayoutConstraint.activate([
      etiket.leadingAnchor.constraint(equalTo: etiketKabi.leadingAnchor),
      etiket.topAnchor.constraint(equalTo: etiketKabi.topAnchor),
      etiket.bottomAnchor.constraint(equalTo: etiketKabi.bottomAnchor),
      etiket.trailingAnchor.constraint(lessThanOrEqualTo: etiketKabi.trailingAnchor),
    ])
    sutun.addArrangedSubview(etiketKabi)
    sutun.setCustomSpacing(a.olcu("bosluk12"), after: etiketKabi)

    // 2. Görsel / video: kalan yüksekliği alır.
    let medya = MediaView()
    medya.contentMode = .scaleAspectFill
    medya.layer.cornerRadius = a.olcu("medyaYaricapi")
    medya.clipsToBounds = true
    medya.setContentHuggingPriority(.defaultLow, for: .vertical)
    medya.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
    sutun.addArrangedSubview(medya)
    sutun.setCustomSpacing(a.olcu("bosluk12"), after: medya)

    // 3. İkon + başlık + reklamveren.
    let satir = UIStackView()
    satir.axis = .horizontal
    satir.alignment = .center
    satir.spacing = a.olcu("bosluk12")
    let ikon = UIImageView()
    ikon.contentMode = .scaleAspectFill
    ikon.layer.cornerRadius = a.olcu("dugmeYaricapi")
    ikon.clipsToBounds = true
    ikon.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      ikon.widthAnchor.constraint(equalToConstant: a.olcu("ikonBoyutu")),
      ikon.heightAnchor.constraint(equalToConstant: a.olcu("ikonBoyutu")),
    ])
    let baslikSutunu = UIStackView()
    baslikSutunu.axis = .vertical
    let baslik = UILabel()
    baslik.numberOfLines = 2
    let reklamveren = UILabel()
    reklamveren.numberOfLines = 1
    baslikSutunu.addArrangedSubview(baslik)
    baslikSutunu.addArrangedSubview(reklamveren)
    satir.addArrangedSubview(ikon)
    satir.addArrangedSubview(baslikSutunu)
    sabitle(satir)
    sutun.addArrangedSubview(satir)
    sutun.setCustomSpacing(a.olcu("bosluk8"), after: satir)

    // 4. Gövde.
    let govde = UILabel()
    govde.numberOfLines = 2
    sabitle(govde)
    sutun.addArrangedSubview(govde)
    sutun.setCustomSpacing(a.olcu("bosluk12"), after: govde)

    // 5. Eylem düğmesi (etiket; tıklamayı SDK yönetir).
    let eylem = UILabel()
    eylem.textAlignment = .center
    eylem.numberOfLines = 1
    eylem.backgroundColor = a.renk("eylemZemini")
    eylem.layer.cornerRadius = a.olcu("dugmeYaricapi")
    eylem.layer.masksToBounds = true
    eylem.heightAnchor.constraint(
      greaterThanOrEqualToConstant: a.olcu("dugmeYuksekligi")
    ).isActive = true
    sabitle(eylem)
    sutun.addArrangedSubview(eylem)

    // Öğeler: yalnızca bunlar tıklanabilir. Olmayan öğe gizlenir.
    metniYaz(baslik, nativeAd.headline ?? "", punto: a.olcu("baslikPuntosu"),
             renk: a.renk("metinRengi"), font: kalin, a: a)
    reklamGorunumu.headlineView = baslik
    reklamGorunumu.mediaView = medya
    medya.mediaContent = nativeAd.mediaContent

    if let resim = nativeAd.icon?.image {
      ikon.image = resim
      reklamGorunumu.iconView = ikon
    } else {
      ikon.isHidden = true
    }
    if let metin = nativeAd.advertiser, !metin.isEmpty {
      metniYaz(reklamveren, metin, punto: a.olcu("govdePuntosu"),
               renk: a.renk("ikincilRenk"), font: normal, a: a)
      reklamGorunumu.advertiserView = reklamveren
    } else {
      reklamveren.isHidden = true
    }
    if let metin = nativeAd.body, !metin.isEmpty {
      metniYaz(govde, metin, punto: a.olcu("govdePuntosu"),
               renk: a.renk("govdeRengi"), font: normal, a: a)
      reklamGorunumu.bodyView = govde
    } else {
      govde.isHidden = true
    }
    if let metin = nativeAd.callToAction, !metin.isEmpty {
      metniYaz(eylem, metin, punto: a.olcu("eylemPuntosu"),
               renk: a.renk("eylemMetni"), font: kalin, a: a)
      eylem.textAlignment = .center
      reklamGorunumu.callToActionView = eylem
    } else {
      eylem.isHidden = true
    }
    for oge in [baslik, reklamveren, govde, eylem, ikon] as [UIView] {
      oge.isUserInteractionEnabled = false
    }

    reklamGorunumu.nativeAd = nativeAd
    return reklamGorunumu
  }

  /// Metin öğeleri dikeyde içeriği kadar yer kaplar; artan yer görsele gider.
  private func sabitle(_ gorunum: UIView) {
    gorunum.setContentHuggingPriority(.required, for: .vertical)
    gorunum.setContentCompressionResistancePriority(.required, for: .vertical)
  }

  /// Dart'taki yükseklik tahminiyle aynı satır yüksekliğiyle yazar.
  private func metniYaz(
    _ etiket: UILabel, _ metin: String, punto: CGFloat, renk: UIColor,
    font: (CGFloat) -> UIFont, a: Ayar
  ) {
    let paragraf = NSMutableParagraphStyle()
    let satir = punto * a.olcu("satirOrani")
    paragraf.minimumLineHeight = satir
    paragraf.maximumLineHeight = satir
    paragraf.lineBreakMode = .byTruncatingTail
    paragraf.alignment = etiket.textAlignment
    etiket.attributedText = NSAttributedString(
      string: metin,
      attributes: [
        .font: font(punto),
        .foregroundColor: renk,
        .paragraphStyle: paragraf,
      ])
  }
}

/// İç boşluklu etiket (hap).
private final class DolguluEtiket: UILabel {
  private let dolgu: UIEdgeInsets

  init(yatay: CGFloat, dikey: CGFloat) {
    dolgu = UIEdgeInsets(top: dikey, left: yatay, bottom: dikey, right: yatay)
    super.init(frame: .zero)
  }

  required init?(coder: NSCoder) { nil }

  /// Hap köşesi: yüksekliğin yarısı, en çok bu değer.
  var enBuyukYaricap: CGFloat = 0

  override func layoutSubviews() {
    super.layoutSubviews()
    layer.cornerRadius = min(enBuyukYaricap, bounds.height / 2)
  }

  override func drawText(in rect: CGRect) {
    super.drawText(in: rect.inset(by: dolgu))
  }

  override var intrinsicContentSize: CGSize {
    let boyut = super.intrinsicContentSize
    return CGSize(
      width: boyut.width + dolgu.left + dolgu.right,
      height: boyut.height + dolgu.top + dolgu.bottom)
  }
}

/// `customOptions` okuyucusu; eksik ya da yanlış tipte değer güvenli
/// varsayılana düşer.
private struct Ayar {
  let harita: [AnyHashable: Any]

  init(_ harita: [AnyHashable: Any]) { self.harita = harita }

  func metin(_ ad: String) -> String { harita[ad] as? String ?? "" }

  func olcu(_ ad: String) -> CGFloat {
    CGFloat((harita[ad] as? NSNumber)?.doubleValue ?? 0)
  }

  /// ARGB tamsayıdan renk.
  func renk(_ ad: String) -> UIColor {
    let deger = (harita[ad] as? NSNumber)?.uint32Value ?? 0
    return UIColor(
      red: CGFloat((deger >> 16) & 0xFF) / 255,
      green: CGFloat((deger >> 8) & 0xFF) / 255,
      blue: CGFloat(deger & 0xFF) / 255,
      alpha: CGFloat((deger >> 24) & 0xFF) / 255)
  }
}

/// Uygulamaya gömülü font (ADR-0004 §1) Flutter varlıklarından bir kez
/// kaydedilir; bulunamazsa sistem fontu.
private enum ReklamFontu {
  private static var adlar: [String: String] = [:]

  static func yukle(_ varlik: String) -> (CGFloat) -> UIFont {
    let ad = postScriptAdi(varlik)
    return { punto in
      if let ad, let font = UIFont(name: ad, size: punto) { return font }
      return UIFont.systemFont(ofSize: punto)
    }
  }

  private static func postScriptAdi(_ varlik: String) -> String? {
    if let ad = adlar[varlik] { return ad }
    let anahtar = FlutterDartProject.lookupKey(forAsset: varlik)
    guard let yol = Bundle.main.path(forResource: anahtar, ofType: nil),
      let saglayici = CGDataProvider(url: URL(fileURLWithPath: yol) as CFURL),
      let font = CGFont(saglayici),
      let ad = font.postScriptName as String?
    else { return nil }
    // Zaten kayıtlıysa hata döner; ad yine kullanılabilir.
    CTFontManagerRegisterGraphicsFont(font, nil)
    adlar[varlik] = ad
    return ad
  }
}
