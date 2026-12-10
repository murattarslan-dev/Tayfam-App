package com.murattarslan.tayfam.tani

import android.os.Handler
import android.os.Looper
import android.os.Process
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedReader
import java.io.InputStreamReader
import java.util.concurrent.Executors

/**
 * Tanı araçlarının logcat köprüsü (istemci ADR-0039 §3).
 *
 * - `tayfam/tani/logcat` `dokum`: `logcat -d -v threadtime --pid=<kendi pid> -t <adet>`
 *   çıktısını satır listesi olarak döndürür.
 * - `tayfam/tani/logcat/canli`: dinlenince `logcat -v threadtime --pid=<kendi pid> -T 1`
 *   sürecini başlatır, her satırı ana iş parçacığından olay olarak yollar;
 *   dinleme bırakılınca süreci durdurur.
 *
 * Yalnızca uygulamanın kendi sürecinin günlüğü okunur (izin gerekmez;
 * Android 4.1+ başka süreçlerin günlüğünü zaten vermez). Hiçbir şey diske
 * yazılmaz. Dart tarafı yalnızca tanı derlemesinde (`TAYFAM_TANI=true`)
 * bulunur; üretim derlemesinde kanal kurulur ama çağıran yoktur. Satırlar
 * Dart'ta redakte edilir.
 */
class TaniKoprusu private constructor(
    private val kanal: MethodChannel,
    private val canliKanal: EventChannel,
) {
    companion object {
        const val KANAL = "tayfam/tani/logcat"
        const val CANLI_KANAL = "tayfam/tani/logcat/canli"
        private const val EN_COK_SATIR = 5000

        fun kur(messenger: BinaryMessenger): TaniKoprusu {
            val kanal = MethodChannel(messenger, KANAL)
            val canli = EventChannel(messenger, CANLI_KANAL)
            return TaniKoprusu(kanal, canli).also { it.baglan() }
        }
    }

    private val isci = Executors.newSingleThreadExecutor()
    private val ana = Handler(Looper.getMainLooper())

    @Volatile
    private var canliSurec: java.lang.Process? = null

    private fun baglan() {
        kanal.setMethodCallHandler { call, result ->
            when (call.method) {
                "dokum" -> {
                    val adet = ((call.argument<Int>("adet")) ?: 2000).coerceIn(1, EN_COK_SATIR)
                    isci.execute {
                        val satirlar = try {
                            oku(
                                listOf(
                                    "logcat", "-d", "-v", "threadtime",
                                    "--pid=${Process.myPid()}", "-t", adet.toString(),
                                ),
                                EN_COK_SATIR,
                            )
                        } catch (e: Exception) {
                            listOf("logcat okunamadı: ${e.javaClass.simpleName}")
                        }
                        ana.post { result.success(satirlar) }
                    }
                }
                else -> result.notImplemented()
            }
        }
        canliKanal.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                durdur()
                val surec = try {
                    ProcessBuilder(
                        "logcat", "-v", "threadtime", "--pid=${Process.myPid()}", "-T", "1",
                    ).redirectErrorStream(true).start()
                } catch (e: Exception) {
                    events.error("baslatilamadi", e.javaClass.simpleName, null)
                    return
                }
                canliSurec = surec
                Thread {
                    try {
                        BufferedReader(InputStreamReader(surec.inputStream)).use { okuyucu ->
                            while (true) {
                                val satir = okuyucu.readLine() ?: break
                                ana.post { if (canliSurec === surec) events.success(satir) }
                            }
                        }
                    } catch (_: Exception) {
                        // Süreç durduruldu.
                    }
                }.apply { isDaemon = true }.start()
            }

            override fun onCancel(arguments: Any?) {
                durdur()
            }
        })
    }

    private fun oku(komut: List<String>, enCok: Int): List<String> {
        val surec = ProcessBuilder(komut).redirectErrorStream(true).start()
        val satirlar = ArrayDeque<String>()
        BufferedReader(InputStreamReader(surec.inputStream)).use { okuyucu ->
            while (true) {
                val satir = okuyucu.readLine() ?: break
                satirlar.addLast(satir)
                if (satirlar.size > enCok) satirlar.removeFirst()
            }
        }
        surec.waitFor()
        return satirlar.toList()
    }

    private fun durdur() {
        canliSurec?.destroy()
        canliSurec = null
    }

    /** Kanalları bırakır, canlı süreci durdurur. */
    fun birak() {
        durdur()
        kanal.setMethodCallHandler(null)
        canliKanal.setStreamHandler(null)
        isci.shutdown()
    }
}
