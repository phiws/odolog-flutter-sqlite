# OdoLog — Vehicle & Asset Maintenance Tracker

Aplikasi pencatatan perawatan kendaraan dan perangkat berbasis **Flutter** dengan penyimpanan lokal **SQLite (`sqflite` & `sqflite_common_ffi`)** secara offline.

## Fitur Utama
- **CRUD Lengkap:** Tambah, lihat, edit, dan hapus data unit maupun riwayat servis menggunakan *parameterized query*.
- **Persistensi & Mode Penyimpanan:** Pilihan mode simpan permanen (SQLite file) atau sementara (*in-memory*), lengkap dengan fitur reset data.
- **Migrasi Skema (`version: 2`):** Fitur *Pin* untuk menyematkan unit utama dan catatan servis penting ke urutan teratas.
- **Pencarian Real-Time (`LIKE`):** Filter riwayat servis berdasarkan jenis perawatan, bengkel, atau catatan.
- **Statistik Pengeluaran (`SUM` + `GROUP BY`):** Ringkasan akumulasi biaya perawatan per jenis servis.

## Cara Menjalankan
```bash
flutter pub get
flutter run -d windows
