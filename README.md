# HealTrack – Kişisel Sağlık Takip Uygulaması

**HealTrack**, Flutter ve Firebase teknolojileri kullanılarak geliştirilmiş,  
**hasta – doktor – hasta yakını** etkileşimini dijital ortamda güvenli ve düzenli şekilde yöneten  
**mobil sağlık takip uygulamasıdır**.

Uygulama; sağlık verilerinin yönetimi, randevu ve ilaç takibi, acil durum bildirimleri  
ve hasta–doktor iletişimini tek bir platformda toplamayı amaçlar.

---

## Projenin Amacı

- Bireylerin sağlık verilerini **dijital, güvenli ve düzenli** biçimde saklamasını sağlamak
- Hasta ve doktor arasındaki iletişimi **daha hızlı ve sistematik** hale getirmek
- Acil durumlarda **konum bilgisiyle birlikte hızlı bildirim** mekanizması sunmak
- İlaç ve randevu hatırlatmaları ile **tedaviye uyumu artırmak**

---

## Kullanıcı Rolleri

### Hasta
- Sisteme kayıt olabilir ve giriş yapabilir
- Kişisel sağlık bilgilerini yönetebilir  
  (kan grubu, alerjiler, kronik hastalıklar, kullanılan ilaçlar)
- İlaç takibi yapabilir ve bildirim alabilir
- Randevu bilgilerini ekleyip takip edebilir
- Acil durum butonu ile:
  - 112’yi aratabilir
  - Konum bilgisiyle birlikte yakınlarına bildirim gönderebilir
- Kayıtlı doktorlarını görüntüleyebilir

---

### Doktor
- Sisteme kayıt olabilir ve giriş yapabilir
- Hastalarını özel ID/kod sistemi ile ekleyebilir
- Hastaların sağlık bilgilerini görüntüleyebilir
- Randevu ve sağlık raporları ekleyebilir
- Hastalara ilaç ve tedavi bilgileri tanımlayabilir

---

### Hasta Yakını
- Hastaya özel oluşturulan kod ile sisteme dahil olabilir
- Hastanın:
  - Acil durum bildirimlerini
  - Konum bilgilerini
  - Temel sağlık bilgilerini
  görüntüleyebilir
- Acil durumlarda **anlık push bildirim** alır

---

## Kullanılan Teknolojiler

### Mobil Geliştirme
- **Flutter** – Çapraz platform mobil uygulama
- **Dart** – Flutter uygulama dili

### Backend & Servisler
- **Firebase Authentication** – Kullanıcı doğrulama
- **Firebase Realtime Database** – Gerçek zamanlı veri yönetimi
- **Firebase Storage** – Rapor ve dosya saklama
- **Firebase Cloud Messaging (FCM)** – Push bildirimler
- **Flutter Local Notifications** – İlaç ve randevu hatırlatmaları

### Diğer
- **Geolocator** – Konum paylaşımı
- **Google Calendar API** – Randevu yönetimi
- **Flutter Barcode Scanner** – İlaç barkod okuma (opsiyonel)

---

## Uygulama Mimarisi

- **Rol bazlı erişim kontrolü**
- Firebase tabanlı backend mimarisi
- Gerçek zamanlı veri senkronizasyonu
- Modüler ve sürdürülebilir Flutter proje yapısı

---

## Kurulum ve Çalıştırma

### Gereksinimler
- Flutter SDK
- Android Studio veya VS Code
- Firebase hesabı

### Kurulum
```bash
flutter pub get
flutter run
