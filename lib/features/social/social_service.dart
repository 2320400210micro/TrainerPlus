import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase_bootstrap.dart';
import '../history/run_record.dart';
import 'social_models.dart';

class _CodeTaken implements Exception {}

/// Kullanıcıya gösterilebilecek hata.
class SocialException implements Exception {
  SocialException(this.message);

  final String message;

  @override
  String toString() => message;
}

String authErrorMessage(FirebaseAuthException e) {
  switch (e.code) {
    case 'invalid-email':
      return 'E-posta adresi geçersiz.';
    case 'email-already-in-use':
      return 'Bu e-posta ile zaten bir hesap var.';
    case 'weak-password':
      return 'Şifre en az 6 karakter olmalı.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'E-posta veya şifre hatalı.';
    case 'network-request-failed':
      return 'İnternet bağlantısı yok.';
    case 'too-many-requests':
      return 'Çok fazla deneme yapıldı, biraz sonra tekrar dene.';
    default:
      return 'Giriş yapılamadı (${e.code}).';
  }
}

class SocialService {
  SocialService(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  User? get currentUser => _auth.currentUser;

  String get _uid {
    final u = _auth.currentUser;
    if (u == null) throw SocialException('Giriş yapmalısın.');
    return u.uid;
  }

  Stream<User?> authChanges() => _auth.authStateChanges();

  // --- Hesap ---------------------------------------------------------------

  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final name = displayName.trim();
    if (name.isEmpty) throw SocialException('Bir görünen ad gir.');
    if (name.length > 30) throw SocialException('Ad en fazla 30 karakter olabilir.');
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user!;
      await user.updateDisplayName(name);
      await _createProfile(user.uid, name);
    } on FirebaseAuthException catch (e) {
      throw SocialException(authErrorMessage(e));
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _ensureProfile(cred.user!);
    } on FirebaseAuthException catch (e) {
      throw SocialException(authErrorMessage(e));
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> _ensureProfile(User user) async {
    final doc = await _db.collection('users').doc(user.uid).get();
    if (!doc.exists) {
      await _createProfile(user.uid, user.displayName ?? 'Koşucu');
    }
  }

  Future<void> _createProfile(String uid, String name) async {
    final random = Random.secure();
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = generateFriendCode(random);
      final codeRef = _db.collection('friendCodes').doc(code);
      final userRef = _db.collection('users').doc(uid);
      try {
        await _db.runTransaction((tx) async {
          final existing = await tx.get(codeRef);
          if (existing.exists) throw _CodeTaken();
          tx.set(codeRef, {'uid': uid});
          tx.set(userRef, {
            'displayName': name,
            'friendCode': code,
            'createdAt': FieldValue.serverTimestamp(),
          });
        });
        return;
      } on _CodeTaken {
        continue;
      }
    }
    throw SocialException('Arkadaş kodu oluşturulamadı, tekrar dene.');
  }

  Stream<Map<String, dynamic>?> myProfile() =>
      _db.collection('users').doc(_uid).snapshots().map((s) => s.data());

  // --- Arkadaşlar ----------------------------------------------------------

  Stream<List<Friend>> friends() => _db
      .collection('users')
      .doc(_uid)
      .collection('friends')
      .snapshots()
      .map((snap) {
        final list = [
          for (final d in snap.docs)
            Friend(uid: d.id, displayName: d.data()['displayName'] as String? ?? 'Koşucu'),
        ];
        list.sort((a, b) => a.displayName.compareTo(b.displayName));
        return list;
      });

  /// Arkadaş koduyla karşılıklı arkadaşlık kurar.
  Future<Friend> addFriendByCode(String rawCode) async {
    final me = _uid;
    final code = normalizeFriendCode(rawCode);
    if (code.length != 6) throw SocialException('Arkadaş kodu 6 karakterden oluşur.');

    final codeSnap = await _db.collection('friendCodes').doc(code).get();
    if (!codeSnap.exists) throw SocialException('Bu kodla kullanıcı bulunamadı.');
    final friendUid = codeSnap.data()!['uid'] as String;
    if (friendUid == me) throw SocialException('Kendi kodunu ekleyemezsin.');

    final friendSnap = await _db.collection('users').doc(friendUid).get();
    final mySnap = await _db.collection('users').doc(me).get();
    final friendName = friendSnap.data()?['displayName'] as String? ?? 'Koşucu';
    final myName = mySnap.data()?['displayName'] as String? ?? 'Koşucu';

    final batch = _db.batch();
    batch.set(_db.collection('users').doc(me).collection('friends').doc(friendUid), {
      'displayName': friendName,
      'since': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection('users').doc(friendUid).collection('friends').doc(me), {
      'displayName': myName,
      'since': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return Friend(uid: friendUid, displayName: friendName);
  }

  // --- Challenge'lar -------------------------------------------------------

  Stream<List<Challenge>> challenges() => _db
      .collection('challenges')
      .where('participantUids', arrayContains: _uid)
      .snapshots()
      .map((snap) {
        final list = [for (final d in snap.docs) _challengeFrom(d.id, d.data())];
        list.sort((a, b) => b.start.compareTo(a.start));
        return list;
      });

  Challenge _challengeFrom(String id, Map<String, dynamic> data) {
    final map = Map<String, dynamic>.from(data);
    map['start'] = (data['start'] as Timestamp).toDate();
    map['end'] = (data['end'] as Timestamp).toDate();
    return Challenge.fromMap(id, map);
  }

  Future<Challenge> createChallenge({
    required String title,
    required ChallengeType type,
    required double target,
    required DateTime start,
    required DateTime end,
    required List<Friend> invited,
  }) async {
    final me = _uid;
    final myName = _auth.currentUser?.displayName ?? 'Koşucu';
    final uids = [me, ...invited.map((f) => f.uid)];
    final names = <String, String>{
      me: myName,
      for (final f in invited) f.uid: f.displayName,
    };
    final data = {
      'title': title.trim(),
      'type': type.name,
      'target': target,
      'start': Timestamp.fromDate(DateTime(start.year, start.month, start.day)),
      'end': Timestamp.fromDate(DateTime(end.year, end.month, end.day)),
      'creatorUid': me,
      'participantUids': uids,
      'participantNames': names,
      'createdAt': FieldValue.serverTimestamp(),
    };
    final ref = await _db.collection('challenges').add(data);
    return Challenge(
      id: ref.id,
      title: title.trim(),
      type: type,
      target: target,
      start: DateTime(start.year, start.month, start.day),
      end: DateTime(end.year, end.month, end.day),
      creatorUid: me,
      participantUids: uids,
      participantNames: names,
    );
  }

  Future<void> deleteChallenge(String id) => _db.collection('challenges').doc(id).delete();

  /// Katılımcıların ilerlemesi: uid → değer.
  Stream<Map<String, double>> progress(String challengeId) => _db
      .collection('challenges')
      .doc(challengeId)
      .collection('progress')
      .snapshots()
      .map((snap) => {
            for (final d in snap.docs) d.id: (d.data()['value'] as num?)?.toDouble() ?? 0,
          });

  /// Kendi koşularından hesaplanan ilerlemeyi challenge'a yazar.
  Future<void> syncProgress(Challenge c, List<RunRecord> records) async {
    final value = challengeValue(c.type, records, c.start, c.end);
    await _db
        .collection('challenges')
        .doc(c.id)
        .collection('progress')
        .doc(_uid)
        .set({'value': value, 'updatedAt': FieldValue.serverTimestamp()});
  }

  /// Katıldığın tüm challenge'ların ilerlemesini günceller.
  Future<void> syncAllProgress(List<RunRecord> records) async {
    if (_auth.currentUser == null) return;
    final snap = await _db
        .collection('challenges')
        .where('participantUids', arrayContains: _uid)
        .get();
    for (final d in snap.docs) {
      await syncProgress(_challengeFrom(d.id, d.data()), records);
    }
  }
}

// --- Provider'lar ----------------------------------------------------------

final socialServiceProvider = Provider<SocialService?>((ref) {
  if (!ref.watch(firebaseReadyProvider)) return null;
  return SocialService(FirebaseAuth.instance, FirebaseFirestore.instance);
});

final authStateProvider = StreamProvider<User?>((ref) {
  final service = ref.watch(socialServiceProvider);
  if (service == null) return Stream.value(null);
  return service.authChanges();
});

final myProfileProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final service = ref.watch(socialServiceProvider);
  final user = ref.watch(authStateProvider).valueOrNull;
  if (service == null || user == null) return Stream.value(null);
  return service.myProfile();
});

final friendsProvider = StreamProvider<List<Friend>>((ref) {
  final service = ref.watch(socialServiceProvider);
  final user = ref.watch(authStateProvider).valueOrNull;
  if (service == null || user == null) return Stream.value(const <Friend>[]);
  return service.friends();
});

final challengesProvider = StreamProvider<List<Challenge>>((ref) {
  final service = ref.watch(socialServiceProvider);
  final user = ref.watch(authStateProvider).valueOrNull;
  if (service == null || user == null) return Stream.value(const <Challenge>[]);
  return service.challenges();
});

final progressProvider = StreamProvider.family<Map<String, double>, String>((ref, id) {
  final service = ref.watch(socialServiceProvider);
  if (service == null) return Stream.value(const <String, double>{});
  return service.progress(id);
});
