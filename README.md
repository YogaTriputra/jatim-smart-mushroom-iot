# JaTim (Jamur TiraM) — Smart Mushroom IoT App

**JaTim (Jamur TiraM)** adalah aplikasi mobile berbasis **Flutter** yang terintegrasi dengan perangkat **IoT (ESP32 + DHT22)** untuk memantau suhu dan kelembapan kumbung jamur tiram putih (*Pleurotus ostreatus*) secara *real-time*, mengendalikan aktuator otomatis, mengelola siklus batch baglog, mencatat hasil panen, serta menyediakan konsultasi budidaya berbasis AI (**Miko AI Assistant**).

---

## Fitur Utama

- **Monitoring Kumbung Real-Time:** Memantau suhu (°C, target aman `24–28,5°C`) dan kelembapan (% RH, target optimal `80–90%`) melalui Firebase Realtime Database, lengkap dengan grafik tren (`fl_chart`), halaman riwayat + ekspor CSV, serta penanganan status *Offline* (menampilkan `—` dan mengunci kontrol jarak jauh).
- **Kontrol Perangkat & Ambang Batas:** Mengelola mode operasi **Otomatis / Manual** (dengan konfirmasi peringatan) untuk aktuator *Mist Maker* dan *Exhaust Fan* serta validasi ambang batas kelembapan ESP32.
- **Budidaya & Siklus Batch Baglog (*Offline-First*):** CRUD data batch baglog yang tersimpan lokal di **SQLite** dan dapat disinkronkan ke Firebase (`SyncService`) saat terhubung ke internet.
- **Catat Panen & Dokumentasi Kamera:** Pencatatan bobot panen (kg), sortir kualitas (Grade A/B/C), grafik distribusi kualitas, serta lampiran foto dari kamera/galeri (`image_picker`).
- **Miko AI Assistant Interaktif:** Asisten konsultasi budidaya berbasis **Gemini API** dengan panggung karakter animasi 2D (`MikoAnimatedStage`) yang membaca konteks kondisi sensor kumbung terkini.
- **Notifikasi, Detail Perangkat, & Mode Demo:** Halaman log peringatan/gangguan, info spesifikasi pin GPIO ESP32 (`D4`, `D18`, `D19`), serta **Mode Demo** agar aplikasi tetap dapat diuji tanpa perangkat IoT fisik.

---

## Tech Stack

- **Mobile Framework:** Flutter & Dart
- **IoT Hardware:** ESP32, Sensor DHT22, Mist Maker, Exhaust Fan
- **Database & Cloud:**
  - **SQLite (`sqflite`)** — Penyimpanan lokal (*offline-first*)
  - **Firebase Realtime Database** — Telemetri sensor *real-time* & sinkronisasi cloud
  - **Firebase Authentication** — Manajemen akun pengguna
  - **SharedPreferences** — Preferensi aplikasi
- **AI Integration:** Gemini API (REST API via `http`)

---

## Struktur Folder (`lib/`)

```text
lib/
├── core/                  # Konstanta & tema aplikasi (AppColors, AppTheme)
├── models/                # Model data (Batch, Harvest, Sensor, Actuator)
├── providers/             # State management (IotProvider, BudidayaProvider, MikoProvider)
├── screens/               # Halaman UI (Login, Pantau, Riwayat, Kontrol, Budidaya, Miko, Pengaturan, Notifikasi, Detail Perangkat)
├── services/              # DatabaseHelper (SQLite), FirebaseIotService, SyncService, MikoAiService
├── widgets/               # Komponen UI (MikoAnimatedStage, MikoAvatar, TypingBubble)
├── firebase_options.dart  # Konfigurasi FlutterFire
└── main.dart              # Entry point & inisialisasi Firebase
```

---

## Cara Menjalankan Proyek

1. **Clone repository:**
   ```bash
   git clone https://github.com/YogaTriputra/jatim-smart-mushroom-iot.git
   cd jatim-smart-mushroom-iot
   ```
2. **Install dependencies:**
   ```bash
   flutter pub get
   ```
3. **Konfigurasi Firebase (opsional jika mengganti project):**
   - Konfigurasi Firebase saat ini sudah tersedia di `lib/firebase_options.dart`. Jika ingin menghubungkan ke project Firebase milik sendiri, jalankan:
     ```bash
     dart pub global run flutterfire_cli:flutterfire configure
     ```
4. **Jalankan aplikasi:**
   - Dengan Gemini API Key (untuk respons AI penuh):
     ```bash
     flutter run --dart-define=GEMINI_API_KEY=API_KEY_GEMINI_ANDA
     ```
   - Atau jalankan langsung tanpa API Key (Miko AI & sensor tetap dapat diuji lewat tombol **"Jelajahi mode demo"** di halaman Login):
     ```bash
     flutter run
     ```

---

## Tim Pengembang

**Kelompok Pasukan Rongawi Kuno** — Kelas `25S1IF02`  
Program Studi Informatika, Fakultas Ilmu Komputer  
**Universitas Amikom Yogyakarta** (Mata Kuliah Pemrograman Mobile — ST407)

| Nama | NIM |
|---|---|
| Bernardus Mariotanalan Wihanaputra | 25.11.6352 |
| Yoga Setia Triputra | 25.11.6394 |
| Alvin Nur Rohman | 25.11.6362 |
| Nadzifah Anindya Noor Zakiah | 25.11.6385 |

*Dosen Pengampu: Bayu Setiaji, M.Kom.*
