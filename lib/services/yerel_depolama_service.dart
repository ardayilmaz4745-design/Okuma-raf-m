import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/kullanici_profil.dart';
import '../models/raf_kaydi.dart';

/// SharedPreferences kullanarak rafa eklenen kitap kimliklerini,
/// okuma ilerlemelerini, koyu tema tercihini ve oturum profilini kalıcı saklar.
class YerelDepolamaService {
  YerelDepolamaService._();

  static const String _rafIdleriAnahtari = 'raf_kitap_kimlikleri';
  static const String _rafKayitlariAnahtari = 'raf_kayitlari_json';
  static const String _koyuTemaAnahtari = 'koyu_tema_tercihi';
  static const String _kullaniciProfilAnahtari = 'kullanici_profil_json';

  static Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  /// Koyu tema tercihini okur (varsayılan: false).
  static Future<bool> koyuTemaGetir() async {
    final prefs = await _prefs();
    return prefs.getBool(_koyuTemaAnahtari) ?? false;
  }

  /// Koyu tema tercihini kaydeder.
  static Future<void> koyuTemaKaydet(bool koyuTema) async {
    final prefs = await _prefs();
    await prefs.setBool(_koyuTemaAnahtari, koyuTema);
  }

  /// Rafa eklenen kitapların kimlik listesini döndürür.
  static Future<List<String>> rafaEklenenKimlikleriGetir() async {
    final prefs = await _prefs();
    return prefs.getStringList(_rafIdleriAnahtari) ?? <String>[];
  }

  /// Kullanıcının rafındaki tüm kitap kayıtlarını okur.
  static Future<List<RafKaydi>> rafKayitlariniGetir() async {
    final prefs = await _prefs();
    final hamListe = prefs.getStringList(_rafKayitlariAnahtari);
    if (hamListe == null || hamListe.isEmpty) {
      return <RafKaydi>[];
    }

    final kayitlar = <RafKaydi>[];
    for (final satir in hamListe) {
      try {
        final json = jsonDecode(satir);
        if (json is Map<String, dynamic>) {
          kayitlar.add(RafKaydi.fromJson(json));
        }
      } catch (_) {
        // Bozuk tekil kayıt varsa diğer kayıtları koruyarak atlar.
      }
    }
    return kayitlar;
  }

  /// Rafa eklenen kitapların kimliklerini ve ilerleme kayıtlarını kalıcı olarak yazar.
  static Future<void> rafKayitlariniKaydet(List<RafKaydi> kayitlar) async {
    final prefs = await _prefs();
    final idListesi = kayitlar.map((k) => k.kitap.id).toList();
    final jsonListesi = kayitlar.map((k) => jsonEncode(k.toJson())).toList();

    await prefs.setStringList(_rafIdleriAnahtari, idListesi);
    await prefs.setStringList(_rafKayitlariAnahtari, jsonListesi);
  }

  /// Yerel olarak önbelleklenen kullanıcı profilini okur.
  static Future<KullaniciProfil?> kullaniciProfilGetir() async {
    final prefs = await _prefs();
    final hamJson = prefs.getString(_kullaniciProfilAnahtari);
    if (hamJson == null || hamJson.isEmpty) return null;

    try {
      final cozumlenmis = jsonDecode(hamJson);
      if (cozumlenmis is Map<String, dynamic>) {
        return KullaniciProfil.fromJson(cozumlenmis);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Kullanıcı profilini yerel depolamaya kaydeder.
  static Future<void> kullaniciProfilKaydet(KullaniciProfil profil) async {
    final prefs = await _prefs();
    await prefs.setString(_kullaniciProfilAnahtari, jsonEncode(profil.toJson()));
  }

  /// Çıkış yapıldığında aktif kullanıcı profil bilgisini temizler.
  static Future<void> kullaniciProfilTemizle() async {
    final prefs = await _prefs();
    await prefs.remove(_kullaniciProfilAnahtari);
  }
}
