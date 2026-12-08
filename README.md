# SIMPUL Mobile

Aplikasi Flutter untuk dosen & mahasiswa, dibuat dari desain Figma **KIREI – RESERVASI › halaman KIOKU › section "Mobile Simpul"**.

- **Reservasi** (ruangan, kendaraan, GOR), **pengumuman**, dan **menu akun** memakai **data contoh** (`lib/data/repositories/dummy_data.dart`) sampai API Kirei tersambung.
- **Login, perekaman rapat, dan notulen** memakai **backend Kioku sungguhan** (folder `../Kioku`), dengan transkrip lewat **Gemini**.
- **Fitur penalti dinonaktifkan** (`AppConfig.penaltyEnabled = false` di `lib/core/config.dart`).

## Menjalankan

1. **Backend Kioku** (butuh Docker Desktop menyala). Isi `GEMINI_API_KEY` di `../Kioku/.env`, lalu dari folder `Kioku`:
   ```powershell
   docker compose up -d --build
   docker compose exec backend-api alembic upgrade head
   ```
2. **Emulator** (`flutter emulators --launch Medium_Phone`) atau **HP lewat USB** (USB debugging aktif).
3. Dari folder `simpul_mobile`, sambungkan port dan buat akun uji:
   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\siapkan_kioku.ps1
   ```
4. Jalankan aplikasi:
   ```powershell
   flutter run
   ```

Akun uji: `dosen@dosen.ac.id` / `123456`.

> `adb reverse` hilang setiap kabel dicabut atau emulator dinyalakan ulang. Jalankan lagi `tools\siapkan_kioku.ps1` (aman diulang).
>
> Skrip otomatis mendeteksi backend di port **8000** (folder `Kirei-Mobile/Kioku`) atau **8001** (folder `Reservasi + Kioku/Kioku`) dan mengarahkan `localhost:8000` di HP ke port tersebut.
>
> Untuk memakai alamat lain (mis. IP laptop di Wi-Fi):
> `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1`

## Alur Kioku di aplikasi

1. Reservasi **meeting room** dengan **Ringkasan Rapat ON** dan status **DISETUJUI**. Data contoh "Rapat Kerja DNCC" selalu dijadwalkan 5 menit dari saat aplikasi dibuka, jadi bisa langsung dicoba.
2. Mulai **10 menit sebelum rapat**, ketuk **Aktifkan Perekaman**. **HP merekam** (m4a/AAC) dan tetap merekam di latar belakang dengan notifikasi "Kioku sedang merekam".
3. Setelah jadwal berakhir, muncul banner hitung mundur. Rekaman **berhenti otomatis 15 menit** setelah jadwal.
4. **Selesaikan Rekaman**: aplikasi membuat meeting di Kioku (`POST /meetings/`), mengunggah audio (`POST /meetings/:id/recording`), lalu mengecek `GET /meetings/:id/recording/status` setiap 3 detik.
5. Tab **Kioku** menampilkan notulen: ringkasan, poin keputusan, action items, transkrip, pemutar audio, serta unduhan notulen PDF, transkrip PDF, dan audio.

Kalau unggahan gagal (mis. server mati), file tetap tersimpan di HP. Unggah ulang lewat tombol **Unggah Rekaman** di detail reservasi.

## Struktur

```
lib/
  core/        config, tema (warna & Poppins), widget bersama
  data/        model, klien API Kioku (dio), penyimpanan lokal, data contoh
  features/
    auth/          splash, login, lupa sandi
    home/          beranda
    reservation/   daftar (Aktif/Draft/Riwayat), detail, form ruangan/kendaraan/GOR
    kioku/         perekaman, proses unggah, daftar & detail notulen
    announcement/  pengumuman
    account/       akun, profil, ubah sandi, hubungi kami, FAQ
    status/        halaman error & status (504, 404, maintenance, berhasil, kedaluwarsa)
  app_router.dart  rute (go_router) + navigasi bawah
assets/figma/  ikon & ilustrasi yang diekspor dari Figma
```

State management: Riverpod. Untuk mengganti data contoh ke API Kirei, cukup ubah `ReservationsController` (`lib/features/reservation/reservation_controller.dart`). Tampilan tidak perlu diubah.
