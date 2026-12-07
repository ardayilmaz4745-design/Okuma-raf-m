import 'package:flutter_test/flutter_test.dart';
import 'package:okuma_rafim/config/app_constants.dart';
import 'package:okuma_rafim/models/kitap.dart';
import 'package:okuma_rafim/models/raf_kaydi.dart';

void main() {
  group('Kitap modeli birim testleri', () {
    test(
      'Open Library JSON verisini doğru şekilde Kitap nesnesine dönüştürür',
      () {
        final json = {
          'key': '/works/OL12345W',
          'title': 'Dune',
          'author_name': ['Frank Herbert'],
          'first_publish_year': 1965,
          'number_of_pages_median': 412,
          'subject': ['Science Fiction', 'Classic'],
          'cover_i': 987654,
          'first_sentence': [
            'A beginning is the time for taking the most delicate care.',
          ],
        };

        final kitap = Kitap.fromJson(json);

        expect(kitap.id, 'OL12345W');
        expect(kitap.baslik, 'Dune');
        expect(kitap.yazar, 'Frank Herbert');
        expect(kitap.tur, 'Bilim Kurgu');
        expect(kitap.sayfaSayisi, 412);
        expect(kitap.yayinYili, 1965);
        expect(
          kitap.kapakUrl,
          'https://covers.openlibrary.org/b/id/987654-M.jpg',
        );
        expect(kitap.aciklama, contains('beginning'));
      },
    );

    test(
      'Eksik Open Library alanlarında güvenli varsayılan değerler kullanır',
      () {
        final kitap = Kitap.fromJson({'title': 'Adsız Eser'});

        expect(kitap.baslik, 'Adsız Eser');
        expect(kitap.yazar, 'Bilinmeyen Yazar');
        expect(kitap.sayfaSayisi, 240);
        expect(kitap.tur, 'Roman');
        expect(kitap.kapakUrl, isNull);
      },
    );
  });

  group('RafKaydi ve hedef hesaplama testleri', () {
    test('Sayfa ilerleme oranını ve yüzdesini doğru hesaplar', () {
      const kitap = Kitap(
        id: 'k1',
        baslik: 'Simyacı',
        yazar: 'Paulo Coelho',
        tur: 'Roman',
        sayfaSayisi: 200,
        aciklama: 'Bir çobanın yolculuğu.',
      );

      final kayit = RafKaydi(
        kitap: kitap,
        durum: OkumaDurumu.okunuyor,
        okunanSayfa: 50,
        eklenmeTarihi: DateTime(2026, 12, 1),
      );

      expect(kayit.ilerlemeOrani, 0.25);
      expect(kayit.ilerlemeYuzdesi, 25);
    });

    test('Aylık hedef metinlerini doğru sayısal hedefe dönüştürür', () {
      expect(AppConstants.hedefKitapSayisi('Ayda 1 kitap'), 1);
      expect(AppConstants.hedefKitapSayisi('Ayda 2 kitap'), 2);
      expect(AppConstants.hedefKitapSayisi('Ayda 4+ kitap'), 4);
    });
  });
}
