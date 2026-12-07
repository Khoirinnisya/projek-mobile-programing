-- ============================================================================
-- LMS GAMIFIKASI SDN TARABAN - POSTGRESQL DATABASE SCHEMA
-- File: server/schema.sql
-- Framework: PostgreSQL 14+ / 15+ / 16+
-- Deskripsi: Skema basis data terintegrasi fitur gamifikasi (EXP, Level, Badges,
--            Streak, Leaderboard) dan Child-Computer Interaction (CCI)
--            untuk siswa & guru SDN Taraban.
-- ============================================================================

-- Bersihkan ekstensi & tipe jika sudah ada
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "citext";

-- ============================================================================
-- 1. ENUMERASI (CUSTOM TYPES)
-- ============================================================================

DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'user_role_enum') THEN
        CREATE TYPE user_role_enum AS ENUM ('siswa', 'guru', 'admin');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'module_type_enum') THEN
        CREATE TYPE module_type_enum AS ENUM ('teks', 'pdf', 'video');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'quiz_difficulty_enum') THEN
        CREATE TYPE quiz_difficulty_enum AS ENUM ('mudah', 'sedang', 'tantangan');
    END IF;
END $$;

-- ============================================================================
-- 2. TABEL: USERS (PENGGUNA SISWA & GURU)
-- ============================================================================
-- Menyimpan identitas siswa (NIS) dan guru (NIP), atribut kelas, serta
-- parameter gamifikasi utama: total_exp, level, level_title, streak_days.

CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    nis_nip VARCHAR(50) NOT NULL UNIQUE,          -- NIS untuk Siswa, NIP untuk Guru
    password_hash VARCHAR(255) NOT NULL,          -- Hash kata sandi (bcrypt/argon2)
    nama_lengkap VARCHAR(120) NOT NULL,
    role user_role_enum NOT NULL DEFAULT 'siswa',
    kelas VARCHAR(30) DEFAULT 'Kelas 5A',         -- Kelas siswa atau kelas binaan guru
    sekolah VARCHAR(100) DEFAULT 'SDN Taraban',
    avatar_url TEXT DEFAULT 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150&auto=format&fit=crop&q=80',
    
    -- Atribut Gamifikasi Utama
    total_exp INTEGER NOT NULL DEFAULT 0 CHECK (total_exp >= 0),
    level INTEGER NOT NULL DEFAULT 1 CHECK (level >= 1),
    level_title VARCHAR(60) NOT NULL DEFAULT 'Penjelajah Pemula',
    exp_next_level INTEGER NOT NULL DEFAULT 500 CHECK (exp_next_level > 0),
    streak_days INTEGER NOT NULL DEFAULT 1 CHECK (streak_days >= 0),
    last_active_date DATE DEFAULT CURRENT_DATE,
    
    -- Metadata Status & Jejak Waktu
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE users IS 'Menyimpan akun pengguna siswa dan guru beserta statistik gamifikasi (EXP & Level)';
COMMENT ON COLUMN users.total_exp IS 'Akumulasi poin pengalaman (EXP) siswa dari penuntasan materi dan kuis';
COMMENT ON COLUMN users.streak_days IS 'Jumlah hari aktif berturut-turut siswa masuk dan belajar di platform';

-- ============================================================================
-- 3. TABEL: BADGES & USER_BADGES (SISTEM LENCANA PENGHARGAAN)
-- ============================================================================
-- Master lencana gamifikasi dan pencatatan lencana yang diraih siswa.

CREATE TABLE IF NOT EXISTS badges (
    id SERIAL PRIMARY KEY,
    kode VARCHAR(50) NOT NULL UNIQUE,            -- e.g. 'first_step', 'math_master', 'science_star'
    nama VARCHAR(100) NOT NULL,                   -- e.g. 'Ahli Matematika'
    deskripsi TEXT NOT NULL,
    icon VARCHAR(60) NOT NULL DEFAULT 'military_tech', -- Identifier Google Material Symbols
    kategori VARCHAR(50) DEFAULT 'Umum',          -- e.g. 'Matematika', 'IPA', 'Keaktifan'
    syarat_kriteria VARCHAR(100) NOT NULL,        -- e.g. 'Skor kuis 100 bab pecahan'
    exp_bonus INTEGER NOT NULL DEFAULT 100 CHECK (exp_bonus >= 0),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS user_badges (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    badge_id INTEGER NOT NULL REFERENCES badges(id) ON DELETE CASCADE,
    unlocked_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_user_badge UNIQUE (user_id, badge_id)
);

COMMENT ON TABLE badges IS 'Master data lencana apresiasi gamifikasi';
COMMENT ON TABLE user_badges IS 'Relasi kepemilikan lencana penghargaan oleh siswa';

-- ============================================================================
-- 4. TABEL: SUBJECTS (MATA PELAJARAN)
-- ============================================================================
-- Menyimpan mata pelajaran kelas 5 (Matematika, IPA, Bahasa Indonesia, dll).

CREATE TABLE IF NOT EXISTS subjects (
    id SERIAL PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,                   -- e.g. 'Matematika Kreatif', 'Ilmu Pengetahuan Alam'
    kode VARCHAR(30) UNIQUE,                      -- e.g. 'MAT-5', 'IPA-5', 'BIN-5'
    tingkat VARCHAR(50) NOT NULL DEFAULT 'Kelas 5',
    semester VARCHAR(30) DEFAULT 'Semester Ganjil',
    deskripsi TEXT,
    icon VARCHAR(60) NOT NULL DEFAULT 'library_books', -- Icon Material Symbols (calculate, biotech, menu_book)
    color_theme VARCHAR(50) DEFAULT 'emerald',    -- e.g. 'emerald', 'blue', 'amber', 'purple'
    exp_base_reward INTEGER NOT NULL DEFAULT 400 CHECK (exp_base_reward >= 0),
    created_by INTEGER REFERENCES users(id) ON DELETE SET NULL, -- Guru pengampu
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE subjects IS 'Master data mata pelajaran kurikulum merdeka kelas 5 SDN Taraban';

-- ============================================================================
-- 5. TABEL: MODULES (MODUL & MATERI PEMBELAJARAN)
-- ============================================================================
-- Menyimpan materi belajar dengan tiga tipe format: 'teks', 'pdf', dan 'video'.

CREATE TABLE IF NOT EXISTS modules (
    id SERIAL PRIMARY KEY,
    subject_id INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    bab INTEGER NOT NULL DEFAULT 1 CHECK (bab > 0),
    judul VARCHAR(200) NOT NULL,
    ringkasan TEXT,
    tipe module_type_enum NOT NULL DEFAULT 'teks', -- 'teks', 'pdf', atau 'video'
    
    -- Penyimpanan Konten Sesuai Tipe Materi
    konten_teks TEXT,                             -- Isi teks materi ramah anak
    file_pdf_url TEXT,                            -- Tautan berkas dokumen modul PDF
    video_url TEXT,                               -- Tautan video edukasi interaktif (YouTube/MP4)
    
    estimasi_menit INTEGER NOT NULL DEFAULT 15 CHECK (estimasi_menit > 0),
    exp_reward INTEGER NOT NULL DEFAULT 350 CHECK (exp_reward >= 0),
    urutan INTEGER NOT NULL DEFAULT 1,
    is_published BOOLEAN NOT NULL DEFAULT TRUE,
    created_by INTEGER REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE modules IS 'Daftar modul pembelajaran dengan format teks bacaan, dokumen PDF, atau video interaktif';
COMMENT ON COLUMN modules.tipe IS 'Format konten: teks (bacaan), pdf (lembar bacaan dokumen), video (animasi edukatif)';

-- Progress penyelesaian modul oleh siswa (Track completed modules)
CREATE TABLE IF NOT EXISTS user_module_progress (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    module_id INTEGER NOT NULL REFERENCES modules(id) ON DELETE CASCADE,
    is_completed BOOLEAN NOT NULL DEFAULT FALSE,
    last_accessed_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP WITH TIME ZONE,
    CONSTRAINT uq_user_module UNIQUE (user_id, module_id)
);

-- ============================================================================
-- 6. TABEL: QUIZZES (KUIS & TANTANGAN EVALUASI)
-- ============================================================================
-- Menyimpan paket kuis gamifikasi dengan alokasi waktu dan EXP reward.

CREATE TABLE IF NOT EXISTS quizzes (
    id SERIAL PRIMARY KEY,
    subject_id INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    module_id INTEGER REFERENCES modules(id) ON DELETE SET NULL, -- Tautan opsional ke modul spesifik
    bab INTEGER NOT NULL DEFAULT 1,
    judul VARCHAR(200) NOT NULL,                  -- e.g. 'Bab 3: Misi Petualangan Pecahan'
    deskripsi TEXT,
    durasi_menit INTEGER NOT NULL DEFAULT 10 CHECK (durasi_menit > 0), -- Batas waktu pengerjaan
    exp_reward INTEGER NOT NULL DEFAULT 500 CHECK (exp_reward >= 0),   -- EXP maksimal saat skor 100
    passing_score INTEGER NOT NULL DEFAULT 70 CHECK (passing_score BETWEEN 0 AND 100), -- KKM kelulusan
    difficulty quiz_difficulty_enum NOT NULL DEFAULT 'sedang',
    badge_reward_id INTEGER REFERENCES badges(id) ON DELETE SET NULL,  -- Lencana bonus jika tuntas
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by INTEGER REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE quizzes IS 'Paket kuis/tantangan evaluasi belajar berbasis reward EXP';

-- ============================================================================
-- 7. TABEL: QUESTIONS (BUTIR PERTANYAAN KUIS)
-- ============================================================================
-- Menyimpan butir soal pilihan ganda (A, B, C, D) dengan media ilustrasi & pembahasan.

CREATE TABLE IF NOT EXISTS questions (
    id SERIAL PRIMARY KEY,
    quiz_id INTEGER NOT NULL REFERENCES quizzes(id) ON DELETE CASCADE,
    nomor_urut INTEGER NOT NULL DEFAULT 1,
    pertanyaan TEXT NOT NULL,
    gambar_url TEXT,                              -- Ilustrasi ramah anak (e.g. kue bolu 8 potong)
    opsi_a TEXT NOT NULL,
    opsi_b TEXT NOT NULL,
    opsi_c TEXT NOT NULL,
    opsi_d TEXT NOT NULL,
    kunci_jawaban CHAR(1) NOT NULL CHECK (kunci_jawaban IN ('A', 'B', 'C', 'D')),
    pembahasan TEXT,                              -- Ulasan penjelasan ramah anak saat kuis selesai
    poin INTEGER NOT NULL DEFAULT 20 CHECK (poin > 0),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE questions IS 'Butir soal pilihan ganda untuk kuis interaktif SDN Taraban';

-- ============================================================================
-- 8. TABEL: QUIZ_ATTEMPTS (RIWAYAT PENGERJAAN KUIS & STATISTIK EXP)
-- ============================================================================
-- Menyimpan hasil pengerjaan kuis siswa, termasuk durasi dalam detik dan exp_earned.

CREATE TABLE IF NOT EXISTS quiz_attempts (
    id SERIAL PRIMARY KEY,
    quiz_id INTEGER NOT NULL REFERENCES quizzes(id) ON DELETE CASCADE,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    score NUMERIC(5, 2) NOT NULL DEFAULT 0.00 CHECK (score >= 0.00 AND score <= 100.00),
    total_soal INTEGER NOT NULL DEFAULT 5 CHECK (total_soal > 0),
    jawaban_benar INTEGER NOT NULL DEFAULT 0 CHECK (jawaban_benar >= 0),
    jawaban_salah INTEGER NOT NULL DEFAULT 0 CHECK (jawaban_salah >= 0),
    
    -- Atribut Khusus Sesuai Spesifikasi:
    durasi_detik INTEGER NOT NULL DEFAULT 0 CHECK (durasi_detik >= 0), -- Lama pengerjaan kuis (detik)
    exp_earned INTEGER NOT NULL DEFAULT 0 CHECK (exp_earned >= 0),     -- Total EXP yang didapat siswa
    
    is_passed BOOLEAN NOT NULL DEFAULT FALSE,     -- Apakah mencapai batas nilai KKM
    attempt_number INTEGER NOT NULL DEFAULT 1 CHECK (attempt_number >= 1), -- Percobaan ke-berapa
    answers_payload JSONB,                        -- Detail rekam jawaban: [{"question_id": 1, "selected": "A", "is_correct": true}]
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE quiz_attempts IS 'Riwayat percobaan pengerjaan kuis siswa, durasi detik, dan perolehan EXP';
COMMENT ON COLUMN quiz_attempts.durasi_detik IS 'Lama waktu pengerjaan kuis oleh siswa dihitung dalam satuan detik';
COMMENT ON COLUMN quiz_attempts.exp_earned IS 'Jumlah poin EXP yang berhasil diklaim dari pengerjaan kuis ini';

-- ============================================================================
-- 9. INDEKS EFISIENSI QUERY & LEADERBOARD (INDEXES)
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_users_nis_nip ON users(nis_nip);
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);
CREATE INDEX IF NOT EXISTS idx_users_leaderboard ON users(total_exp DESC, level DESC);
CREATE INDEX IF NOT EXISTS idx_modules_subject_id ON modules(subject_id);
CREATE INDEX IF NOT EXISTS idx_quizzes_subject_id ON quizzes(subject_id);
CREATE INDEX IF NOT EXISTS idx_questions_quiz_id ON questions(quiz_id);
CREATE INDEX IF NOT EXISTS idx_attempts_user_id ON quiz_attempts(user_id);
CREATE INDEX IF NOT EXISTS idx_attempts_quiz_id ON quiz_attempts(quiz_id);
CREATE INDEX IF NOT EXISTS idx_user_badges_user_id ON user_badges(user_id);

-- ============================================================================
-- 10. TRIGGER OTOMATIS: AUTO-UPDATE TIMESTAMP & LEVEL CALCULATION
-- ============================================================================

-- A. Fungsi untuk memperbarui kolom updated_at otomatis
CREATE OR REPLACE FUNCTION update_timestamp_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_users_updated_at
BEFORE UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION update_timestamp_column();

CREATE TRIGGER trg_subjects_updated_at
BEFORE UPDATE ON subjects
FOR EACH ROW EXECUTE FUNCTION update_timestamp_column();

CREATE TRIGGER trg_modules_updated_at
BEFORE UPDATE ON modules
FOR EACH ROW EXECUTE FUNCTION update_timestamp_column();

CREATE TRIGGER trg_quizzes_updated_at
BEFORE UPDATE ON quizzes
FOR EACH ROW EXECUTE FUNCTION update_timestamp_column();

-- B. Fungsi & Trigger untuk sinkronisasi Level & Gelar secara otomatis saat total_exp bertambah
CREATE OR REPLACE FUNCTION sync_user_level_from_exp()
RETURNS TRIGGER AS $$
BEGIN
    -- Logika tangga level berjenjang gamifikasi SD
    IF NEW.total_exp >= 3500 THEN
        NEW.level = 4;
        NEW.level_title = 'Bintang Utama SDN Taraban';
        NEW.exp_next_level = 5000;
    ELSIF NEW.total_exp >= 2000 THEN
        NEW.level = 3;
        NEW.level_title = 'Cendekia Muda';
        NEW.exp_next_level = 3500;
    ELSIF NEW.total_exp >= 1000 THEN
        NEW.level = 2;
        NEW.level_title = 'Penjelajah Bintang';
        NEW.exp_next_level = 2000;
    ELSE
        NEW.level = 1;
        NEW.level_title = 'Petualang Pemula';
        NEW.exp_next_level = 1000;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_sync_user_level
BEFORE INSERT OR UPDATE OF total_exp ON users
FOR EACH ROW EXECUTE FUNCTION sync_user_level_from_exp();

-- ============================================================================
-- 11. VIEW LAPORAN & PAPAN PERINGKAT (LEADERBOARD VIEWS)
-- ============================================================================

-- View: Papan Peringkat Real-time Kelas 5A (Dense Ranking)
CREATE OR REPLACE VIEW v_leaderboard_kelas_5a AS
SELECT 
    DENSE_RANK() OVER (ORDER BY u.total_exp DESC, u.streak_days DESC, u.id ASC) AS rank_position,
    u.id AS user_id,
    u.nama_lengkap,
    u.nis_nip,
    u.kelas,
    u.total_exp,
    u.level,
    u.level_title,
    u.streak_days,
    u.avatar_url,
    COUNT(DISTINCT ub.badge_id) AS total_badges,
    COUNT(DISTINCT qa.id) AS total_quizzes_taken
FROM users u
LEFT JOIN user_badges ub ON u.id = ub.user_id
LEFT JOIN quiz_attempts qa ON u.id = qa.user_id
WHERE u.role = 'siswa' AND u.kelas = 'Kelas 5A' AND u.is_active = TRUE
GROUP BY u.id, u.nama_lengkap, u.nis_nip, u.kelas, u.total_exp, u.level, u.level_title, u.streak_days, u.avatar_url
ORDER BY rank_position ASC;

-- ============================================================================
-- 12. DATA AWAL PROTOTIPE (INITIAL SEED DATA)
-- ============================================================================
-- Menyediakan data contoh pengguna (Siswa & Guru), Modul, Kuis, Pertanyaan,
-- Lencana, dan Hasil Percobaan untuk demo langsung.

-- A. Seed Users (Siswa & Guru SDN Taraban)
INSERT INTO users (id, nis_nip, password_hash, nama_lengkap, role, kelas, total_exp, streak_days, avatar_url)
VALUES
    -- Guru Wali Kelas
    (1, '198501012010011001', '$2b$10$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'Bapak Rofi, S.Pd.', 'guru', 'Kelas 5A', 0, 0, 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=150&auto=format&fit=crop&q=80'),
    (99, '198802122012022002', '$2b$10$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'Ibu Ratna Dewi, S.Pd.', 'guru', 'Kelas 5A', 0, 0, 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=150&auto=format&fit=crop&q=80'),
    
    -- Siswa Kelas 5A
    (2, '10501', '$2b$10$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'Budi Pratama', 'siswa', 'Kelas 5A', 1250, 5, 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150&auto=format&fit=crop&q=80'),
    (3, '10502', '$2b$10$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'Siti Rahma', 'siswa', 'Kelas 5A', 1650, 7, 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=150&auto=format&fit=crop&q=80'),
    (4, '10503', '$2b$10$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'Dimas Anggara', 'siswa', 'Kelas 5A', 1100, 4, 'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?w=150&auto=format&fit=crop&q=80'),
    (5, '10504', '$2b$10$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'Annisa Putri', 'siswa', 'Kelas 5A', 980, 3, 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150&auto=format&fit=crop&q=80'),
    (6, '10505', '$2b$10$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'Rizky Fauzan', 'siswa', 'Kelas 5A', 850, 5, 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150&auto=format&fit=crop&q=80')
ON CONFLICT (id) DO NOTHING;

SELECT setval('users_id_seq', (SELECT MAX(id) FROM users));

-- B. Seed Badges
INSERT INTO badges (id, kode, nama, deskripsi, icon, kategori, syarat_kriteria, exp_bonus)
VALUES
    (1, 'first_step', 'Langkah Pertama', 'Menyelesaikan kuis latihan pertama', 'flag', 'Keaktifan', 'Selesaikan 1 kuis apapun', 50),
    (2, 'science_star', 'Bintang Sains', 'Meraih skor sempurna 100 pada kuis IPA', 'science', 'IPA', 'Skor 100 kuis IPA', 150),
    (3, 'math_master', 'Ahli Matematika', 'Menuntaskan tantangan kuis konsep pecahan', 'calculate', 'Matematika', 'Skor 100 kuis pecahan', 150),
    (4, 'never_give_up', 'Pantang Menyerah', 'Mencoba mengulang latihan kuis (remedi)', 'shield', 'Keaktifan', 'Lakukan remedi kuis', 50),
    (5, 'class_star', 'Bintang Kelas', 'Mencapai Level 3 (Cendekia Muda)', 'stars', 'Prestasi', 'Raih Level 3', 200),
    (6, 'knowledge_collector', 'Kolektor Ilmu', 'Menuntaskan minimal 3 modul pembelajaran', 'auto_stories', 'Umum', 'Tuntaskan 3 modul', 100)
ON CONFLICT (id) DO NOTHING;

SELECT setval('badges_id_seq', (SELECT MAX(id) FROM badges));

-- C. Seed User Badges (Lencana yang dimiliki siswa demo)
INSERT INTO user_badges (user_id, badge_id)
VALUES
    (2, 1), (2, 2), (2, 3), (2, 4), -- Budi Pratama
    (3, 1), (3, 2), (3, 3), (3, 4), (3, 5), -- Siti Rahma
    (4, 1), (4, 3)                  -- Dimas Anggara
ON CONFLICT DO NOTHING;

-- D. Seed Subjects
INSERT INTO subjects (id, nama, kode, tingkat, semester, deskripsi, icon, color_theme, exp_base_reward, created_by)
VALUES
    (1, 'Matematika Kreatif', 'MAT-5', 'Kelas 5', 'Semester Ganjil', 'Petualangan berhitung, pecahan, dan bangun ruang secara visual interaktif', 'calculate', 'emerald', 500, 1),
    (2, 'Ilmu Pengetahuan Alam (IPA)', 'IPA-5', 'Kelas 5', 'Semester Ganjil', 'Eksplorasi ekosistem, rantai makanan, dan peredaran darah manusia', 'biotech', 'blue', 400, 1),
    (3, 'Bahasa Indonesia', 'BIN-5', 'Kelas 5', 'Semester Ganjil', 'Menemukan ide pokok bacaan fabel, teks eksplanasi, dan kosakata baru', 'menu_book', 'amber', 300, 1)
ON CONFLICT (id) DO NOTHING;

SELECT setval('subjects_id_seq', (SELECT MAX(id) FROM subjects));

-- E. Seed Modules (Format: teks, pdf, video)
INSERT INTO modules (id, subject_id, bab, judul, ringkasan, tipe, konten_teks, file_pdf_url, video_url, estimasi_menit, exp_reward, created_by)
VALUES
    -- Tipe: TEKS
    (1, 1, 3, 'Operasi Hitung Pecahan Sederhana', 
     'Pecahan ditulis dalam bentuk a/b. Bagian a adalah pembilang dan b adalah penyebut.', 
     'teks', 
     'Pecahan ditulis a/b dengan a sebagai pembilang (bagian terpilih) dan b sebagai penyebut (jumlah seluruh bagian yang sama besar). Contoh: 1 loyang kue dipotong 8 bagian sama besar, dimakan 3 potong = 3/8 bagian.', 
     NULL, NULL, 15, 500, 1),
    
    -- Tipe: PDF
    (2, 1, 1, 'Rangkuman Bilangan Cacah Sampai 100.000', 
     'Lembar ringkasan nilai tempat bilangan puluhan ribu dan operasi hitung cepat.', 
     'pdf', 
     'Panduan belajar bilangan cacah besar untuk siswa kelas 5.', 
     'https://sdntaraban.sch.id/materi/matematika_bab1_bilangan_cacah.pdf', NULL, 20, 400, 1),
    
    -- Tipe: VIDEO
    (3, 2, 1, 'Animasi Rantai Makanan di Sawah Desa Taraban', 
     'Video simulasi interaktif produsen padi, konsumen belalang & katak, hingga pengurai.', 
     'video', 
     'Simulasi video visual rantai makanan ekosistem sawah.', 
     NULL, 'https://www.youtube.com/watch?v=mock_rantai_makanan_taraban', 12, 400, 1),
    
    -- Tipe: TEKS
    (4, 2, 2, 'Siklus Air & Keberlangsungan Hidup', 
     'Daur air alami melalui proses evaporasi, kondensasi, presipitasi, dan infiltrasi.', 
     'teks', 
     'Air di laut dan sungai menguap akibat panas matahari (Evaporasi), uap air membentuk awan (Kondensasi), titik air turun sebagai hujan (Presipitasi), dan meresap ke dalam tanah (Infiltrasi).', 
     NULL, NULL, 15, 350, 1),
    
    -- Tipe: PDF
    (5, 3, 2, 'Lembar Kerja Menemukan Ide Pokok Cerita Fabel', 
     'Membaca fabel nusantara dan cara cepat mengenali ide pokok paragraf awal dan akhir.', 
     'pdf', 
     'Panduan membaca cerita fabel nusantara.', 
     'https://sdntaraban.sch.id/materi/bahasa_indonesia_fabel_nusantara.pdf', NULL, 15, 250, 1)
ON CONFLICT (id) DO NOTHING;

SELECT setval('modules_id_seq', (SELECT MAX(id) FROM modules));

-- F. Seed Quizzes
INSERT INTO quizzes (id, subject_id, module_id, bab, judul, deskripsi, durasi_menit, exp_reward, passing_score, badge_reward_id, created_by)
VALUES
    (1, 1, 1, 3, 'Tantangan Matematika: Petualangan Pecahan', 'Uji pemahaman visual konsep pecahan senilai dan bagian kue bolu', 10, 500, 70, 3, 1),
    (2, 2, 3, 1, 'Misi Sains: Ekosistem Sawah Taraban', 'Tantangan identifikasi produsen dan rantai konsumen di lingkungan desa', 15, 400, 75, 2, 1),
    (3, 3, 5, 2, 'Kuis Kilat Bahasa: Pesan Moral Cerita Fabel', 'Latihan 5 soal membaca cerdas dan menemukan gagasan pokok teks', 10, 250, 70, 1, 1)
ON CONFLICT (id) DO NOTHING;

SELECT setval('quizzes_id_seq', (SELECT MAX(id) FROM quizzes));

-- G. Seed Questions (Soal visual kue bolu 8 potong dari quiz.html)
INSERT INTO questions (id, quiz_id, nomor_urut, pertanyaan, gambar_url, opsi_a, opsi_b, opsi_c, opsi_d, kunci_jawaban, pembahasan, poin)
VALUES
    (1, 1, 1, 'Ibu memotong 1 loyang kue bolu menjadi 8 bagian sama besar. Budi memakan 3 potong kue tersebut. Berapakah nilai pecahan bagian kue yang dimakan Budi?', 
     'svg_pie_fraction_8_slices', '3/8', '5/8', '1/8', '8/3', 'A', 
     'Bagian yang dimakan adalah pembilang (3), dan jumlah seluruh potongan kue adalah penyebut (8), sehingga pecahannya adalah 3/8.', 20),
    
    (2, 1, 2, 'Berdasarkan cerita kue bolu di atas, berapakah nilai pecahan sisa kue yang belum dimakan oleh Budi?', 
     NULL, '3/8', '5/8', '4/8', '8/5', 'B', 
     'Sisa potongan kue adalah 8 - 3 = 5 potong dari total 8 potongan, sehingga nilainya 5/8.', 20),
     
    (3, 1, 3, 'Pecahan yang senilai dengan 1/2 adalah...', 
     NULL, '2/4', '1/3', '3/5', '2/6', 'A', 
     'Jika pembilang dan penyebut dikalikan 2: (1x2)/(2x2) = 2/4. Maka 1/2 senilai dengan 2/4.', 20),
     
    (4, 1, 4, 'Ibu membeli 1/4 kg gula, lalu membeli lagi 2/4 kg gula. Berapa jumlah total gula yang dibeli Ibu?', 
     NULL, '1/4 kg', '2/4 kg', '3/4 kg', '3/8 kg', 'C', 
     'Karena penyebutnya sama (4), jumlahkan pembilangnya: 1/4 + 2/4 = 3/4 kg.', 20),
     
    (5, 1, 5, 'Manakah pecahan di bawah ini yang nilainya paling besar?', 
     NULL, '1/8', '2/8', '4/8', '7/8', 'D', 
     'Pada pecahan dengan penyebut yang sama, pecahan dengan pembilang terbesar (7) memiliki nilai paling besar.', 20),

    -- Quiz 2: Ilmu Pengetahuan Alam (Ekosistem Sawah Taraban)
    (6, 2, 1, 'Perhatikan rantai makanan sawah: Padi -> Belalang -> Katak -> Ular. Jika petani membasmi semua belalang, apa yang terjadi pada populasi katak?',
     'food_chain_sawah', 'Populasi katak berkurang karena kehabisan makanan', 'Populasi katak bertambah sangat cepat', 'Tanaman padi mati dimakan katak', 'Ular langsung memakan tanaman padi', 'A',
     'Belalang adalah makanan utama katak. Jika belalang habis, katak kekurangan makanan sehingga populasinya menurun.', 20),
    (7, 2, 2, 'Pada rantai makanan sawah Desa Taraban, makhluk hidup manakah yang berperan sebagai produsen?',
     NULL, 'Belalang', 'Tanaman padi', 'Katak hijau', 'Burung elang', 'B',
     'Tanaman padi merupakan tumbuhan hijau yang dapat membuat makanannya sendiri melalui fotosintesis sehingga berperan sebagai produsen.', 20),
    (8, 2, 3, 'Makhluk hidup yang berperan menguraikan sisa-sisa tubuh tumbuhan dan hewan yang sudah mati menjadi zat hara tanah adalah...',
     NULL, 'Konsumen I', 'Produsen', 'Dekomposer (pengurai)', 'Herbivora', 'C',
     'Dekomposer seperti bakteri dan jamur tanah menguraikan sisa makhluk hidup mati menjadi nutrisi bagi tanaman.', 20),
    (9, 2, 4, 'Dalam rantai makanan: Rumput -> Kelinci -> Serigala -> Pengurai, kelinci menduduki tingkat trofik sebagai...',
     NULL, 'Produsen utama', 'Konsumen tingkat I (herbivora)', 'Konsumen tingkat II', 'Konsumen puncak', 'B',
     'Kelinci memakan rumput (produsen) secara langsung, sehingga kelinci adalah konsumen tingkat I.', 20),
    (10, 2, 5, 'Mengapa menjaga kelestarian katak dan ular di sawah penting bagi petani?',
     NULL, 'Agar sawah menjadi kering', 'Membantu mengendalikan hama serangga dan tikus secara alami', 'Supaya tanaman padi tidak tumbuh tinggi', 'Menggantikan fungsi sinar matahari', 'B',
     'Katak memakan serangga hama dan ular memakan tikus sawah, sehingga keseimbangan ekosistem tetap terjaga.', 20),

    -- Quiz 3: Bahasa Indonesia (Ide Pokok Fabel Nusantara)
    (11, 3, 1, 'Bacalah paragraf di atas dengan saksama! Apakah ide pokok dari cerita fabel "Semut Merah dan Kancil" tersebut?',
     'fable_story_box', 'Sungai hutan jati mengalir sangat deras', 'Kerja sama kawanan semut merah memindahkan butir jagung', 'Kancil yang sedang tidur di bawah pohon', 'Butir jagung jatuh di tepi jalan desa', 'B',
     'Ide pokok merupakan gagasan utama yang merangkum isi paragraf, yaitu kekompakan kawanan semut merah bergotong royong.', 20),
    (12, 3, 2, 'Paragraf yang kalimat utamanya terletak di awal paragraf disebut paragraf...',
     NULL, 'Deduktif', 'Induktif', 'Campuran', 'Naratif', 'A',
     'Paragraf deduktif diawali oleh gagasan utama pada kalimat pertama lalu diikuti kalimat-kalimat penjelas.', 20),
    (13, 3, 3, 'Apa ciri utama dari teks cerita fabel Nusantara?',
     NULL, 'Berisi rumus berhitung matematika', 'Tokohnya adalah hewan yang berperilaku seperti manusia', 'Membahas sejarah berdirinya kerajaan', 'Berupa laporan hasil percobaan sains', 'B',
     'Fabel adalah cerita fiksi dengan tokoh hewan yang dapat berbicara, berpikir, dan berinteraksi layaknya manusia.', 20),
    (14, 3, 4, 'Pesan moral yang paling tepat dipetik dari kisah kawanan semut yang memindahkan jagung bersama-sama adalah...',
     NULL, 'Pekerjaan berat terasa ringan jika dikerjakan bergotong royong', 'Jangan pernah berbagi makanan dengan teman', 'Lebih baik bekerja sendirian agar cepat selesai', 'Menghindari pekerjaan yang melelahkan', 'A',
     'Cerita tersebut mengajarkan nilai kebersamaan dan gotong royong dalam menyelesaikan masalah.', 20),
    (15, 3, 5, 'Sinonim (persamaan kata) dari kata "gigih" dalam kalimat "Semut bekerja dengan gigih" adalah...',
     NULL, 'Malas', 'Tekun dan pantang menyerah', 'Cepat menyerah', 'Acuh tak acuh', 'B',
     'Gigih bermakna berketetapan hati, tekun, dan pantang menyerah dalam mencapai tujuan.', 20)
ON CONFLICT (id) DO NOTHING;

SELECT setval('questions_id_seq', (SELECT MAX(id) FROM questions));

-- H. Seed Quiz Attempts (Riwayat pengerjaan kuis siswa)
-- Termasuk durasi_detik dan exp_earned sesuai permintaan.
INSERT INTO quiz_attempts (id, quiz_id, user_id, score, total_soal, jawaban_benar, jawaban_salah, durasi_detik, exp_earned, is_passed, attempt_number, answers_payload)
VALUES
    -- Pengerjaan Budi Pratama (Skor 100, Selesai dalam 75 detik, meraih 500 EXP)
    (1, 1, 2, 100.00, 5, 5, 0, 75, 500, TRUE, 1, 
     '[{"question_id": 1, "selected": "A", "is_correct": true}, {"question_id": 2, "selected": "B", "is_correct": true}, {"question_id": 3, "selected": "A", "is_correct": true}, {"question_id": 4, "selected": "C", "is_correct": true}, {"question_id": 5, "selected": "D", "is_correct": true}]'::jsonb),
    
    -- Pengerjaan Siti Rahma (Skor 100, Selesai dalam 62 detik, meraih 500 EXP)
    (2, 1, 3, 100.00, 5, 5, 0, 62, 500, TRUE, 1, 
     '[{"question_id": 1, "selected": "A", "is_correct": true}, {"question_id": 2, "selected": "B", "is_correct": true}, {"question_id": 3, "selected": "A", "is_correct": true}, {"question_id": 4, "selected": "C", "is_correct": true}, {"question_id": 5, "selected": "D", "is_correct": true}]'::jsonb),
     
    -- Pengerjaan Dimas Anggara (Skor 80, Selesai dalam 110 detik, meraih 400 EXP)
    (3, 1, 4, 80.00, 5, 4, 1, 110, 400, TRUE, 1, 
     '[{"question_id": 1, "selected": "A", "is_correct": true}, {"question_id": 2, "selected": "B", "is_correct": true}, {"question_id": 3, "selected": "A", "is_correct": true}, {"question_id": 4, "selected": "A", "is_correct": false}, {"question_id": 5, "selected": "D", "is_correct": true}]'::jsonb)
ON CONFLICT (id) DO NOTHING;

SELECT setval('quiz_attempts_id_seq', (SELECT MAX(id) FROM quiz_attempts));
