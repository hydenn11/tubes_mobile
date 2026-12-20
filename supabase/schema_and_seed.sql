-- ============================================================================
-- REKANPABRIK MOBILE - SUPABASE POSTGRESQL SCHEMA & INITIAL SEED DATA
-- Cara Pakai:
-- 1. Buka Dashboard Supabase -> SQL Editor -> New Query
-- 2. Copy-paste seluruh isi file ini lalu klik tombol "Run"
-- ============================================================================

-- 1. TABEL PERUSAHAAN (PROFIL PABRIK / INDUSTRI)
CREATE TABLE IF NOT EXISTS public.perusahaan (
  id_perusahaan BIGSERIAL PRIMARY KEY,
  nama TEXT NOT NULL,
  nama_perusahaan TEXT NOT NULL,
  email_kontak TEXT,
  about TEXT DEFAULT 'Perusahaan industri manufaktur mitra RekanPabrik.',
  alamat TEXT DEFAULT 'Kawasan Industri, Indonesia',
  profile_pict TEXT DEFAULT 'assets/img/logoRekanPabrik.png',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. TABEL AKUN HRD (KREDENSIAL LOGIN HRD PERUSAHAAN)

CREATE TABLE IF NOT EXISTS public.akun_hrd (
  id_akun_hrd BIGSERIAL PRIMARY KEY,
  id_perusahaan BIGINT NOT NULL REFERENCES public.perusahaan(id_perusahaan) ON DELETE CASCADE,
  username TEXT UNIQUE NOT NULL,
  email TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. TABEL PELAMAR (PROFIL & KREDENSIAL PENCARI KERJA)
CREATE TABLE IF NOT EXISTS public.pelamar (
  id_pelamar BIGSERIAL PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,
  email TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  first_name TEXT NOT NULL,
  last_name TEXT NOT NULL DEFAULT '',
  about TEXT DEFAULT 'Pencari kerja industri manufaktur & pabrik.',
  alamat TEXT DEFAULT 'Indonesia',
  phone TEXT DEFAULT '081234567890',
  profile_pict TEXT DEFAULT 'assets/img/defaultPict.png',
  cv_file_name TEXT,
  cv_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. TABEL LOWONGAN PEKERJAAN (POSTINGAN HRD)
CREATE TABLE IF NOT EXISTS public.post_pekerjaan (
  id_post_pekerjaan BIGSERIAL PRIMARY KEY,
  id_perusahaan BIGINT NOT NULL REFERENCES public.perusahaan(id_perusahaan) ON DELETE CASCADE,
  posisi TEXT NOT NULL,
  lokasi TEXT NOT NULL,
  tipe TEXT NOT NULL DEFAULT 'Penuh Waktu',
  gaji TEXT NOT NULL DEFAULT 'Rp 5.2 - 6.5 Juta',
  bidang TEXT NOT NULL DEFAULT 'Manufaktur & Pabrik',
  job_details TEXT NOT NULL,
  requirements TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'tersedia',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. TABEL LAMARAN PEKERJAAN (RELASI PELAMAR <-> LOWONGAN)
CREATE TABLE IF NOT EXISTS public.lamaran_pekerjaan (
  id_lamaran_pekerjaan BIGSERIAL PRIMARY KEY,
  id_pelamar BIGINT NOT NULL REFERENCES public.pelamar(id_pelamar) ON DELETE CASCADE,
  id_post_pekerjaan BIGINT NOT NULL REFERENCES public.post_pekerjaan(id_post_pekerjaan) ON DELETE CASCADE,
  status_lamaran TEXT NOT NULL DEFAULT 'diproses',
  link_cv TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_lamaran_pelamar_lowongan UNIQUE (id_pelamar, id_post_pekerjaan)
);

-- 6. TABEL LOWONGAN TERSIMPAN / BOOKMARK
CREATE TABLE IF NOT EXISTS public.saved_jobs (
  id_saved_jobs BIGSERIAL PRIMARY KEY,
  id_pelamar BIGINT NOT NULL REFERENCES public.pelamar(id_pelamar) ON DELETE CASCADE,
  id_post_pekerjaan BIGINT NOT NULL REFERENCES public.post_pekerjaan(id_post_pekerjaan) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_saved_pelamar_lowongan UNIQUE (id_pelamar, id_post_pekerjaan)
);

-- INDEX UNTUK PERFORMA QUERY
CREATE INDEX IF NOT EXISTS idx_post_pekerjaan_perusahaan ON public.post_pekerjaan(id_perusahaan);
CREATE INDEX IF NOT EXISTS idx_lamaran_pelamar ON public.lamaran_pekerjaan(id_pelamar);
CREATE INDEX IF NOT EXISTS idx_lamaran_post ON public.lamaran_pekerjaan(id_post_pekerjaan);
CREATE INDEX IF NOT EXISTS idx_saved_jobs_pelamar ON public.saved_jobs(id_pelamar);

-- ============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES UNTUK AKSES CLIENT MOBILE
-- ============================================================================
ALTER TABLE public.perusahaan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.akun_hrd ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pelamar ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.post_pekerjaan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lamaran_pekerjaan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saved_jobs ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE
  tbl TEXT;
BEGIN
  FOREACH tbl IN ARRAY ARRAY[
    'perusahaan',
    'akun_hrd',
    'pelamar',
    'post_pekerjaan',
    'lamaran_pekerjaan',
    'saved_jobs'
  ]
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS "allow_all_%s" ON public.%I;', tbl, tbl);
    EXECUTE format(
      'CREATE POLICY "allow_all_%s" ON public.%I FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);',
      tbl, tbl
    );
  END LOOP;
END $$;

-- ============================================================================
-- STORAGE BUCKETS UNTUK FOTO PROFIL / LOGO & DOKUMEN CV (PDF)
-- ============================================================================
INSERT INTO storage.buckets (id, name, public)
VALUES
  ('avatars', 'avatars', true),
  ('cv_documents', 'cv_documents', true)
ON CONFLICT (id) DO UPDATE SET public = true;

DROP POLICY IF EXISTS "public_avatars_access" ON storage.objects;
CREATE POLICY "public_avatars_access"
  ON storage.objects FOR ALL TO anon, authenticated
  USING (bucket_id IN ('avatars', 'cv_documents'))
  WITH CHECK (bucket_id IN ('avatars', 'cv_documents'));

-- ============================================================================
-- DATA AWAL (SEED DATA) INDUSTRI MANUFAKTUR REKANPABRIK
-- Catatan: Semua akun seed memakai password: password123
-- ============================================================================

INSERT INTO public.perusahaan (id_perusahaan, nama, nama_perusahaan, email_kontak, about, alamat, profile_pict)
VALUES
  (1, 'PT Astra Otoparts Tbk', 'PT Astra Otoparts Tbk', 'hrd@astraotoparts.co.id', 'Perusahaan manufaktur terkemuka di Indonesia yang memproduksi berbagai komponen suku cadang otomotif presisi tinggi.', 'Kawasan Industri GIIC Cikarang, Jawa Barat', 'assets/img/logoRekanPabrik.png'),
  (2, 'PT Toyota Motor Manufacturing', 'PT Toyota Motor Manufacturing Indonesia', 'hrd@toyota.co.id', 'Pabrik perakitan otomotif global dan manufaktur mesin kendaraan dengan standar teknologi manufaktur modern.', 'Kawasan Industri KIIC Karawang, Jawa Barat', 'assets/img/logoRekanPabrik.png'),
  (3, 'PT Mayora Indah Tbk', 'PT Mayora Indah Tbk', 'hrd@mayora.co.id', 'Salah satu kelompok usaha manufaktur produk konsumen (FMCG) terbesar yang memproduksi makanan olahan dan biskuit.', 'Kawasan Industri Balaraja, Tangerang, Banten', 'assets/img/logoRekanPabrik.png'),
  (4, 'PT Krakatau Steel Tbk', 'PT Krakatau Steel (Persero) Tbk', 'hrd@krakatausteel.com', 'Produsen baja terpadu terbesar di Indonesia yang memproduksi baja lembaran panas, pipa baja industri, dan konstruksi.', 'Kawasan Industri Krakatau, Cilegon, Banten', 'assets/img/logoRekanPabrik.png'),
  (5, 'PT Unilever Indonesia Factory', 'PT Unilever Indonesia Tbk (Pabrik Cikarang)', 'hrd@unilever.co.id', 'Pusat manufaktur produk perawatan rumah dan kebersihan dengan otomatisasi pabrik berstandar ramah lingkungan.', 'Kawasan Industri Jababeka, Cikarang, Jawa Barat', 'assets/img/logoRekanPabrik.png'),
  (6, 'PT Indonesia Epson Industry', 'PT Indonesia Epson Industry', 'hrd@epson.co.id', 'Perusahaan manufaktur elektronik dan perakitan printer serta komponen presisi terkemuka di kawasan EJIP.', 'Kawasan Industri EJIP, Cikarang Selatan, Jawa Barat', 'assets/img/logoRekanPabrik.png'),
  (7, 'PT Yamaha Motor Manufacturing', 'PT Yamaha Indonesia Motor Manufacturing', 'hrd@yamaha-motor.co.id', 'Pabrik manufaktur sepeda motor terintegrasi mulai dari casting, machining, welding, hingga final assembly.', 'Kawasan Industri Pulo Gadung, Jakarta Timur', 'assets/img/logoRekanPabrik.png')
ON CONFLICT (id_perusahaan) DO NOTHING;

INSERT INTO public.akun_hrd (id_akun_hrd, id_perusahaan, username, email, password_hash)
VALUES
  (1, 1, 'arvin', 'arvin@gmail.com', encode(sha256('password123'::bytea), 'hex')),
  (2, 1, 'hrd', 'hrd@gmail.com', encode(sha256('password123'::bytea), 'hex'))
ON CONFLICT (id_akun_hrd) DO NOTHING;

INSERT INTO public.pelamar (id_pelamar, username, email, password_hash, first_name, last_name, about, alamat, phone, profile_pict, cv_file_name, cv_url)
VALUES
  (1, 'rafif', 'rafif@gmail.com', encode(sha256('password123'::bytea), 'hex'), 'Rafif', 'Purnomo', 'Operator produksi berpengalaman dengan sertifikasi K3 dan pemahaman standar 5S.', 'Jl. Industri Manufaktur No. 10, Cikarang', '081234567890', 'assets/img/defaultPict.png', 'CV_Rafif_Purnomo.pdf', 'CV_Rafif_Purnomo.pdf'),
  (2, 'luthfi', 'luthfi@gmail.com', encode(sha256('password123'::bytea), 'hex'), 'Luthfi', 'Ramadhan', 'Lulusan Teknik Mesin yang teliti dan siap bekerja sistem shift.', 'Cikarang Selatan, Bekasi', '081398765432', 'assets/img/defaultPict.png', NULL, NULL),
  (3, 'rakean', 'rakean@gmail.com', encode(sha256('password123'::bytea), 'hex'), 'Rakean', 'Permana', 'Teknisi kelistrikan industri dan perawatan mesin produksi.', 'Karawang Barat, Jawa Barat', '081277889900', 'assets/img/defaultPict.png', NULL, NULL),
  (4, 'budi', 'budi@gmail.com', encode(sha256('password123'::bytea), 'hex'), 'Budi', 'Santoso', 'Lulusan SMK Teknik Otomotif dengan pengalaman perakitan komponen 2 tahun.', 'Cikarang Utara, Bekasi', '081288776655', 'assets/img/defaultPict.png', 'CV_Budi_Santoso.pdf', 'CV_Budi_Santoso.pdf'),
  (5, 'agus', 'agus.pratama@gmail.com', encode(sha256('password123'::bytea), 'hex'), 'Agus', 'Pratama', 'Berpengalaman bekerja sistem 3 shift di lini produksi komponen kendaraan.', 'Tambun Selatan, Bekasi', '081355667788', 'assets/img/defaultPict.png', 'CV_Agus_Pratama.pdf', 'CV_Agus_Pratama.pdf'),
  (6, 'hendra', 'hendra.kusuma@gmail.com', encode(sha256('password123'::bytea), 'hex'), 'Hendra', 'Kusuma', 'D3 Mekatronika dengan keahlian troubleshooting PLC dan mesin CNC.', 'Telukjambe Timur, Karawang', '081299887766', 'assets/img/defaultPict.png', 'CV_Hendra_Kusuma.pdf', 'CV_Hendra_Kusuma.pdf')
ON CONFLICT (id_pelamar) DO NOTHING;

INSERT INTO public.post_pekerjaan (id_post_pekerjaan, id_perusahaan, posisi, lokasi, tipe, gaji, bidang, job_details, requirements, status, created_at)
VALUES
  (1, 1, 'Operator Produksi (Assembly)', 'Kawasan GIIC Cikarang', 'Penuh Waktu', 'Rp 5.2 - 6.5 Juta', 'Otomotif & Komponen', 'Melakukan perakitan komponen suku cadang otomotif di lini perakitan conveyor sesuai instruksi kerja (SOP), menjaga target ritme produksi harian, dan menerapkan prinsip 5S di area workshop.', 'Lulusan SMK/SMA sederajat (Teknik Otomotif/Mesin diutamakan). Usia 18-24 tahun, teliti, tidak buta warna, dan siap bekerja sistem 3 shift.', 'tersedia', '2024-10-01T08:00:00Z'),
  (2, 2, 'Teknisi Maintenance Mesin CNC', 'Kawasan KIIC Karawang', 'Penuh Waktu', 'Rp 6.0 - 8.2 Juta', 'Mesin & Alat Berat', 'Melakukan perawatan preventif dan perbaikan mesin bubut/milling CNC, trouble-shooting sistem pneumatik & hidrolik, serta meminimalkan downtime mesin di lini produksi otomotif.', 'Pendidikan D3/SMK Teknik Mesin / Mekatronika. Pengalaman minimal 1 tahun merawat mesin industri, mampu membaca wiring diagram & PLC dasar.', 'tersedia', '2024-10-02T09:00:00Z'),
  (3, 3, 'Quality Control (QC) Inspector', 'Balaraja, Tangerang', 'Penuh Waktu', 'Rp 5.1 - 6.4 Juta', 'FMCG / Makanan', 'Melakukan inspeksi visual dan pengukuran dimensi sampel produk jadi di laboratorium pabrik, memantau standar hygiene sanitasi, dan memastikan kepatuhan standar mutu ISO 22000.', 'SMK Kimia Industri / Teknik Pangan / SMA IPA. Teliti, memiliki pemahaman dasar GMP (Good Manufacturing Practice) dan HACCP.', 'tersedia', '2024-10-03T08:30:00Z'),
  (4, 4, 'Welder & Fitter Fabrikasi Baja', 'Kawasan Industri Cilegon', 'Proyek', 'Rp 6.5 - 9.0 Juta', 'Peleburan & Fabrikasi Baja', 'Melakukan pengelasan struktur baja tebal dan pipa industri menggunakan teknik SMAW/GMAW (MIG/MAG) serta membantu fitting konstruksi sebelum proses erection.', 'Memiliki sertifikasi Welder minimal 3G/4G atau 6G dari Kemnaker/BNSP. Pengalaman kerja minimal 2 tahun di fabrikasi logam/galangan kapal.', 'tersedia', '2024-10-04T08:00:00Z'),
  (5, 5, 'Operator Forklift & Gudang Logistik', 'Jababeka Cikarang', 'Kontrak', 'Rp 5.3 - 6.5 Juta', 'Gudang & Logistik Pabrik', 'Mengoperasikan forklift reach truck / counter balance untuk loading-unloading bahan baku, penataan pallet di racking tinggi, dan input mutasi stok barang.', 'Wajib memiliki SIO (Surat Izin Operator) Forklift aktif yang dikeluarkan Kemnaker. Pengalaman min. 1 tahun di warehouse pabrik.', 'tersedia', '2024-10-05T08:00:00Z'),
  (6, 6, 'Operator SMT & Perakitan Elektronik', 'Kawasan EJIP Cikarang', 'Penuh Waktu', 'Rp 5.2 - 6.2 Juta', 'Elektronika & Presisi', 'Mengawasi jalannya mesin SMT (Surface Mount Technology), pemasangan komponen PCB berkecepatan tinggi, dan inspeksi solder manual (AOI).', 'SMK Elektronika / Listrik / Mesin. Memiliki ketelitian tinggi terhadap komponen mikro dan terbiasa bekerja di ruangan cleanroom ber-AC.', 'tersedia', '2024-10-06T08:00:00Z'),
  (7, 7, 'Pengawas K3 & Lingkungan Pabrik', 'Pulo Gadung, Jakarta Timur', 'Penuh Waktu', 'Rp 7.0 - 9.5 Juta', 'K3 & Keselamatan Kerja', 'Melakukan safety induction bagi tenaga kerja baru, audit rutin penggunaan APD, penyusunan dokumen JSA (Job Safety Analysis), serta pelaporan kecelakaan kerja.', 'D3/S1 Teknik / Keselamatan dan Kesehatan Kerja (K3). Memiliki sertifikat Ahli K3 Umum resmi Kemnaker RI.', 'tersedia', '2024-10-07T08:00:00Z')
ON CONFLICT (id_post_pekerjaan) DO NOTHING;

INSERT INTO public.lamaran_pekerjaan (id_lamaran_pekerjaan, id_pelamar, id_post_pekerjaan, status_lamaran, link_cv, created_at)
VALUES
  (1, 1, 1, 'diterima', 'CV_Rafif_Purnomo.pdf', '2024-10-15T08:30:00Z'),
  (2, 4, 1, 'diproses', 'CV_Budi_Santoso.pdf', '2024-10-16T09:15:00Z'),
  (3, 1, 2, 'ditolak', 'CV_Rafif_Purnomo.pdf', '2024-10-08T14:20:00Z'),
  (4, 5, 1, 'diproses', 'CV_Agus_Pratama.pdf', '2024-10-18T14:20:00Z'),
  (5, 1, 3, 'diproses', 'CV_Rafif_Purnomo.pdf', '2024-10-12T10:00:00Z'),
  (6, 6, 2, 'diproses', 'CV_Hendra_Kusuma.pdf', '2024-10-20T13:45:00Z')
ON CONFLICT (id_lamaran_pekerjaan) DO NOTHING;

INSERT INTO public.saved_jobs (id_saved_jobs, id_pelamar, id_post_pekerjaan, created_at)
VALUES
  (1, 1, 1, '2024-10-01T08:00:00Z'),
  (2, 1, 2, '2024-10-02T09:00:00Z')
ON CONFLICT (id_saved_jobs) DO NOTHING;

-- SINKRONISASI SEQUENCE ID AGAR INSERT BARU TIDAK BENTROK DENGAN SEED ID
SELECT setval(pg_get_serial_sequence('public.perusahaan', 'id_perusahaan'), COALESCE((SELECT MAX(id_perusahaan) FROM public.perusahaan), 1));
SELECT setval(pg_get_serial_sequence('public.akun_hrd', 'id_akun_hrd'), COALESCE((SELECT MAX(id_akun_hrd) FROM public.akun_hrd), 1));
SELECT setval(pg_get_serial_sequence('public.pelamar', 'id_pelamar'), COALESCE((SELECT MAX(id_pelamar) FROM public.pelamar), 1));
SELECT setval(pg_get_serial_sequence('public.post_pekerjaan', 'id_post_pekerjaan'), COALESCE((SELECT MAX(id_post_pekerjaan) FROM public.post_pekerjaan), 1));
SELECT setval(pg_get_serial_sequence('public.lamaran_pekerjaan', 'id_lamaran_pekerjaan'), COALESCE((SELECT MAX(id_lamaran_pekerjaan) FROM public.lamaran_pekerjaan), 1));
SELECT setval(pg_get_serial_sequence('public.saved_jobs', 'id_saved_jobs'), COALESCE((SELECT MAX(id_saved_jobs) FROM public.saved_jobs), 1));
