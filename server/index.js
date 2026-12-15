const express = require('express');
const cors = require('cors');
const path = require('path');
const pool = require('./db');
require('dotenv').config({ path: path.join(__dirname, '.env') });

const app = express();
app.use(cors());
app.use(express.json());
app.use(express.static(path.join(__dirname, '..')));
app.use(express.static(path.join(__dirname, '..')));

app.get('/api/health', async (req, res) => {
    try {
        const result = await pool.query('SELECT NOW()');
        res.json({ status: 'ok', database: 'connected', time: result.rows[0].now });
    } catch (err) {
        res.status(500).json({ status: 'error', message: err.message });
    }
});

// POST login siswa & guru dari tabel users PostgreSQL
app.post('/api/auth/login', async (req, res) => {
    try {
        const { nis_nip, password } = req.body || {};
        if (!nis_nip || !password) {
            return res.status(400).json({
                status: 'error',
                success: false,
                message: 'Nomor NIS/NIP dan kata sandi wajib diisi.'
            });
        }

        const normalizedId = String(nis_nip).trim() === '202405012' ? '10501' : String(nis_nip).trim();
        const userRes = await pool.query(
            `SELECT id, nis_nip, nama_lengkap, role, kelas, sekolah, avatar_url,
                    total_exp, level, level_title, exp_next_level, streak_days, is_active
             FROM users
             WHERE nis_nip = $1 AND is_active = TRUE`,
            [normalizedId]
        );

        if (userRes.rows.length === 0) {
            return res.status(401).json({
                status: 'error',
                success: false,
                message: 'Nomor NIS/NIP tidak ditemukan.'
            });
        }

        const u = userRes.rows[0];
        const validDemoPwd = u.role === 'guru'
            ? (password === 'guru123')
            : (password === 'siswa123' || password === 'budihebat2024');

        if (!validDemoPwd) {
            return res.status(401).json({
                status: 'error',
                success: false,
                message: 'Kata sandi atau PIN belum tepat. Yuk periksa lagi!'
            });
        }

        res.json({
            status: 'ok',
            success: true,
            data: {
                token: `lms-session-${u.role}-${u.id}`,
                user: {
                    id: u.id,
                    nis_nip: u.nis_nip,
                    nama_lengkap: u.nama_lengkap,
                    role: u.role,
                    kelas: u.kelas,
                    sekolah: u.sekolah,
                    avatar_url: u.avatar_url,
                    gamification: {
                        total_exp: Number(u.total_exp || 0),
                        level: Number(u.level || 1),
                        level_title: u.level_title || 'Petualang Bintang',
                        exp_next_level: Number(u.exp_next_level || 2000),
                        streak_days: Number(u.streak_days || 1)
                    }
                }
            }
        });
    } catch (err) {
        console.error('Error POST /api/auth/login:', err);
        res.status(500).json({
            status: 'error',
            success: false,
            message: err.message || 'Gagal memproses login.'
        });
    }
});

app.get('/api/leaderboard', async (req, res) => {
    try {
        const result = await pool.query(
            `SELECT id, nama_lengkap, kelas, avatar_url, total_exp, level, level_title, streak_days
       FROM users
       WHERE role = 'siswa'
       ORDER BY total_exp DESC, level DESC`
        );
        res.json({ status: 'ok', data: result.rows });
    } catch (err) {
        res.status(500).json({ status: 'error', message: err.message });
    }
});

// GET daftar mata pelajaran aktif beserta jumlah modul & kuis
app.get('/api/subjects', async (req, res) => {
    try {
        const result = await pool.query(
            `SELECT
                s.id,
                s.nama,
                s.kode,
                s.tingkat,
                s.semester,
                s.deskripsi,
                s.icon,
                s.color_theme,
                s.exp_base_reward,
                s.created_by,
                s.is_active,
                s.created_at,
                s.updated_at,
                COUNT(DISTINCT m.id)::int AS module_count,
                COUNT(DISTINCT q.id)::int AS quiz_count
             FROM subjects s
             LEFT JOIN modules m ON m.subject_id = s.id
             LEFT JOIN quizzes q ON q.subject_id = s.id
             WHERE s.is_active = TRUE
             GROUP BY s.id
             ORDER BY s.created_at DESC, s.id ASC`
        );
        res.json({ status: 'ok', data: result.rows });
    } catch (err) {
        console.error('Error GET /api/subjects:', err);
        res.status(500).json({ status: 'error', message: err.message });
    }
});

// POST tambah mata pelajaran baru
app.post('/api/subjects', async (req, res) => {
    try {
        const {
            nama,
            kode,
            tingkat = 'Kelas 5',
            semester = 'Semester Ganjil',
            deskripsi = '',
            icon = 'library_books',
            color_theme = 'emerald',
            exp_base_reward = 350,
            created_by = null
        } = req.body || {};

        if (!nama || !String(nama).trim()) {
            return res.status(400).json({
                status: 'error',
                success: false,
                message: 'Nama mata pelajaran wajib diisi.'
            });
        }

        const cleanNama = String(nama).trim().slice(0, 100);
        const cleanTingkat = String(tingkat || 'Kelas 5').trim().slice(0, 50);
        const cleanSemester = String(semester || 'Semester Ganjil').trim().slice(0, 30);
        const cleanDeskripsi = deskripsi ? String(deskripsi).trim() : `${cleanTingkat} • ${cleanSemester}`;
        const cleanIcon = String(icon || 'library_books').trim().slice(0, 60);
        const cleanColorTheme = String(color_theme || 'emerald').trim().slice(0, 50);

        const numericExp = Number(exp_base_reward);
        const parsedExp = Number.isFinite(numericExp) ? Math.max(0, Math.trunc(numericExp)) : 350;

        // Buat kode unik otomatis jika tidak dikirim dari client
        let cleanKode = kode ? String(kode).trim().toUpperCase().slice(0, 30) : '';
        if (!cleanKode) {
            const prefix = cleanNama
                .replace(/[^a-zA-Z0-9\s]/g, '')
                .split(/\s+/)
                .filter(Boolean)
                .map(w => w[0])
                .join('')
                .toUpperCase()
                .slice(0, 4) || 'MAP';
            const timePart = Date.now().toString(36).toUpperCase().slice(-4);
            const randPart = Math.random().toString(36).substring(2, 5).toUpperCase();
            cleanKode = `${prefix}-5-${timePart}${randPart}`.slice(0, 30);
        }

        // Validasi created_by agar tidak melanggar foreign key ke users(id)
        let validCreatorId = null;
        if (created_by !== null && created_by !== undefined && !Number.isNaN(Number(created_by))) {
            const userCheck = await pool.query('SELECT id FROM users WHERE id = $1', [Number(created_by)]);
            if (userCheck.rows.length > 0) {
                validCreatorId = userCheck.rows[0].id;
            }
        }

        const insertSql = `
            INSERT INTO subjects (
                nama, kode, tingkat, semester, deskripsi, icon, color_theme, exp_base_reward, created_by
            )
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
            RETURNING id, nama, kode, tingkat, semester, deskripsi, icon, color_theme, exp_base_reward, created_by, is_active, created_at, updated_at
        `;
        const insertParams = [
            cleanNama,
            cleanKode,
            cleanTingkat,
            cleanSemester,
            cleanDeskripsi,
            cleanIcon,
            cleanColorTheme,
            parsedExp,
            validCreatorId
        ];

        let insertResult;
        try {
            insertResult = await pool.query(insertSql, insertParams);
        } catch (insertErr) {
            // Jika sequence subjects_id_seq tertinggal setelah seed manual, sinkronkan dan coba ulang 1x
            if (insertErr.code === '23505' && insertErr.constraint === 'subjects_pkey') {
                await pool.query("SELECT setval('subjects_id_seq', COALESCE((SELECT MAX(id) FROM subjects), 1))");
                insertResult = await pool.query(insertSql, insertParams);
            } else {
                throw insertErr;
            }
        }

        const createdSubject = {
            ...insertResult.rows[0],
            module_count: 0,
            quiz_count: 0
        };

        res.status(201).json({
            status: 'ok',
            success: true,
            message: 'Mata pelajaran berhasil disimpan ke database.',
            data: createdSubject
        });
    } catch (err) {
        console.error('Error POST /api/subjects:', err);
        if (err.code === '23505') {
            return res.status(409).json({
                status: 'error',
                success: false,
                message: 'Kode atau data mata pelajaran sudah terdaftar.'
            });
        }
        res.status(500).json({
            status: 'error',
            success: false,
            message: err.message || 'Terjadi kesalahan pada server database.'
        });
    }
});

// Helper: Resolusi identifier kuis (ID angka atau alias slug: pecahan, ekosistem, fabel)
async function resolveQuizId(identifier) {
    const raw = String(identifier || '1').trim().toLowerCase();
    const aliasMap = {
        pecahan: 1,
        matematika: 1,
        ekosistem: 2,
        ipa: 2,
        sains: 2,
        fabel: 3,
        indonesia: 3,
        bahasa: 3
    };
    if (aliasMap[raw]) return aliasMap[raw];
    const num = parseInt(raw, 10);
    if (!Number.isNaN(num) && num > 0) return num;
    return 1;
}

// GET detail kuis beserta daftar butir soalnya
app.get('/api/quizzes/:identifier', async (req, res) => {
    try {
        const quizId = await resolveQuizId(req.params.identifier);

        const quizRes = await pool.query(
            `SELECT
                q.id,
                q.subject_id,
                q.module_id,
                q.bab,
                q.judul,
                q.deskripsi,
                q.durasi_menit,
                q.exp_reward,
                q.passing_score,
                q.difficulty,
                q.badge_reward_id,
                s.nama AS subject_nama,
                s.icon AS subject_icon,
                s.color_theme AS subject_color,
                b.nama AS badge_nama,
                b.icon AS badge_icon
             FROM quizzes q
             LEFT JOIN subjects s ON s.id = q.subject_id
             LEFT JOIN badges b ON b.id = q.badge_reward_id
             WHERE q.id = $1 AND q.is_active = TRUE`,
            [quizId]
        );

        if (quizRes.rows.length === 0) {
            return res.status(404).json({
                status: 'error',
                success: false,
                message: 'Kuis tidak ditemukan.'
            });
        }

        const questionsRes = await pool.query(
            `SELECT
                id,
                quiz_id,
                nomor_urut,
                pertanyaan,
                gambar_url,
                opsi_a,
                opsi_b,
                opsi_c,
                opsi_d,
                poin
             FROM questions
             WHERE quiz_id = $1
             ORDER BY nomor_urut ASC, id ASC`,
            [quizId]
        );

        res.json({
            status: 'ok',
            success: true,
            data: {
                quiz: quizRes.rows[0],
                questions: questionsRes.rows
            }
        });
    } catch (err) {
        console.error('Error GET /api/quizzes/:identifier:', err);
        res.status(500).json({
            status: 'error',
            success: false,
            message: err.message || 'Gagal memuat data kuis.'
        });
    }
});

// POST simpan hasil pengerjaan kuis & tambah total_exp siswa secara aman (transaksional)
app.post('/api/quizzes/submit', async (req, res) => {
    const client = await pool.connect();
    try {
        const {
            quiz_id = 1,
            user_id = null,
            nis_nip = null,
            durasi_detik = 0,
            answers = []
        } = req.body || {};

        const resolvedQuizId = await resolveQuizId(quiz_id);
        const safeDurasiDetik = Math.max(0, parseInt(durasi_detik, 10) || 0);

        await client.query('BEGIN');

        // 1. Ambil metadata kuis
        const quizRes = await client.query(
            `SELECT q.id, q.judul, q.exp_reward, q.passing_score, q.badge_reward_id,
                    b.nama AS badge_nama, b.icon AS badge_icon
             FROM quizzes q
             LEFT JOIN badges b ON b.id = q.badge_reward_id
             WHERE q.id = $1`,
            [resolvedQuizId]
        );

        if (quizRes.rows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({
                status: 'error',
                success: false,
                message: 'Data kuis tidak ditemukan.'
            });
        }
        const quiz = quizRes.rows[0];

        // 2. Temukan & kunci baris user siswa agar update EXP aman (atomic transaction)
        let userRow = null;
        if (user_id !== null && user_id !== undefined && !Number.isNaN(Number(user_id))) {
            const uById = await client.query(
                `SELECT id, nis_nip, nama_lengkap, role, kelas, total_exp, level, level_title, exp_next_level
                 FROM users WHERE id = $1 FOR UPDATE`,
                [Number(user_id)]
            );
            if (uById.rows.length > 0) userRow = uById.rows[0];
        }

        if (!userRow && nis_nip) {
            const uByNis = await client.query(
                `SELECT id, nis_nip, nama_lengkap, role, kelas, total_exp, level, level_title, exp_next_level
                 FROM users WHERE nis_nip = $1 FOR UPDATE`,
                [String(nis_nip).trim()]
            );
            if (uByNis.rows.length > 0) userRow = uByNis.rows[0];
        }

        if (!userRow) {
            await client.query('ROLLBACK');
            return res.status(404).json({
                status: 'error',
                success: false,
                message: 'Akun siswa tidak ditemukan di database.'
            });
        }

        // 3. Ambil seluruh kunci soal milik kuis dari database
        const questionsRes = await client.query(
            `SELECT id, nomor_urut, kunci_jawaban, pembahasan, poin
             FROM questions
             WHERE quiz_id = $1
             ORDER BY nomor_urut ASC, id ASC`,
            [resolvedQuizId]
        );

        const dbQuestions = questionsRes.rows;
        if (dbQuestions.length === 0) {
            await client.query('ROLLBACK');
            return res.status(400).json({
                status: 'error',
                success: false,
                message: 'Belum ada butir soal untuk kuis ini.'
            });
        }

        // 4. Evaluasi jawaban siswa di sisi server (anti-manipulasi nilai dari client)
        const answerMap = new Map();
        if (Array.isArray(answers)) {
            answers.forEach(item => {
                if (item && item.question_id != null) {
                    answerMap.set(
                        Number(item.question_id),
                        String(item.selected || item.answer || '').trim().toUpperCase()
                    );
                }
            });
        }

        let jawabanBenar = 0;
        let jawabanSalah = 0;
        let totalPoin = 0;
        let earnedPoin = 0;

        const reviewList = dbQuestions.map(q => {
            const selected = answerMap.get(Number(q.id)) || '';
            const correctKey = String(q.kunci_jawaban || '').trim().toUpperCase();
            const isCorrect = selected !== '' && selected === correctKey;
            const poin = Number(q.poin || 20);

            totalPoin += poin;
            if (isCorrect) {
                jawabanBenar++;
                earnedPoin += poin;
            } else {
                jawabanSalah++;
            }

            return {
                question_id: q.id,
                nomor_urut: q.nomor_urut,
                selected: selected || null,
                correct_answer: correctKey,
                is_correct: isCorrect,
                pembahasan: q.pembahasan
            };
        });

        const totalSoal = dbQuestions.length;
        const score = totalPoin > 0 ? Math.round((earnedPoin / totalPoin) * 10000) / 100 : 0;
        const passingScore = Number(quiz.passing_score || 70);
        const isPassed = score >= passingScore;
        const maxExp = Number(quiz.exp_reward || 500);
        const expEarned = Math.round((score / 100) * maxExp);

        // 5. Hitung percobaan ke-berapa
        const attemptCountRes = await client.query(
            `SELECT COALESCE(MAX(attempt_number), 0) + 1 AS next_attempt
             FROM quiz_attempts
             WHERE quiz_id = $1 AND user_id = $2`,
            [resolvedQuizId, userRow.id]
        );
        const attemptNumber = Number(attemptCountRes.rows[0].next_attempt || 1);

        // 6. Simpan riwayat pengerjaan ke tabel quiz_attempts
        const insertAttemptSql = `
            INSERT INTO quiz_attempts (
                quiz_id, user_id, score, total_soal, jawaban_benar, jawaban_salah,
                durasi_detik, exp_earned, is_passed, attempt_number, answers_payload
            )
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11::jsonb)
            RETURNING id, quiz_id, user_id, score, total_soal, jawaban_benar, jawaban_salah, durasi_detik, exp_earned, is_passed, attempt_number, created_at
        `;
        const answersPayloadJson = JSON.stringify(
            reviewList.map(r => ({
                question_id: r.question_id,
                selected: r.selected,
                is_correct: r.is_correct
            }))
        );
        const insertAttemptParams = [
            resolvedQuizId,
            userRow.id,
            score,
            totalSoal,
            jawabanBenar,
            jawabanSalah,
            safeDurasiDetik,
            expEarned,
            isPassed,
            attemptNumber,
            answersPayloadJson
        ];

        let attemptRes;
        try {
            attemptRes = await client.query(insertAttemptSql, insertAttemptParams);
        } catch (attemptErr) {
            if (attemptErr.code === '23505' && attemptErr.constraint === 'quiz_attempts_pkey') {
                await client.query("SELECT setval('quiz_attempts_id_seq', COALESCE((SELECT MAX(id) FROM quiz_attempts), 1))");
                attemptRes = await client.query(insertAttemptSql, insertAttemptParams);
            } else {
                throw attemptErr;
            }
        }

        // 7. Tambah total_exp siswa (trigger trg_sync_user_level otomatis menghitung level, level_title, exp_next_level)
        const prevLevel = Number(userRow.level || 1);
        const updatedUserRes = await client.query(
            `UPDATE users
             SET total_exp = total_exp + $1,
                 last_active_date = CURRENT_DATE
             WHERE id = $2
             RETURNING id, nis_nip, nama_lengkap, role, kelas, total_exp, level, level_title, exp_next_level, streak_days`,
            [expEarned, userRow.id]
        );
        const updatedUser = updatedUserRes.rows[0];
        const leveledUp = Number(updatedUser.level) > prevLevel;

        // 8. Berikan lencana bonus jika lulus KKM & kuis memiliki badge_reward_id
        let badgeInfo = null;
        if (quiz.badge_reward_id) {
            let newlyUnlocked = false;
            if (isPassed) {
                const badgeInsert = await client.query(
                    `INSERT INTO user_badges (user_id, badge_id)
                     VALUES ($1, $2)
                     ON CONFLICT (user_id, badge_id) DO NOTHING
                     RETURNING id`,
                    [userRow.id, quiz.badge_reward_id]
                );
                newlyUnlocked = badgeInsert.rows.length > 0;
            }
            badgeInfo = {
                id: quiz.badge_reward_id,
                nama: quiz.badge_nama || 'Lencana Juara',
                icon: quiz.badge_icon || 'military_tech',
                unlocked: isPassed,
                newly_unlocked: newlyUnlocked
            };
        }

        await client.query('COMMIT');

        res.status(201).json({
            status: 'ok',
            success: true,
            message: `Kuis selesai! Skor ${score} (${jawabanBenar}/${totalSoal} benar) dan +${expEarned} EXP tersimpan.`,
            data: {
                attempt: attemptRes.rows[0],
                quiz_judul: quiz.judul,
                score,
                total_soal: totalSoal,
                jawaban_benar: jawabanBenar,
                jawaban_salah: jawabanSalah,
                durasi_detik: safeDurasiDetik,
                exp_earned: expEarned,
                passing_score: passingScore,
                is_passed: isPassed,
                leveled_up: leveledUp,
                previous_level: prevLevel,
                user: updatedUser,
                badge: badgeInfo,
                review: reviewList
            }
        });
    } catch (err) {
        await client.query('ROLLBACK');
        console.error('Error POST /api/quizzes/submit:', err);
        res.status(500).json({
            status: 'error',
            success: false,
            message: err.message || 'Gagal menyimpan hasil kuis ke database.'
        });
    } finally {
        client.release();
    }
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
    console.log(`Server berjalan di http://localhost:${PORT}`);
});