<div align="center">

# 🧵 KLK Fason Takip

### Textile Contract Manufacturing & Cost Tracking Desktop Application

### Tekstil Fason Üretim, İplik Stoğu ve Cari Hesap Takip Masaüstü Uygulaması

[![Flutter](https://img.shields.io/badge/Flutter-Windows%20Desktop-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![SQLite](https://img.shields.io/badge/Database-SQLite%20Offline-003B57?logo=sqlite&logoColor=white)](https://www.sqlite.org)
[![Platform](https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?logo=windows&logoColor=white)]()

[🇬🇧 English](#-english-overview) • [🇹🇷 Türkçe](#-türkçe-genel-bakış)

</div>

---

## 🇬🇧 English Overview

**KLK Fason Takip** is a modern, fast, and 100% offline desktop application built with **Flutter** and **SQLite** for textile workshops and knitwear contract manufacturers (_fason atölyeleri_). It centralizes weekly production entries, raw yarn stock movements, customer payment ledgers, and one-click **PDF & Excel** reporting in a clean, distraction-free interface.

### ✨ Key Features

- **🏭 Production & Cost Management:**
  - Automatically calculates batch revenue based on **Piece Quantity**, **Production Minutes**, and **Minute Rate**.
  - Tracks exact yarn weight (`kg`) consumed per model and production batch.
  - Displays real-time summary cards for total pieces produced, total yarn consumed, and total accrued revenue.
- **🧶 Yarn Inventory & Stock Control:**
  - Separately logs **Incoming Yarn** deliveries and **Returned Yarn** records with date, yarn color/type, and weight (`kg`).
  - Dynamically computes net remaining yarn stock by deducting production usage and returns from incoming deliveries.
- **💰 Financial & Payment Ledger:**
  - Records partial or full client payments with payment type, description, and transaction date.
  - Automatically tracks **Total Accrued Fee**, **Total Collected**, and **Remaining Balance**.
- **📊 One-Click PDF & Excel Reporting:**
  - Generates three dedicated, print-ready reports: **Production List**, **Payment Summary**, and **Yarn Summary**.
  - **PDF Exports:** Crisp A4 tables with row enumeration, right-aligned currency/weight columns, automatic page numbering, and highlighted summary rows.
  - **Excel (`.xlsx`) Exports:** Cleanly formatted spreadsheets with styled headers, custom column widths, and bottom summary blocks ready for accounting.
- **💾 Local Storage & Automated Backups:**
  - Stores all records locally in SQLite without requiring an internet connection.
  - Supports one-click manual backups and structured local export folders (`PDF` & `Excel`).

---

## 🇹🇷 Türkçe Genel Bakış

**KLK Fason Takip**, tekstil ve triko fason atölyelerinin günlük/haftalık üretim süreçlerini, iplik giriş-iade stoklarını ve müşteri cari hesaplarını tek ekrandan hatasız yönetmesi için **Flutter** ve **SQLite** ile geliştirilmiş modern, hızlı ve tamamen çevrimdışı çalışan bir masaüstü uygulamasıdır.

### ✨ Temel Özellikler

- **🏭 Üretim ve Maliyet Takibi:**
  - Girilen **Adet**, **Dakika** ve **Ücret/Dk** bilgilerine göre toplam hak ediş tutarını otomatik hesaplar.
  - Her model ve parti için harcanan net iplik miktarını (`kg`) kayıt altına alır.
  - Üst özet kartlarıyla toplam üretilen adedi, kullanılan toplam ipliği ve toplam kazancı anlık gösterir.
- **🧶 İplik Stoğu ve Hareket Yönetimi:**
  - **Gelen İplik** ve **İade İplik** işlemlerini tarih, iplik rengi/türü ve kilo (`kg`) bazında ayrı ayrı takip eder.
  - Gelen iplikten üretimde kullanılan ve iade edilen miktarları otomatik düşerek net kalan iplik stoğunu hesaplar.
- **💰 Cari Hesap ve Tahsilat Takibi:**
  - Müşteriden alınan ödemeleri tarih, ödeme türü ve açıklama detaylarıyla kaydeder.
  - **Toplam Para**, **Alınan Para** ve **Kalan Para** bakiyesini anlık olarak günceller.
- **📊 Tek Tıkla PDF ve Excel Raporlama:**
  - **Üretim Listesi**, **Para Özeti** ve **İplik Özeti** için üç ayrı, bağımsız ve profesyonel rapor üretir.
  - **PDF Çıktıları:** Sıra numaralı (`No`), sağa hizalı tutar/kilo sütunlu, sayfa numaralı ve alt toplam satırı belirginleştirilmiş baskıya hazır A4 tablolar oluşturur.
  - **Excel (`.xlsx`) Çıktıları:** Muhasebe ve paylaşıma hazır başlık dolgulu, sütun genişlikleri ayarlı ve özet satırlı tablolar üretir.
- **💾 Yerel Veritabanı ve Güvenli Yedekleme:**
  - İnternet bağlantısına ihtiyaç duymadan tüm verileri bilgisayarda yerel SQLite veritabanında saklar.
  - Raporları düzenli `PDF` ve `Excel` alt klasörlerine kaydeder ve tek tıkla yedekleme imkânı sunar.

---

## 🛠️ Tech Stack / Kullanılan Teknolojiler

| Layer / Katman            | Technology / Teknoloji        |
| :------------------------ | :---------------------------- |
| **UI Framework**          | Flutter (Windows Desktop)     |
| **Language / Dil**        | Dart                          |
| **State Management**      | Riverpod (`flutter_riverpod`) |
| **Database / Veritabanı** | SQLite (`sqflite_common_ffi`) |
| **PDF Generation**        | `pdf` & `printing`            |
| **Excel Generation**      | `excel` & `intl`              |

---

## 🚀 Installation & Build / Kurulum ve Derleme

### 1. Run in Development Mode / Geliştirme Ortamında Çalıştırma

```bash
# Clone the repository / Depoyu klonlayın
git clone [https://github.com/MehmetAli-03/Textile-Production-Tracking-Cost-Calculation-Desktop-App.git](https://github.com/MehmetAli-03/Textile-Production-Tracking-Cost-Calculation-Desktop-App.git)

# Enter project directory / Proje dizinine girin
cd Textile-Production-Tracking-Cost-Calculation-Desktop-App

# Install dependencies / Bağımlılıkları yükleyin
flutter pub get

# Launch on Windows / Windows üzerinde çalıştırın
flutter run -d windows
```

lib/
├── core/
│ ├── database/ # SQLite connection, migrations & backup logic
│ ├── theme/ # Application color palette & typography
│ └── utils/ # Currency/weight formatters, PDF & Excel export services
├── shared/
│ └── widgets/ # Reusable KPI cards & side drawer components
└── features/
├── dashboard/ # Live financial & production summary providers
├── production/ # Weekly production tracking & cost calculation
├── yarn/ # Incoming/returned yarn logs & inventory providers
└── payments/ # Client payment ledger & balance tracking
