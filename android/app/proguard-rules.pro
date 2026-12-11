# Uygulamanın R8 kuralları (sürüm derlemesi). Flutter Gradle eklentisi bu
# dosyayı varsayılan kurallara ekler; build.gradle.kts'te de açıkça verilir.

# Room veritabanı sınıfları yansımayla, parametresiz kurucuyla oluşturulur
# (Room.databaseBuilder → Class.newInstance). Google Mobile Ads SDK'sının
# getirdiği WorkManager 2.7.0 / Room 2.2.5'in tüketici kuralları sınıfı
# tutar ama R8 tam modunda (AGP 8+) kurucuyu tutmaz; kurucu silinince
# WorkManager uygulama açılırken "Failed to create an instance of
# androidx.work.impl.WorkDatabase" ile çöker (0.7.0, ADR-0037).
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}

# libsignal (birebir mesaj E2E, ADR-0010): native kod Java sınıflarını,
# alanlarını ve yöntemlerini JNI ile ADIYLA arar (depo arayüzleri, kayıt
# sınıfları, fırlatılan istisnalar). R8 bunları yeniden adlandırınca ya da
# silince paket işleme "bilinmeyen" hatayla düşüyordu (0.8.1 tanı derlemesi,
# e2e.paketIsle.motor). Debug derlemede R8 olmadığı için testler yakalamadı.
-keep class org.signal.libsignal.** { *; }
-keepclassmembers class org.signal.libsignal.** { *; }
