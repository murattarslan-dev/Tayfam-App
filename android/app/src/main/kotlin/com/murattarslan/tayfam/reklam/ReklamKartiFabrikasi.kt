package com.murattarslan.tayfam.reklam

import android.content.Context
import android.graphics.Outline
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.ViewOutlineProvider
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import com.google.android.gms.ads.nativead.MediaView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.FlutterInjector
import io.flutter.plugins.googlemobileads.NativeAdFactory

/**
 * Native reklam kartının içi (istemci ADR-0037 §3): Flutter'daki
 * `TayfamKart` çerçevesinin içinde, yukarıdan aşağıya
 *
 * 1. görünür "Reklam" / "Ad" etiketi (tıklanmaz; AdChoices SDK'nın
 *    kendisi tarafından sağ üstte çizilir),
 * 2. 16:9 görsel/video (MediaView; artan yükseklik buraya gider),
 * 3. ikon + başlık (en çok 2 satır) + reklamveren (1 satır),
 * 4. gövde (en çok 2 satır),
 * 5. eylem düğmesi.
 *
 * Renk, punto ve ölçülerin hepsi Dart'tan `customOptions` ile gelir
 * (`ReklamGorunumAyari.platformVerisi`); burada tema sabiti yoktur. Yalnızca
 * reklam öğeleri NativeAdView'a kaydedilir, böylece yalnızca onlar
 * tıklanabilir. Reklamın içeriği loglanmaz.
 */
class ReklamKartiFabrikasi(private val baglam: Context) : NativeAdFactory {

    override fun createNativeAd(
        nativeAd: NativeAd,
        customOptions: MutableMap<String, Any>?,
    ): NativeAdView {
        val a = Ayar(customOptions ?: emptyMap())
        val yogunluk = baglam.resources.displayMetrics.density
        fun px(dp: Double): Int = (dp * yogunluk).toInt()

        val kalin = font("assets/fonts/BricolageGrotesque-Bold.ttf")
        val normal = font("assets/fonts/BricolageGrotesque-Regular.ttf")

        val reklamGorunumu = NativeAdView(baglam)
        val sutun = LinearLayout(baglam).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
        }

        // 1. Etiket (hap biçiminde).
        val etiket = TextView(baglam).apply {
            text = a.metin("etiket")
            metinStili(this, a.puntoDp("etiketPuntosu"), a.renk("etiketMetni"), kalin, a)
            background = GradientDrawable().apply {
                setColor(a.renk("etiketZemini"))
                cornerRadius = px(a.olcu("hapYaricapi")).toFloat()
            }
            setPadding(
                px(a.olcu("bosluk8")),
                px(a.olcu("bosluk4")),
                px(a.olcu("bosluk8")),
                px(a.olcu("bosluk4")),
            )
            maxLines = 1
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
        }
        sutun.addView(
            etiket,
            LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ),
        )

        // 2. Görsel / video.
        val medya = MediaView(baglam).apply {
            setImageScaleType(ImageView.ScaleType.CENTER_CROP)
            yuvarla(this, px(a.olcu("medyaYaricapi")).toFloat())
        }
        sutun.addView(
            medya,
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f).apply {
                topMargin = px(a.olcu("bosluk12"))
            },
        )

        // 3. İkon + başlık + reklamveren.
        val satir = LinearLayout(baglam).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val ikon = ImageView(baglam).apply {
            scaleType = ImageView.ScaleType.CENTER_CROP
            yuvarla(this, px(a.olcu("dugmeYaricapi")).toFloat())
        }
        val ikonBoyutu = px(a.olcu("ikonBoyutu"))
        satir.addView(
            ikon,
            LinearLayout.LayoutParams(ikonBoyutu, ikonBoyutu).apply {
                marginEnd = px(a.olcu("bosluk12"))
            },
        )
        val baslikSutunu = LinearLayout(baglam).apply { orientation = LinearLayout.VERTICAL }
        val baslik = TextView(baglam).apply {
            metinStili(this, a.puntoDp("baslikPuntosu"), a.renk("metinRengi"), kalin, a)
            maxLines = 2
            ellipsize = TextUtils.TruncateAt.END
        }
        val reklamveren = TextView(baglam).apply {
            metinStili(this, a.puntoDp("govdePuntosu"), a.renk("ikincilRenk"), normal, a)
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
        }
        baslikSutunu.addView(baslik)
        baslikSutunu.addView(reklamveren)
        satir.addView(
            baslikSutunu,
            LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f),
        )
        sutun.addView(
            satir,
            LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = px(a.olcu("bosluk12")) },
        )

        // 4. Gövde.
        val govde = TextView(baglam).apply {
            metinStili(this, a.puntoDp("govdePuntosu"), a.renk("govdeRengi"), normal, a)
            maxLines = 2
            ellipsize = TextUtils.TruncateAt.END
        }
        sutun.addView(
            govde,
            LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = px(a.olcu("bosluk8")) },
        )

        // 5. Eylem düğmesi.
        val eylem = TextView(baglam).apply {
            metinStili(this, a.puntoDp("eylemPuntosu"), a.renk("eylemMetni"), kalin, a)
            gravity = Gravity.CENTER
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            minHeight = px(a.olcu("dugmeYuksekligi"))
            setPadding(px(a.olcu("bosluk12")), 0, px(a.olcu("bosluk12")), 0)
            background = GradientDrawable().apply {
                setColor(a.renk("eylemZemini"))
                cornerRadius = px(a.olcu("dugmeYaricapi")).toFloat()
            }
        }
        sutun.addView(
            eylem,
            LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = px(a.olcu("bosluk12")) },
        )

        reklamGorunumu.addView(sutun)

        // Öğeler: yalnızca bunlar tıklanabilir. Olmayan öğe gizlenir.
        baslik.text = nativeAd.headline
        reklamGorunumu.headlineView = baslik
        reklamGorunumu.mediaView = medya
        nativeAd.mediaContent?.let { medya.mediaContent = it }

        val ikonResmi = nativeAd.icon?.drawable
        if (ikonResmi != null) {
            ikon.setImageDrawable(ikonResmi)
            reklamGorunumu.iconView = ikon
        } else {
            ikon.visibility = View.GONE
        }
        goster(reklamveren, nativeAd.advertiser) { reklamGorunumu.advertiserView = it }
        goster(govde, nativeAd.body) { reklamGorunumu.bodyView = it }
        goster(eylem, nativeAd.callToAction) { reklamGorunumu.callToActionView = it }

        reklamGorunumu.setNativeAd(nativeAd)
        return reklamGorunumu
    }

    private fun goster(gorunum: TextView, metin: String?, kaydet: (View) -> Unit) {
        if (metin.isNullOrBlank()) {
            gorunum.visibility = View.GONE
        } else {
            gorunum.text = metin
            kaydet(gorunum)
        }
    }

    private fun metinStili(
        gorunum: TextView,
        punto: Float,
        renk: Int,
        yuz: Typeface?,
        a: Ayar,
    ) {
        gorunum.setTextSize(TypedValue.COMPLEX_UNIT_DIP, punto)
        gorunum.setTextColor(renk)
        gorunum.includeFontPadding = false
        if (yuz != null) gorunum.typeface = yuz
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            // Dart'taki yükseklik tahminiyle aynı satır yüksekliği.
            val yogunluk = baglam.resources.displayMetrics.density
            gorunum.lineHeight = (punto * a.olcu("satirOrani").toFloat() * yogunluk).toInt()
        }
    }

    private fun yuvarla(gorunum: View, yaricap: Float) {
        gorunum.outlineProvider = object : ViewOutlineProvider() {
            override fun getOutline(view: View, outline: Outline) {
                outline.setRoundRect(0, 0, view.width, view.height, yaricap)
            }
        }
        gorunum.clipToOutline = true
    }

    /** Uygulamaya gömülü font (ADR-0004 §1); bulunamazsa sistem fontu. */
    private fun font(varlik: String): Typeface? = try {
        val anahtar = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(varlik)
        Typeface.createFromAsset(baglam.assets, anahtar)
    } catch (e: RuntimeException) {
        null
    }

    /** `customOptions` okuyucusu; eksik ya da yanlış tipte değer güvenli varsayılana düşer. */
    private class Ayar(private val harita: Map<String, Any>) {
        fun metin(ad: String): String = harita[ad] as? String ?: ""

        fun renk(ad: String): Int = (harita[ad] as? Number)?.toLong()?.toInt() ?: 0

        fun olcu(ad: String): Double = (harita[ad] as? Number)?.toDouble() ?: 0.0

        fun puntoDp(ad: String): Float = olcu(ad).toFloat()
    }

    companion object {
        /** Dart'taki fabrika kimliği (`reklamFabrikasiKimligi`). */
        const val KIMLIK = "tayfamReklamKarti"
    }
}
