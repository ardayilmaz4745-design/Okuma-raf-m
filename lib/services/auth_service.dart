import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../config/app_constants.dart';
import '../models/kullanici_profil.dart';
import 'yerel_depolama_service.dart';

/// Kimlik doğrulama ve kullanıcı profili işlemlerinde oluşan hatalar.
class KimlikHatasi implements Exception {
  const KimlikHatasi(this.mesaj);

  final String mesaj;

  @override
  String toString() => mesaj;
}

/// Firebase Authentication ve Cloud Firestore tabanlı kullanıcı yönetim servisi.
class AuthService {
  AuthService._();

  static bool get firebaseHazir => Firebase.apps.isNotEmpty;

  /// Uygulama açılışında aktif oturum varsa profil bilgisini döndürür.
  static Future<KullaniciProfil?> aktifOturumuGetir() async {
    final yerelProfil = await YerelDepolamaService.kullaniciProfilGetir();
    if (!firebaseHazir) {
      return yerelProfil;
    }

    final kullanici = FirebaseAuth.instance.currentUser;
    if (kullanici == null) {
      return null;
    }

    if (yerelProfil != null && yerelProfil.uid == kullanici.uid) {
      return yerelProfil;
    }

    final firestoreProfil = await _firestoreProfilOku(kullanici);
    await YerelDepolamaService.kullaniciProfilKaydet(firestoreProfil);
    return firestoreProfil;
  }

  /// Firebase Authentication ile yeni kullanıcı oluşturur ve profili Firestore'a yazar.
  static Future<KullaniciProfil> kayitOl({
    required String adSoyad,
    required String eposta,
    required String parola,
    required String aylikHedef,
  }) async {
    if (!firebaseHazir) {
      throw const KimlikHatasi(
        'Firebase yapılandırması (google-services.json) henüz eklenmemiş.',
      );
    }

    try {
      final sonuc = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: eposta.trim(),
        password: parola,
      );

      final user = sonuc.user;
      if (user == null) {
        throw const KimlikHatasi('Kullanıcı hesabı oluşturulamadı.');
      }

      await user.updateDisplayName(adSoyad.trim());

      final profil = KullaniciProfil(
        uid: user.uid,
        adSoyad: adSoyad.trim(),
        eposta: eposta.trim(),
        aylikHedef: aylikHedef,
      );

      await _firestoreProfilYaz(profil);
      await YerelDepolamaService.kullaniciProfilKaydet(profil);
      return profil;
    } on FirebaseAuthException catch (e) {
      throw KimlikHatasi(_firebaseHataMesaji(e));
    } on FirebaseException catch (e) {
      throw KimlikHatasi('Veritabanı kaydı sırasında hata oluştu: ${e.message ?? e.code}');
    }
  }

  /// Firebase Authentication ile mevcut kullanıcı girişini gerçekleştirir.
  static Future<KullaniciProfil> girisYap({
    required String eposta,
    required String parola,
  }) async {
    if (!firebaseHazir) {
      throw const KimlikHatasi(
        'Firebase yapılandırması (google-services.json) henüz eklenmemiş.',
      );
    }

    try {
      final sonuc = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: eposta.trim(),
        password: parola,
      );

      final user = sonuc.user;
      if (user == null) {
        throw const KimlikHatasi('Giriş işlemi tamamlanamadı.');
      }

      final profil = await _firestoreProfilOku(user);
      await YerelDepolamaService.kullaniciProfilKaydet(profil);
      return profil;
    } on FirebaseAuthException catch (e) {
      throw KimlikHatasi(_firebaseHataMesaji(e));
    }
  }

  /// Oturumu sonlandırır.
  static Future<void> cikisYap() async {
    if (firebaseHazir) {
      await FirebaseAuth.instance.signOut();
    }
    await YerelDepolamaService.kullaniciProfilTemizle();
  }

  static Future<void> _firestoreProfilYaz(KullaniciProfil profil) async {
    try {
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(profil.uid)
          .set({
        ...profil.toJson(),
        'kayitTarihi': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Firestore henüz etkinleştirilmemişse Auth kaydı yine de başarılı sayılır.
    }
  }

  static Future<KullaniciProfil> _firestoreProfilOku(User user) async {
    try {
      final belge = await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(user.uid)
          .get();

      if (belge.exists && belge.data() != null) {
        return KullaniciProfil.fromJson(belge.data()!);
      }
    } catch (_) {
      // Firestore erişilemezse Auth bilgilerine geri düşer.
    }

    return KullaniciProfil(
      uid: user.uid,
      adSoyad: (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : 'Okuyucu',
      eposta: user.email ?? '',
      aylikHedef: AppConstants.aylikHedefSecenekleri.first,
    );
  }

  static String _firebaseHataMesaji(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Bu e-posta adresi ile daha önce kayıt olunmuş.';
      case 'invalid-email':
        return 'Lütfen geçerli bir e-posta adresi girin.';
      case 'weak-password':
        return 'Parola en az 8 karakterli ve daha güçlü olmalıdır.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-posta adresi veya parola hatalı.';
      case 'network-request-failed':
        return 'Ağ bağlantısı kurulamadı. İnternet bağlantınızı kontrol edin.';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı. Lütfen biraz sonra tekrar deneyin.';
      default:
        return e.message ?? 'Kimlik doğrulama sırasında bir hata oluştu.';
    }
  }
}
