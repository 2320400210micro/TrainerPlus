import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Firebase'i başlatır. Yapılandırma dosyaları (google-services.json /
/// GoogleService-Info.plist) yoksa false döner ve uygulama Firebase'siz çalışır.
///
/// `flutterfire configure` ile oluşturulan `firebase_options.dart` kullanılacaksa
/// `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`
/// şeklinde değiştirin (bkz. docs/FIREBASE_SETUP.md).
Future<bool> initFirebase() async {
  try {
    await Firebase.initializeApp();
    return true;
  } catch (_) {
    return false;
  }
}

/// Firebase başarıyla başlatıldı mı? main() içinde override edilir.
final firebaseReadyProvider = Provider<bool>((ref) => false);
