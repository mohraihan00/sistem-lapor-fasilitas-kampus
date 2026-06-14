# Lapor Unila — Sistem Pelaporan Kerusakan Fasilitas Kampus

Aplikasi Flutter + Firebase (Cloud Firestore & Firebase Storage) untuk pelaporan
kerusakan fasilitas di Universitas Lampung.

## Struktur File

```
lib/
 ├─ main.dart            # Init Firebase + cek sesi (bypass login)
 ├─ login_page.dart      # Halaman login + WebView SSO Unila
 ├─ home_page.dart       # Form pelaporan (mahasiswa)
 └─ admin_dashboard.dart # Dashboard monitoring real-time (admin)
android/app/src/main/AndroidManifest.xml  # Izin kamera, GPS, internet
pubspec.yaml
```

## Langkah Setup

1. **Buat project Flutter** (jika belum):
   ```bash
   flutter create lapor_unila
   ```
   Lalu salin folder `lib/`, `pubspec.yaml`, dan permission `AndroidManifest.xml`.

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

3. **Hubungkan ke Firebase** (paling mudah pakai FlutterFire CLI):
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Ini membuat `lib/firebase_options.dart`. Setelah itu, di `main.dart` aktifkan:
   ```dart
   import 'firebase_options.dart';
   await Firebase.initializeApp(
     options: DefaultFirebaseOptions.currentPlatform,
   );
   ```

4. **Aktifkan layanan di Firebase Console**:
   - Cloud Firestore (mode production / test).
   - Firebase Storage.

5. **Tambahkan logo** Unila di `assets/images/logo_unila.png`
   (sudah didaftarkan di `pubspec.yaml`).

6. **Min SDK Android**: `geolocator` & `firebase` butuh `minSdkVersion >= 21`.
   Pastikan di `android/app/build.gradle`:
   ```gradle
   defaultConfig {
       minSdkVersion 23
   }
   ```

7. **Jalankan**:
   ```bash
   flutter run
   ```

## Alur Aplikasi

- **main.dart** mengecek `SharedPreferences`. Jika key `npm` sudah ada →
  langsung ke `HomePage` (bypass login). Jika belum → `LoginPage`.
- **login_page.dart**: tombol *Login via SSO Unila* membuka WebView ke
  `https://sso.unila.ac.id/login`. `NavigationDelegate` memantau redirect; bila
  URL diawali `https://wawai-app.local/callback`, parameter `npm` & `nama`
  diekstrak, disimpan ke `SharedPreferences`, lalu masuk ke `HomePage`.
- **home_page.dart**: form deskripsi + ambil foto (kamera) → kirim laporan:
  ambil GPS → upload foto ke Storage `laporan_foto/` → simpan ke Firestore
  koleksi `reports`.
- **admin_dashboard.dart**: `StreamBuilder` menampilkan koleksi `reports`
  real-time dalam bentuk Card.

## Struktur Dokumen Firestore (koleksi `reports`)

| Field                 | Tipe       |
|-----------------------|------------|
| `npm_pelapor`         | String     |
| `nama_pelapor`        | String     |
| `deskripsi_kerusakan` | String     |
| `foto_url`            | String     |
| `latitude`            | double     |
| `longitude`           | double     |
| `timestamp`           | Timestamp  |

## Security Rules (untuk pengembangan / demo)

> Aturan di bawah **terbuka** dan hanya untuk demo UAS. Untuk produksi gunakan
> Firebase Authentication dan batasi akses.

**Firestore** (`firestore.rules`):
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /reports/{doc} {
      allow read, write: if true; // DEMO ONLY
    }
  }
}
```

**Storage** (`storage.rules`):
```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /laporan_foto/{file} {
      allow read, write: if true; // DEMO ONLY
    }
  }
}
```

## Catatan

- Format tanggal memakai locale `id_ID`. Jika muncul error locale, panggil
  `initializeDateFormatting('id_ID')` dari paket `intl` di `main()`,
  atau hapus argumen locale pada `DateFormat`.
- Untuk membedakan peran mahasiswa vs admin, halaman dashboard dapat diakses
  dari ikon di AppBar `HomePage`. Pada implementasi nyata, batasi berdasarkan
  peran akun SSO.
