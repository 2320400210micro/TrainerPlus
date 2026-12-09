# Firebase Kurulumu (Arkadaşlarla Challenge)

Challenge özelliği hesaplar, arkadaş listeleri ve ilerleme için Firebase kullanır.
Firebase yapılandırılmamışsa uygulama normal çalışır; yalnızca **Sosyal** sekmesi
bir kurulum uyarısı gösterir. Koşu verilerin her durumda yalnızca cihazında kalır.

## 1. Firebase projesi oluştur
1. https://console.firebase.google.com adresinde **Proje ekle** de ve bir ad ver (ör. `TrainerPlus`).
2. Google Analytics'i istersen kapatabilirsin.

## 2. Authentication
1. **Build → Authentication → Get started**.
2. **Sign-in method** sekmesinde **Email/Password** seçeneğini etkinleştir.

## 3. Firestore
1. **Build → Firestore Database → Create database**.
2. **Production mode** seç (kuralları bir sonraki adımda yükleyeceğiz).
3. Kullanıcılarına yakın bir konum seç (Türkiye için `eur3` veya `europe-west`). Konum sonradan değiştirilemez.

## 4. Güvenlik kurallarını yükle
Kurallar bu repoda `firestore.rules` dosyasındadır.

**Konsoldan:** Firestore → **Rules** sekmesi → dosyanın içeriğini yapıştır → **Publish**.

**Veya CLI ile:**
```bash
npm install -g firebase-tools
firebase login
firebase use --add        # projeni seç
firebase deploy --only firestore:rules
```

## 5. Uygulamayı Firebase'e bağla
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```
Platformlarını (Android, iOS) seç. Komut `lib/firebase_options.dart` dosyasını oluşturur
ve gerekli yerel yapılandırmayı ekler.

Ardından `lib/core/firebase_bootstrap.dart` içinde şu iki değişikliği yap:
```dart
import '../firebase_options.dart';
// ...
await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
```

Alternatif olarak `google-services.json` (Android) ve `GoogleService-Info.plist` (iOS)
dosyalarını Firebase konsolundan indirip Firebase'in resmi Flutter kurulum
yönergelerine göre yerleştirirsen `Firebase.initializeApp()` çağrısı olduğu gibi çalışır.

## 6. Dene
1. İki cihazda (veya emülatörde) iki ayrı hesap oluştur.
2. **Sosyal → Arkadaşlar** sekmesinden birinin kodunu diğerine gir.
3. **Challenge → Yeni challenge** ile bir challenge başlat.
4. Bir koşuyu kaydet; sıralamadaki ilerleme güncellenir.

## Veri modeli
| Koleksiyon | İçerik |
| --- | --- |
| `users/{uid}` | `displayName`, `friendCode`, `createdAt` (e-posta burada tutulmaz) |
| `users/{uid}/friends/{friendUid}` | `displayName`, `since` |
| `friendCodes/{code}` | `uid` (kod → kullanıcı eşlemesi) |
| `challenges/{id}` | ad, ölçüt (`distance` / `runs` / `minutes`), hedef, tarih aralığı, katılımcılar |
| `challenges/{id}/progress/{uid}` | `value`, `updatedAt` |

Paylaşılan tek koşu verisi, challenge ilerlemen (toplam mesafe, koşu sayısı veya süre) ve görünen adındır.
GPS rotaları, notlar ve geçmiş kayıtlar sunucuya gönderilmez.

## Bilinen sınırlamalar
- **Arkadaş kodunu bilen herkes seni ekleyebilir.** Kodu yalnızca tanıdıklarınla paylaş. Kod değiştirme henüz yok.
- **Davetler otomatik:** Challenge'a eklenen arkadaşın kabul etmesi gerekmez.
- **Katılımcıların arkadaş olduğu sunucuda doğrulanmaz.** Uygulama yalnızca arkadaş listenden seçtirir.
- **İlerleme cihazdan yazılır.** Teknik bilgisi olan biri kendi ilerlemesini değiştirebilir; arkadaşlar arası eğlence için uygundur, ödüllü yarışmalar için değil.
- **Challenge silinince ilerleme belgeleri kalır** (erişilemez hâlde). İleride Cloud Function ile temizlenebilir.
- **E-posta doğrulaması, şifre sıfırlama ve hesap silme yok.**
  Mağazalara yayınlamadan önce özellikle **uygulama içinden hesap silme** eklenmelidir
  (Apple App Store ve Google Play bunu hesap oluşturan uygulamalardan ister).
- Gizlilik politikası gerekir (KVKK kapsamında kişisel veri işliyorsun).
