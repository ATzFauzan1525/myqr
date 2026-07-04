# MyQR — Generate & Scan QR Code

Aplikasi Flutter **MyQR** yang menggabungkan fitur **generate** dan **scan QR Code**
dalam satu aplikasi, dengan menu pemilihan di halaman utama.

## Struktur Proyek

```
lib/
 ├─ main.dart                  # Entry point + tema aplikasi
 └─ pages/
     ├─ home_page.dart          # Menu utama: pilih Generate atau Scan
     ├─ generate_qr_page.dart   # Generate QR Code + Download ke galeri
     └─ scan_qr_page.dart       # Scan via kamera / upload gambar + freeze hasil
pubspec.yaml
```

## Cara Menjalankan

1. Buat project Flutter baru (jika belum ada):
   ```
   flutter create myqr
   ```
2. Salin isi folder `lib/` dan file `pubspec.yaml` dari paket ini ke project Anda
   (folder `pages/` ikut disalin ke dalam `lib/`).
3. Install dependency:
   ```
   flutter pub get
   ```
4. Jalankan aplikasi:
   ```
   flutter run
   ```

## Izin yang Dibutuhkan

**Android** — tambahkan di `android/app/src/main/AndroidManifest.xml`,
di dalam tag `<manifest>` (sebelum `<application>`):
```xml
<uses-permission android:name="android.permission.CAMERA" />

<!-- Diperlukan agar QR hasil generate bisa disimpan ke galeri (package: gal) -->
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"
    android:maxSdkVersion="28" />
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />

<!-- Diperlukan agar bisa memilih gambar dari galeri untuk di-scan (package: image_picker) -->
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"
    android:maxSdkVersion="32" />
```

## Mengganti Nama Aplikasi yang Tampil di HP (App Label)

Nama package (`myqr`) berbeda dengan nama yang tampil di home screen HP.
Agar ikon aplikasi menampilkan **"MyQR"**, ubah juga:

**Android** — `android/app/src/main/AndroidManifest.xml`:
```xml
<application
    android:label="MyQR"
    ...>
```

## Fitur

### Halaman Utama (`home_page.dart`)
- Menu dengan dua kartu pilihan: Generate QR Code dan Scan QR Code.
- Header bergradasi dan kartu menu bergaya modern (Material 3).

### Generate QR Code (`generate_qr_page.dart`)
- Input teks/URL/data bebas, preview QR Code langsung dalam kartu.
- Tombol **Salin Teks** ke clipboard.
- Tombol **Download** — merender QR Code menjadi gambar PNG resolusi tinggi
  (via `RepaintBoundary`) dan menyimpannya ke galeri perangkat (via package `gal`).

### Scan QR Code (`scan_qr_page.dart`)
- Kamera live dengan overlay viewfinder bersudut.
- Tombol **Upload Gambar QR Code** — memilih gambar dari galeri lalu
  memindainya menggunakan `MobileScannerController.analyzeImage()`.
- Tombol flash on/off untuk kondisi minim cahaya.
- **Freeze layar** setelah QR terdeteksi (baik dari kamera maupun upload):
  kamera dihentikan, layar diberi efek blur gelap, lalu muncul kartu hasil
  berisi gambar QR yang dipindai, teks/link hasil scan, tombol **Buka Tautan**
  (jika hasilnya berupa URL), **Salin**, dan **Scan Lagi**.

## Dependency

| Package         | Fungsi                                               | Versi   |
|-----------------|------------------------------------------------------|---------|
| qr_flutter      | Generate QR Code                                     | ^4.1.0  |
| mobile_scanner  | Scan QR Code via kamera & analisis gambar statis     | ^3.5.6  |
| image_picker    | Memilih gambar QR dari galeri untuk di-scan          | ^1.1.2  |
| gal             | Menyimpan gambar QR hasil generate ke galeri         | ^2.3.0  |
| url_launcher    | Membuka tautan hasil scan di browser/aplikasi lain   | ^6.3.0  |
| path_provider   | Utilitas path penyimpanan file sementara             | ^2.1.3  |
