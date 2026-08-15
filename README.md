<div align="center">

<h1>
  <img src="https://img.shields.io/badge/النظرات-Al--Nazarat%20Optics-C9A84C?style=for-the-badge&labelColor=0A1628&color=C9A84C" alt="Al-Nazarat Optics" height="40"/>
</h1>

<h3>🔭 Al-Nazarat Optics — Smart Optics Shop Management System</h3>

<p>
  A complete, professional, fully offline Android app built with Flutter for managing an optics shop — patients, prescriptions, frames, lenses, orders, inventory, receipts, and more.
</p>

<br/>

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev)
[![SQLite](https://img.shields.io/badge/SQLite-Offline%20DB-003B57?style=flat-square&logo=sqlite&logoColor=white)](https://www.sqlite.org)
[![Android](https://img.shields.io/badge/Android-SDK%2021+-3DDC84?style=flat-square&logo=android&logoColor=white)](https://developer.android.com)
[![License](https://img.shields.io/badge/License-MIT-C9A84C?style=flat-square)](LICENSE)

<br/>

## ⬇️ Download APK

<a href="https://github.com/faizan-haider5/Al_Nazrat_Optics/releases/latest/download/al-nazarat-optics.apk">
  <img src="https://img.shields.io/badge/⬇%20Download%20APK-Latest%20Release-C9A84C?style=for-the-badge&labelColor=0A1628" alt="Download APK" height="45"/>
</a>

> **Note:** Enable "Install from Unknown Sources" in your Android settings before installing.

<br/>

---

</div>

## 📸 Screenshots

> *(Add your screenshots here by dragging images into this section on GitHub)*

| Login | Dashboard | Token Queue |
|-------|-----------|-------------|
| ![Login](screenshots/login.png) | ![Dashboard](screenshots/dashboard.png) | ![Queue](screenshots/queue.png) |

| Examination | Receipt | Inventory |
|-------------|---------|-----------|
| ![Exam](screenshots/exam.png) | ![Receipt](screenshots/receipt.png) | ![Inventory](screenshots/inventory.png) |

---

## ✨ Features

### 👤 Multi-Role Authentication (Offline)
- **Admin** — Full access to all modules
- **Doctor** — Examination screen only (PIN login)
- **Receptionist** — Token generation & patient registration
- SHA-256 password hashing stored in local SQLite
- Auto-logout after inactivity

### 🎫 Token & Queue Management
- Auto-generated tokens in format `NZR-YYYY-XXXX`
- Real-time queue status: **Waiting → With Doctor → With Admin → Done**
- Daily token reset with one tap
- Printable/shareable token slip (PDF)

### 🏥 Doctor Examination Module
- Full eye prescription form — SPH, CYL, AXIS, ADD, PD (both eyes)
- Diagnosis chips: Myopia, Hyperopia, Astigmatism, Presbyopia
- Doctor notes & recommendations
- One-tap prescription submission to admin

### 👓 Frame & Lens Selection
- Browse frame catalog with filters (Rimless, Half-rim, Full-rim, Kids, Sports)
- Lens type selector: Single Vision, Bifocal, Progressive, Photochromic, Blue Cut
- Lens materials: CR-39, Polycarbonate, Hi-Index 1.67/1.74, Trivex
- Coating options: AR, UV400, Scratch Resistant, Hydrophobic, Blue Light Filter

### 🧾 Receipt & Invoice Generation
- Professional PDF receipt with "النظرات" branded header
- Shows: token, patient name, full prescription, frame & lens, pricing breakdown
- Advance paid / balance due tracking
- Share instantly via WhatsApp or any app

### 📦 Inventory Management
- Frames stock with brand, model, shape, color, material, gender target
- Lens stock with power range, coatings, expiry
- Low stock alerts (Red < 2, Amber 2–5, Green > 5)
- Add / Edit / Delete with swipe actions

### 💰 Orders Management
- Filter by: All / Pending / Ready / Delivered / Cancelled
- Full order details with patient info, prescription, frame & lens summary
- Mark as Ready / Delivered / Paid

### 👥 Patient History
- Search by name or phone
- Full visit history per patient
- All past prescriptions and receipts

### 📊 Reports & Analytics
- Daily, weekly, monthly revenue charts (bar chart)
- Lens types distribution (pie chart)
- Top selling frames
- Export reports as PDF

### ⚙️ Settings
- Editable shop info (used on all receipts)
- Change Admin password / Doctor PIN
- Token prefix & daily reset settings
- Data backup / restore (JSON export)
- Receipt footer customization

---

## 🎨 Design System

| Element | Value |
|---------|-------|
| Primary Color | Deep Navy `#0A1628` |
| Accent Color | Rich Gold `#C9A84C` |
| Background | Soft Off-White `#F5F6FA` |
| Typography | Playfair Display + Poppins + Cairo (Arabic) |
| Icons | Lucide Icons (outlined style) |
| DB | SQLite via `sqflite` — 100% offline |

---

## 🗄️ Database Schema

```
users          — id, username, password_hash, role, pin
patients       — id, full_name, age, gender, phone, address
visits         — id, patient_id, token_number, status, visit_type, notes
prescriptions  — id, visit_id, R/L: sph, cyl, axis, add, pd, diagnosis
frames         — id, name, brand, model, shape, color, material, price, stock_qty
lenses         — id, type, material, brand, coating, power_range, price, stock_qty
orders         — id, visit_id, frame_id, lens_id, totals, advance, balance, status
settings       — key, value (app-wide configuration store)
```

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK `3.x` or above
- Android Studio or VS Code with Flutter extension
- Android device or emulator (SDK 21+)

### Installation

```bash
# 1. Clone the repository
git clone https://github.com/faizan-haider5/Al_Nazrat_Optics.git

# 2. Navigate into the project
cd Al_Nazrat_Optics

# 3. Install dependencies
flutter pub get

# 4. Run the app
flutter run
```

### Build APK

```bash
flutter build apk --release
```
Output: `build/app/outputs/flutter-apk/app-release.apk`

---

## 📦 Packages Used

| Package | Purpose |
|---------|---------|
| `sqflite` | Local SQLite database |
| `path_provider` | File system access |
| `pdf` | PDF receipt generation |
| `printing` | PDF print & share |
| `share_plus` | Share files via apps |
| `fl_chart` | Revenue & analytics charts |
| `google_fonts` | Poppins, Playfair Display, Cairo |
| `shimmer` | Loading skeleton screens |
| `flutter_animate` | Smooth UI animations |
| `crypto` | Password hashing (SHA-256) |
| `intl` | Date & currency formatting |
| `lucide_icons` | Outlined icon set |

---

## 📱 Patient Workflow

```
Patient Arrives
      ↓
[1]  Token Generated  →  NZR-2026-XXXX
      ↓
[2]  Patient Registered  →  Name, Age, Phone, Visit Type
      ↓
[3]  Doctor Examines  →  SPH / CYL / AXIS / ADD / PD
      ↓
[4]  Prescription Sent to Admin
      ↓
[5]  Frame Selected from Catalog
      ↓
[6]  Lens Type + Coating Chosen
      ↓
[7]  PDF Receipt Generated & Shared
      ↓
[8]  Order Tracked → Ready → Delivered ✅
```

---

## 🔐 Default Credentials

| Role | Username | Password / PIN |
|------|----------|----------------|
| Admin | `admin` | `admin123` |
| Doctor | *(PIN only)* | `123456` |

> ⚠️ Change these immediately after first login from the Settings screen.

---

## 📁 Project Structure

```
lib/
├── main.dart
├── core/
│   ├── database/        # SQLite helpers & DAOs
│   ├── models/          # Data models
│   └── theme/           # Colors, fonts, styles
├── features/
│   ├── auth/            # Login screens & auth logic
│   ├── dashboard/       # Admin home & summary cards
│   ├── tokens/          # Token generation & queue
│   ├── patients/        # Patient registration & history
│   ├── examination/     # Doctor exam form
│   ├── frames/          # Frame catalog & selection
│   ├── lenses/          # Lens selection
│   ├── orders/          # Order management
│   ├── inventory/       # Stock management
│   ├── receipts/        # PDF generation
│   ├── reports/         # Analytics & charts
│   └── settings/        # App settings
└── shared/
    ├── widgets/         # Reusable UI components
    └── utils/           # Helpers, formatters
```

---

## 🤝 Contributing

Contributions are welcome! Please open an issue first to discuss what you'd like to change.

1. Fork the repo
2. Create your branch: `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m 'Add some feature'`
4. Push to the branch: `git push origin feature/your-feature`
5. Open a Pull Request

---

## 👨‍💻 Developer

**Faizan Haider**
- GitHub: [@faizan-haider5](https://github.com/faizan-haider5)
- Project: [Al_Nazrat_Optics](https://github.com/faizan-haider5/Al_Nazrat_Optics)

*Computer Science Student — Government College University Faisalabad (Chiniot Campus)*

---

## 📄 License

This project is licensed under the [MIT License](LICENSE).

---

<div align="center">

<br/>

**النظرات — We Care For Your Vision** 👓

<img src="https://img.shields.io/badge/Made%20with-Flutter-02569B?style=flat-square&logo=flutter" />
&nbsp;
<img src="https://img.shields.io/badge/Built%20for-Android-3DDC84?style=flat-square&logo=android" />
&nbsp;
<img src="https://img.shields.io/badge/Database-SQLite-003B57?style=flat-square&logo=sqlite" />

</div>
