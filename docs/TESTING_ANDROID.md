# Checklist Pengujian Perangkat Android — RekanPabrik Mobile

Dokumen ini digunakan untuk mencatat hasil pengujian fungsional menyeluruh pada perangkat HP Android fisik sebelum pengumpulan akhir.

## Informasi Perangkat Uji

| Parameter | Keterangan |
| :--- | :--- |
| Model Perangkat | _Belum diisi_ |
| Versi Android | _Belum diisi_ |
| Resolusi Layar | _Belum diisi_ |
| Build / Branch | `fadhil` |
| Tanggal Pengujian | _Belum diisi_ |
| Penguji | Masagus Ahmad Fadhil (103022400042) |

---

## Skenario Pengujian

### A. Autentikasi & Sesi
| No | Skenario | Langkah Singkat | Hasil yang Diharapkan | Status | Catatan |
| :---: | :--- | :--- | :--- | :---: | :--- |
| 1 | Welcome & cek sesi | Buka ulang app setelah login | Langsung masuk ke beranda sesuai role | `[ ]` | |
| 2 | Login Pelamar (email/username) | Masuk menggunakan akun pelamar valid | Navigasi ke Beranda Pelamar | `[ ]` | |
| 3 | Login HRD (email/username) | Masuk menggunakan akun HRD valid | Navigasi ke Beranda HRD | `[ ]` | |
| 4 | Login gagal | Password salah / field kosong | Pesan error tampil dengan jelas | `[ ]` | |
| 5 | Register Pelamar & HRD | Daftar akun baru & coba email duplikat | Sukses jika baru, ditolak jika duplikat | `[ ]` | |
| 6 | Lupa Password | Ajukan email terdaftar | Validasi & umpan balik tampil | `[ ]` | |

### B. Modul Profil Pelamar & CV (Fokus Utama)
| No | Skenario | Langkah Singkat | Hasil yang Diharapkan | Status | Catatan |
| :---: | :--- | :--- | :--- | :---: | :--- |
| 7 | Ubah data profil | Edit nama, email, tentang saya → Simpan | Perubahan tersimpan & tetap tampil setelah reload | `[ ]` | |
| 8 | Validasi profil kosong | Kosongkan nama depan / email → Simpan | Muncul SnackBar peringatan, tidak menyimpan | `[ ]` | |
| 9 | Ubah foto profil | Pilih foto galeri/kamera → Simpan | Avatar terbarui di halaman profil | `[ ]` | |
| 10 | Validasi file CV bukan PDF / > 5 MB | Pilih file tidak valid pada Unggah CV | Ditolak dengan pesan error yang sesuai | `[ ]` | |
| 11 | Preview PDF CV sebelum unggah | Pilih PDF valid → ketuk **Preview PDF** | Isi dokumen PDF tampil dalam aplikasi, navigasi halaman berfungsi | `[ ]` | |
| 12 | Ganti / hapus pilihan PDF | Ketuk ikon hapus setelah memilih file | State kembali ke tampilan pilih file awal | `[ ]` | |
| 13 | Unggah CV & lihat dari Profil | Unggah PDF valid → ketuk nama CV di Profil | File tersimpan dan terbuka di `PdfPreviewPage` | `[ ]` | |
| 14 | Ganti password pelamar | Uji kosong, < 6 char, beda konfirmasi, lalu valid | Validasi tampil; password baru bisa dipakai login | `[ ]` | |
| 15 | Isolasi sesi saat logout | Logout lalu login ke akun pelamar lain | Data CV & profil tidak bocor antar akun | `[ ]` | |

### C. Lowongan, Lamaran & Mode Offline
| No | Skenario | Langkah Singkat | Hasil yang Diharapkan | Status | Catatan |
| :---: | :--- | :--- | :--- | :---: | :--- |
| 16 | Cari & simpan lowongan | Cari posisi, simpan, cek Lowongan Tersimpan | Daftar terfilter dan tersimpan sinkron | `[ ]` | |
| 17 | Kirim lamaran | Buka detail lowongan → Lamar Sekarang | Muncul di tab Diproses pada Riwayat Lamaran | `[ ]` | |
| 18 | Mode offline | Matikan WiFi/data lalu buka Beranda | Banner mode offline tampil dan cache terakhir terbaca | `[ ]` | |

### D. Sisi Perusahaan / HRD
| No | Skenario | Langkah Singkat | Hasil yang Diharapkan | Status | Catatan |
| :---: | :--- | :--- | :--- | :---: | :--- |
| 19 | Pasang & kelola lowongan | Tambah lowongan, tutup, buka lagi, hapus | Perubahan sinkron ke sisi pelamar | `[ ]` | |
| 20 | Tinjau pelamar | Buka daftar kandidat → Terima / Tolak | Status terbarui di Riwayat Lamaran pelamar | `[ ]` | |
| 21 | Ubah profil, logo, & password HRD | Perbarui data perusahaan & logo | Perubahan tersimpan dengan baik | `[ ]` | |

---

## Temuan Awal dari Review Screenshot Laporan Progress

Hal-hal berikut perlu diverifikasi ulang saat pengujian di HP Android:
1. Label menu bottom navigation HRD **"Pasang Lowongan"** terlihat terpotong menjadi `"Pasang Lowo..."` pada layar kecil.
2. Pada beberapa screenshot, label tipe pekerjaan (mis. *Paruh Waktu* vs *Penuh Waktu*) tampak berbeda antara daftar lowongan dan halaman detail/tersimpan.
3. Halaman **Detail Perusahaan** di sisi pelamar perlu dipastikan selalu menampilkan logo perusahaan yang diunggah HRD (bukan ikon gedung default).
4. Komponen `PdfPreviewPage` sudah disiapkan secara reusable sehingga nantinya juga dapat disambungkan ke halaman **Detail Pelamar HRD** (`lib/pages/hrd/detail_pelamar.dart`).
