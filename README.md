# Nutrivo — diyetisyen & danışman uygulaması

Flutter + Firebase. Tek uygulama, üç taraf: danışman, diyetisyen, admin. 21 dil.

> Durum: Flutter kodu henüz derlenmedi (yazıldığı ortamda Flutter SDK yoktu).
> Cloud Functions derlendi. Güvenlik kuralları emülatörde test edilmedi.

## Kurulum

```bash
# 1. Platform klasörlerini üret (lib/ ve pubspec.yaml korunur)
flutter create --org com.sirketin --project-name nutrivo --platforms android,ios .
rm test/widget_test.dart   # flutter create'in örnek testi, bu projede derlenmez

# 2. Paketler, çeviriler, kontroller
flutter pub get
flutter gen-l10n
flutter analyze
flutter test

dart run flutter_launcher_icons   # uygulama ikonu

# 3. Firebase
dart pub global activate flutterfire_cli
flutterfire configure
cd functions && npm install && cd ..
firebase deploy --only firestore,storage,functions
```

Firebase konsolunda:
- Authentication → Email/Password açık
- Firestore konumu **europe-west1 veya eur3** (fonksiyonlar europe-west1'de)
- Storage ve Cloud Functions için **Blaze** planı gerekir
- Storage kuralları Firestore'a bakar; ilk deploy'da sorulan izni onayla

Platform ayarları:
- Android: `minSdk` en az 23
- iOS: `Info.plist` içine `NSPhotoLibraryUsageDescription`; Xcode'da Push Notifications ve
  Background Modes → Remote notifications; Firebase'e APNs anahtarı yükle
- iOS `Info.plist` → `CFBundleLocalizations`: ar az bg de el en es fr it ja ka kk ko ky pt ru sv tr uk uz zh

## Otomatik kontrol (GitHub)

Projeyi GitHub'a gönderince `.github/workflows/check.yml` her push'ta Flutter analiz ve
testlerini, fonksiyon derlemesini ve güvenlik kuralı testlerini (`rules-test/`) çalıştırır. Hata çıkarsa Actions sekmesinde görünür.

## İlk admin

Uygulamadan normal bir hesap aç, sonra servis hesabı anahtarıyla:

```bash
cd functions
GOOGLE_APPLICATION_CREDENTIALS=/yol/serviceAccount.json node set-admin.js sen@mail.com
```

Çıkış yapıp tekrar girince admin paneli açılır. Anahtar dosyasını repoya koyma.

## Mimari

```
lib/core                      tema, ortak widget'lar, Firebase sağlayıcıları
lib/features/<özellik>/domain        entity + repository arayüzü (Firebase bilmez)
lib/features/<özellik>/data          Firebase implementasyonu
lib/features/<özellik>/presentation  ekranlar + Riverpod sağlayıcıları
functions/src                 bildirimler, ban, hesap silme
tool/strings.txt              tüm çeviriler (düzenle → python3 tool/gen_l10n.py)
```

Ekranlar repository arayüzüne bağlıdır; Firebase yerine başka bir şey koymak için
yalnızca `data` katmanı ve sağlayıcı değişir. Basit okuma/yazmalar için ayrı use case
sınıfı açılmadı; iş kuralları entity'lerde ve `test/domain_test.dart` ile test edilir.

## Akış

1. Diyetisyen kaydolur, profilini doldurur, diplomasını yükler.
2. Admin onaylar → diyetisyen Keşfet listesinde görünür, davet kodu çalışır.
3. Danışman sağlık formunu doldurup onay verir, istek gönderir.
4. Diyetisyen kabul eder → sohbet, öğün takibi, program ve randevu açılır.

## Bildirimler

Anlık: mesaj, bağlantı isteği/kabulü, öğün, öğün yorumu, yeni program, randevu durumu.
Zamanlı (kullanıcının yerel saati): 09:00 motivasyon, 14:00 öğle öğünü hatırlatması,
16:00 su hatırlatması, randevudan 24 saat önce. Ayarlardan kapatılabilir.

## PDF çıktısı

Program ekranındaki ve danışan ana sayfasındaki PDF düğmesi planın tamamını paylaşır
(kaydet, e-posta, mesaj, yazdır). Yazı tipleri ilk kullanımda Google Fonts'tan indirilir,
yani ilk PDF için internet gerekir. Emojiler PDF'e basılmaz. Arapça, Gürcüce, Çince,
Japonca ve Korece çıktıları gerçek cihazda gözle kontrol et.

## Yayın öncesi yapılacaklar

- Gizlilik politikası, kullanım şartları, KVKK/GDPR açık rıza metni (sağlık verisi)
- Çevirileri ana dili konuşanlara kontrol ettir (makine yardımıyla yazıldı)
- Güvenlik kurallarını emülatörde test et, App Check'i aç
- Saatlik fonksiyon tüm danışanları gezer; kullanıcı binleri aşınca Cloud Tasks'a böl
- Listelerde sayfalama (keşfet 200, kullanıcılar 200, mesajlar 200 ile sınırlı)
- Açılış ekranı, mağaza görselleri
- "Nutrivo" geçici ad: marka ve mağaza araması yap

## Sonraki fikirler

Uygulama içi ödeme/paket satışı, görüntülü görüşme, barkodla besin tarama,
Apple Health / Health Connect, fotoğraftan kalori tahmini.
