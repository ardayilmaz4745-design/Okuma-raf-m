import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okuma_rafim/models/kitap.dart';
import 'package:okuma_rafim/models/raf_kaydi.dart';
import 'package:okuma_rafim/screens/giris_kayit_ekrani.dart';
import 'package:okuma_rafim/screens/kitap_detay_ekrani.dart';
import 'package:okuma_rafim/screens/rafim_ekrani.dart';

void main() {
  testWidgets(
    'Giriş/Kayıt ekranı form doğrulama ve SnackBar geri bildirimini test eder',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(home: GirisKayitEkrani(onBasariliGiris: (_) {})),
      );

      expect(find.byType(DropdownButton<String>), findsOneWidget);
      expect(find.byType(Checkbox), findsOneWidget);

      await tester.ensureVisible(find.text('Kayıt Ol ve Başla'));
      await tester.tap(find.text('Kayıt Ol ve Başla'));
      await tester.pump();

      expect(find.text('Lütfen adınızı ve soyadınızı girin.'), findsOneWidget);
      expect(find.text('Lütfen e-posta adresinizi girin.'), findsOneWidget);
      expect(find.text('Lütfen parolanızı girin.'), findsOneWidget);
      expect(
        find.text('Lütfen formdaki hatalı alanları düzeltin.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'KitapDetayEkrani Rafıma Ekle butonunu setState ile anında günceller',
    (WidgetTester tester) async {
      const kitap = Kitap(
        id: 'ol1',
        baslik: 'Suç ve Ceza',
        yazar: 'Fyodor Dostoyevski',
        tur: 'Klasik',
        sayfaSayisi: 672,
        aciklama: 'Raskolnikov\'un vicdan muhasebesini konu alan klasik roman.',
      );

      bool callbackCagrildi = false;

      await tester.pumpWidget(
        MaterialApp(
          home: KitapDetayEkrani(
            kitap: kitap,
            baslangictaRaftaMi: false,
            onRafDurumuDegistir: () {
              callbackCagrildi = true;
            },
          ),
        ),
      );

      expect(find.text('Rafıma Ekle'), findsOneWidget);
      expect(find.text('Suç ve Ceza'), findsAtLeastNWidgets(1));

      await tester.ensureVisible(find.text('Rafıma Ekle'));
      await tester.tap(find.text('Rafıma Ekle'));
      await tester.pump();

      expect(callbackCagrildi, isTrue);
      expect(find.text('Rafımdan Çıkar'), findsOneWidget);
      expect(find.text('"Suç ve Ceza" rafınıza eklendi.'), findsOneWidget);
    },
  );

  testWidgets('RafimEkrani boş raf durumunda bilgilendirici ekran gösterir', (
    WidgetTester tester,
  ) async {
    bool kesfetTiklandi = false;

    await tester.pumpWidget(
      MaterialApp(
        home: RafimEkrani(
          rafKayitlari: const <RafKaydi>[],
          onDurumGuncelle: (_, _) {},
          onSayfaGuncelle: (_, _) {},
          onKitapKaldir: (_) {},
          onKesfeteGit: () => kesfetTiklandi = true,
        ),
      ),
    );

    expect(find.text('Rafınız Henüz Boş'), findsOneWidget);
    await tester.tap(find.text('Kitap Keşfet'));
    expect(kesfetTiklandi, isTrue);
  });
}
