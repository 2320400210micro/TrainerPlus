# TrainerPlus

**Sıfırdan Koşuya Başlama Rehberi**

Koşuya sıfırdan başlayanlar için bilgi, kişisel antrenman planı, sesli koşu koçu ve arkadaşlarla challenge özelliklerini bir araya getiren Flutter uygulaması.

## Hedef Kitle
Daha önce düzenli koşmamış, karmaşık nabız/VO2 verileri yerine **basit bir puanlama sistemiyle** ilerlemek isteyen yeni başlayanlar.

## MVP Modülleri
1. **Bilgi Rehberi** – ekipman (zorunlu / keyfi, mevsimsel), koşu ve mesafeler, hedef belirleme, temel beslenme, ısınma-esneme-soğuma
2. **Kişisel Antrenman Planı** – seviye/hedefe göre plan, takvim ve ilerleme takibi, basit puanlama
3. **Koşu Takibi + Sesli Koç** – GPS kaydı, hedef/mola/sıvı hatırlatmaları
4. **Sosyal / Challenge** – arkadaşlarla karşılıklı challenge, günlük (vlog) alanı, foto galeri

## Teknoloji
- Flutter (Dart) – iOS + Android
- Durum yönetimi: Riverpod
- Yerel veri: Drift (SQLite) veya Isar
- Backend (sosyal özellikler için): Firebase (Auth, Firestore, Storage)
- Konum: geolocator, Sesli koç: flutter_tts, Bildirim: flutter_local_notifications

## Önerilen Klasör Yapısı
```
lib/
  main.dart
  core/            # tema, rotalar, ortak widget'lar
  features/
    guide/         # bilgi rehberi içerikleri
    plan/          # antrenman planı ve takvim
    run/           # GPS takip, sesli koç
    score/         # basit puanlama sistemi
    social/        # challenge, günlük, galeri
  data/            # modeller, repository'ler, yerel DB
assets/
  content/         # JSON içerikler (ekipman, beslenme, ısınma...)
  images/
```

## Kurulum
```bash
flutter create --org com.trainerplus trainerplus
cd trainerplus
# Bu repodaki pubspec.yaml ve lib/main.dart dosyalarını kopyalayın
flutter pub get
flutter run
```

## GitHub'a Gönderme
```bash
git init
git add .
git commit -m "İlk iskelet"
git branch -M main
git remote add origin https://github.com/2320400210micro/TrainerPlus.git
git push -u origin main
```

Yol haritası için `ROADMAP.md` dosyasına bakın.

## Koşu Takibi için Platform İzinleri
`flutter create .` ile `android/` ve `ios/` klasörleri oluşturulduktan sonra konum izinlerini eklemeniz gerekir.

**Android** – `android/app/src/main/AndroidManifest.xml` içinde `<manifest>` altına:
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

**iOS** – `ios/Runner/Info.plist` içine:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Koşu mesafeni ve temponu hesaplamak için konumunu kullanırız.</string>
```

Not: Şu an takip yalnızca uygulama açıkken çalışır. Ekran kapalıyken arka planda takip sonraki sürümde eklenecek.

## Arkadaşlarla Challenge (Firebase)
Sosyal sekmesi Firebase gerektirir. Kurulum adımları, veri modeli ve bilinen sınırlamalar için [`docs/FIREBASE_SETUP.md`](docs/FIREBASE_SETUP.md) dosyasına, güvenlik kuralları için [`firestore.rules`](firestore.rules) dosyasına bakın. Firebase yapılandırılmadan uygulama yine çalışır.
