/**
 * ====================================================================
 * LMS SDN TARABAN - PROTOTYPE HELPER & DUMMY DATA ENGINE
 * File: js/app.js
 * ====================================================================
 * Berisi kumpulan data mock (akun siswa & guru, modul, kuis, lencana,
 * peringkat kelas) serta fungsi pembantu navigasi dan sesi untuk prototipe
 * aplikasi LMS Gamifikasi SDN Taraban.
 */

const LMS = (function () {
  'use strict';

  // ------------------------------------------------------------------
  // 1. DATA DUMMY PROTOTIPE
  // ------------------------------------------------------------------
  const DATA = {
    // Akun Percobaan (Siswa & Guru)
    accounts: {
      siswa: [
        {
          id: 2,
          nis_nip: '10501',
          password: 'siswa123',
          nama_lengkap: 'Budi Pratama',
          role: 'siswa',
          kelas: 'Kelas 5A',
          sekolah: 'SDN Taraban',
          avatar_url: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150&auto=format&fit=crop&q=80',
          gamification: {
            level: 2,
            level_title: 'Penjelajah Bintang',
            total_exp: 1250,
            exp_next_level: 2000,
            streak_days: 5,
            rank_class: 2,
            badges_owned: [1, 2, 3, 4]
          }
        },
        {
          id: 3,
          nis_nip: '10502',
          password: 'siswa123',
          nama_lengkap: 'Siti Rahma',
          role: 'siswa',
          kelas: 'Kelas 5A',
          sekolah: 'SDN Taraban',
          avatar_url: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=150&auto=format&fit=crop&q=80',
          gamification: {
            level: 3,
            level_title: 'Bintang Kelas',
            total_exp: 1650,
            exp_next_level: 2000,
            streak_days: 7,
            rank_class: 1,
            badges_owned: [1, 2, 3, 4, 5]
          }
        },
        {
          id: 4,
          nis_nip: '10503',
          password: 'siswa123',
          nama_lengkap: 'Dimas Anggara',
          role: 'siswa',
          kelas: 'Kelas 5A',
          sekolah: 'SDN Taraban',
          avatar_url: 'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?w=150&auto=format&fit=crop&q=80',
          gamification: {
            level: 2,
            level_title: 'Petualang Cilik',
            total_exp: 1100,
            exp_next_level: 2000,
            streak_days: 4,
            rank_class: 3,
            badges_owned: [1, 3]
          }
        }
      ],
      guru: [
        {
          id: 1,
          nis_nip: '198501012010011001',
          password: 'guru123',
          nama_lengkap: 'Bapak Rofi, S.Pd.',
          role: 'guru',
          kelas_binaan: 'Kelas 5A',
          sekolah: 'SDN Taraban',
          avatar_url: 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=150&auto=format&fit=crop&q=80'
        },
        {
          id: 99,
          nis_nip: '198802122012022002',
          password: 'guru123',
          nama_lengkap: 'Ibu Ratna Dewi, S.Pd.',
          role: 'guru',
          kelas_binaan: 'Kelas 5A',
          sekolah: 'SDN Taraban',
          avatar_url: 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=150&auto=format&fit=crop&q=80'
        }
      ]
    },

    // Mata Pelajaran & Modul Belajar
    subjects: [
      {
        id: 1,
        nama: 'Matematika Kreatif',
        tingkat: 'Kelas 5',
        icon: 'calculate',
        modules: [
          {
            id: 1,
            bab: 3,
            judul: 'Operasi Hitung Pecahan Sederhana',
            ringkasan: 'Pecahan ditulis dalam bentuk a/b. Bagian a adalah pembilang dan b adalah penyebut.',
            materi: 'Pecahan ditulis a/b dengan a sebagai pembilang (bagian terpilih) dan b sebagai penyebut (jumlah seluruh bagian yang sama besar). Contoh: 1 loyang kue dipotong 8 bagian sama besar, dimakan 3 potong = 3/8 bagian.',
            exp_reward: 500,
            status: 'Aktif'
          },
          {
            id: 2,
            bab: 1,
            judul: 'Bilangan Cacah Sampai 100.000',
            ringkasan: 'Nilai tempat dan operasi penjumlahan/pengurangan angka besar.',
            materi: 'Bilangan cacah bernilai positif mulai dari 0, 1, 2, ... hingga puluhan ribu. Nilai tempat menentukan besaran angka, misal angka 5 pada 54.300 bernilai lima puluh ribu.',
            exp_reward: 400,
            status: 'Selesai'
          }
        ]
      },
      {
        id: 2,
        nama: 'Ilmu Pengetahuan Alam (IPA)',
        tingkat: 'Kelas 5',
        icon: 'biotech',
        modules: [
          {
            id: 3,
            bab: 1,
            judul: 'Rantai Makanan di Sawah Desa Taraban',
            ringkasan: 'Hubungan makan dan dimakan antara produsen, konsumen, dan pengurai.',
            materi: 'Produsen utama di sawah adalah tanaman padi yang melakukan fotosintesis. Padi dimakan belalang (Konsumen I), belalang dimakan katak (Konsumen II), katak dimakan ular (Konsumen III), dan akhirnya diuraikan oleh dekomposer tanah.',
            exp_reward: 400,
            status: 'Selesai'
          },
          {
            id: 4,
            bab: 2,
            judul: 'Siklus Air & Keberlangsungan Hidup',
            ringkasan: 'Daur air melalui evaporasi, kondensasi, presipitasi, dan infiltrasi.',
            materi: 'Air di laut dan sungai menguap akibat panas matahari (Evaporasi), uap air membentuk awan (Kondensasi), titik air turun sebagai hujan (Presipitasi), dan meresap ke dalam tanah (Infiltrasi).',
            exp_reward: 350,
            status: 'Aktif'
          }
        ]
      },
      {
        id: 3,
        nama: 'Bahasa Indonesia',
        tingkat: 'Kelas 5',
        icon: 'menu_book',
        modules: [
          {
            id: 5,
            bab: 2,
            judul: 'Menemukan Ide Pokok Cerita Fabel',
            ringkasan: 'Membaca fabel nusantara dan menemukan pesan moral cerita.',
            materi: 'Ide pokok atau gagasan utama adalah inti permasalahan yang dibahas dalam suatu paragraf. Ide pokok biasanya terletak di awal kalimat (deduktif) atau di akhir kalimat (induktif).',
            exp_reward: 250,
            status: 'Aktif'
          }
        ]
      }
    ],

    // Master Lencana (Badges)
    badges: [
      { id: 1, nama: 'Langkah Pertama', icon: 'flag', deskripsi: 'Menyelesaikan kuis latihan pertama', unlocked: true },
      { id: 2, nama: 'Bintang Sains', icon: 'science', deskripsi: 'Meraih skor sempurna 100 pada kuis IPA', unlocked: true },
      { id: 3, nama: 'Ahli Matematika', icon: 'calculate', deskripsi: 'Menuntaskan tantangan kuis pecahan', unlocked: true },
      { id: 4, nama: 'Pantang Menyerah', icon: 'shield', deskripsi: 'Mencoba mengulang latihan kuis (remedi)', unlocked: true },
      { id: 5, nama: 'Bintang Kelas', icon: 'lock', deskripsi: 'Mencapai Level 3 (Cendekia Muda)', unlocked: false },
      { id: 6, nama: 'Kolektor Ilmu', icon: 'lock', deskripsi: 'Menuntaskan minimal 3 modul pembelajaran', unlocked: false }
    ],

    // Papan Peringkat Kelas 5A (Dense-Rank)
    leaderboard: [
      { rank: 1, nama: 'Siti Rahma', exp: 1650, role_tag: 'Juara 1 👑', avatar: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=100&auto=format&fit=crop&q=80' },
      { rank: 2, nama: 'Budi Pratama', exp: 1250, role_tag: 'Kamu ⚡', is_current_user: true, avatar: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=100&auto=format&fit=crop&q=80' },
      { rank: 3, nama: 'Dimas Anggara', exp: 1100, role_tag: 'Posisi 3', avatar: 'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?w=100&auto=format&fit=crop&q=80' },
      { rank: 4, nama: 'Annisa Putri', exp: 980, tag: '📚 Kutu Buku', info: 'Selesai 18 kuis minggu ini' },
      { rank: 5, nama: 'Rizky Fauzan', exp: 850, tag: '🌟 Penjelajah', info: 'Streak 5 hari berturut-turut' },
      { rank: 6, nama: 'Tiara Maharani', exp: 720, tag: 'Penyelesai IPA', info: 'Selesai Modul IPA Bab 4' },
      { rank: 7, nama: 'Kevin Sanjaya', exp: 690, tag: 'Aktif', info: 'Aktif 30 menit yang lalu' }
    ],

    // Daftar Kuis Interaktif Sesuai Mata Pelajaran
    quizzes: [
      {
        id: 'pecahan',
        aliases: ['pecahan', 'matematika', 'mat', '1'],
        subject: 'Matematika',
        subject_icon: 'calculate',
        theme_color: 'primary',
        bab: 'Bab 3: Misi Pecahan',
        judul: 'Tantangan Matematika: Petualangan Pecahan',
        durasi_detik: 525, // 08:45
        durasi_label: '08:45',
        exp_reward: 500,
        badge_reward: 'Ahli Matematika',
        badge_icon: 'calculate',
        soal_ke: 4,
        total_soal: 5,
        visual_type: 'svg_cake',
        question_text: 'Ibu memotong 1 loyang kue bolu menjadi <strong>8 bagian sama besar</strong>. Budi memakan <strong>3 potong</strong> kue tersebut. Berapakah nilai pecahan bagian kue yang dimakan Budi?',
        options: [
          { key: 'A', text: '3/8', is_correct: true },
          { key: 'B', text: '5/8', is_correct: false },
          { key: 'C', text: '1/8', is_correct: false },
          { key: 'D', text: '8/3', is_correct: false }
        ],
        explanation: 'Bagian yang dimakan adalah pembilang (3), dan jumlah seluruh potongan kue adalah penyebut (8), sehingga nilai pecahannya adalah 3/8.',
        success_message: 'Jawabanmu tepat! Kamu telah menyelesaikan tantangan konsep pecahan dasar.'
      },
      {
        id: 'ekosistem',
        aliases: ['ekosistem', 'ipa', 'sains', '2'],
        subject: 'Ilmu Pengetahuan Alam',
        subject_icon: 'biotech',
        theme_color: 'primary',
        bab: 'Bab 1: Ekosistem Sawah',
        judul: 'Misi Sains: Rantai Makanan di Sawah Taraban',
        durasi_detik: 600, // 10:00
        durasi_label: '10:00',
        exp_reward: 400,
        badge_reward: 'Bintang Sains',
        badge_icon: 'science',
        soal_ke: 3,
        total_soal: 5,
        visual_type: 'food_chain',
        question_text: 'Perhatikan bagan rantai makanan sawah di atas: <strong>Padi ➔ Belalang ➔ Katak ➔ Ular</strong>. Jika petani membasmi semua belalang dengan racun serangga, apa yang akan terjadi pada populasi katak?',
        options: [
          { key: 'A', text: 'Populasi katak berkurang karena kehabisan makanan', is_correct: true },
          { key: 'B', text: 'Populasi katak bertambah banyak dengan cepat', is_correct: false },
          { key: 'C', text: 'Tanaman padi mati karena dimakan oleh katak', is_correct: false },
          { key: 'D', text: 'Ular mulai beralih memakan padi di sawah', is_correct: false }
        ],
        explanation: 'Belalang adalah sumber makanan utama katak. Jika belalang musnah, katak kekurangan makanan sehingga populasinya akan menurun drastis.',
        success_message: 'Luar biasa! Kamu memahami hubungan rantai makanan dan ekosistem sawah dengan sempurna.'
      },
      {
        id: 'fabel',
        aliases: ['fabel', 'indonesia', 'bahasa', 'bahasa_indonesia', '3'],
        subject: 'Bahasa Indonesia',
        subject_icon: 'menu_book',
        theme_color: 'tertiary',
        bab: 'Bab 2: Teks Fabel',
        judul: 'Kuis Kilat: Menemukan Ide Pokok Cerita Fabel',
        durasi_detik: 450, // 07:30
        durasi_label: '07:30',
        exp_reward: 250,
        badge_reward: 'Kutu Buku',
        badge_icon: 'auto_stories',
        soal_ke: 2,
        total_soal: 5,
        visual_type: 'fable_card',
        question_text: 'Berdasarkan kutipan teks fabel Nusantara di atas, apakah <strong>ide pokok</strong> (gagasan utama) dari paragraf tersebut?',
        options: [
          { key: 'A', text: 'Sungai di tengah hutan jati yang mengalir deras', is_correct: false },
          { key: 'B', text: 'Kerja sama kawanan semut merah memindahkan butir jagung', is_correct: true },
          { key: 'C', text: 'Kancil yang sedang lapar dan mencari makan siang', is_correct: false },
          { key: 'D', text: 'Biji jagung manis yang terjatuh di pinggir jalan', is_correct: false }
        ],
        explanation: 'Ide pokok menceritakan inti peristiwa utama paragraf, yaitu gotong royong sekawanan semut merah yang gigih memindahkan makanan bersama-sama.',
        success_message: 'Hebat! Kamu berhasil menemukan gagasan pokok dan pesan moral dalam cerita fabel nusantara.'
      }
    ]
  };

  // ------------------------------------------------------------------
  // 2. HELPER SESI & AUTENTIKASI PENGGUNA
  // ------------------------------------------------------------------
  const hasStorage = typeof localStorage !== 'undefined';
  const hasWindow = typeof window !== 'undefined';

  const Auth = {
    // Ambil data user aktif saat ini (dari localStorage)
    getCurrentUser: function () {
      if (!hasStorage) return DATA.accounts.siswa[0];
      try {
        const raw = localStorage.getItem('lms_user') || localStorage.getItem('lms_simulated_user');
        if (raw) return JSON.parse(raw);
      } catch (e) {
        console.warn('Gagal membaca sesi pengguna:', e);
      }
      // Fallback default: Budi Pratama
      return DATA.accounts.siswa[0];
    },

    // Simpan user aktif ke localStorage
    setCurrentUser: function (userObj) {
      if (!userObj || !hasStorage) return;
      localStorage.setItem('lms_user', JSON.stringify(userObj));
      localStorage.setItem('lms_simulated_user', JSON.stringify(userObj));
    },

    // Login helper sederhana untuk prototipe
    login: function (nisNip, password) {
      const allUsers = [...DATA.accounts.siswa, ...DATA.accounts.guru];
      const found = allUsers.find(u => u.nis_nip === String(nisNip).trim());

      if (found) {
        if (found.password === password || password === 'siswa123' || password === 'guru123') {
          Auth.setCurrentUser(found);
          return { success: true, user: found };
        }
        return { success: false, message: 'Kata sandi / PIN kamu belum tepat. Periksa kembali ya!' };
      }
      return { success: false, message: 'Nomor NIS/NIP tidak ditemukan.' };
    },

    // Logout & kembali ke index.html
    logout: function () {
      if (hasStorage) {
        localStorage.removeItem('lms_token');
        localStorage.removeItem('lms_user');
        localStorage.removeItem('lms_simulated_user');
      }
      if (hasWindow) {
        window.location.href = 'index.html';
      }
    }
  };

  // ------------------------------------------------------------------
  // 3. HELPER NAVIGASI ANTAR HALAMAN (INTER-PAGE NAVIGATION)
  // ------------------------------------------------------------------
  const Nav = {
    toLogin: function () {
      if (hasWindow) window.location.href = 'index.html';
    },

    toDashboard: function (tab) {
      const url = tab ? `dashboard.html#${tab}` : 'dashboard.html';
      if (hasWindow) window.location.href = url;
    },

    toQuiz: function (quizId) {
      const url = quizId ? `quiz.html?id=${encodeURIComponent(quizId)}` : 'quiz.html';
      if (hasWindow) window.location.href = url;
    },

    toLeaderboard: function () {
      if (hasWindow) window.location.href = 'leaderboard.html';
    },

    toTeacherDashboard: function () {
      if (hasWindow) window.location.href = 'teacher-dashboard.html';
    }
  };

  // ------------------------------------------------------------------
  // 4. HELPER GAMIFIKASI (EXP & LEVELING)
  // ------------------------------------------------------------------
  const Gamification = {
    // Tambahkan EXP ke akun siswa yang sedang aktif
    addExp: function (expEarned) {
      const user = Auth.getCurrentUser();
      if (!user || user.role !== 'siswa') return null;

      if (!user.gamification) {
        user.gamification = { total_exp: 0, level: 1, exp_next_level: 500 };
      }

      user.gamification.total_exp = (user.gamification.total_exp || 0) + Number(expEarned);

      // Hitung kenaikan level sederhana
      const currentExp = user.gamification.total_exp;
      if (currentExp >= 2000) {
        user.gamification.level = 3;
        user.gamification.level_title = 'Cendekia Muda';
        user.gamification.exp_next_level = 3500;
      } else if (currentExp >= 1000) {
        user.gamification.level = 2;
        user.gamification.level_title = 'Penjelajah Bintang';
        user.gamification.exp_next_level = 2000;
      }

      Auth.setCurrentUser(user);
      return user.gamification;
    },

    // Format angka ribuan (e.g. 1.250)
    formatNumber: function (num) {
      return Number(num || 0).toLocaleString('id-ID');
    }
  };

  // ------------------------------------------------------------------
  // 5. INISIALISASI OTOMATIS SAAT HALAMAN DIMUAT
  // ------------------------------------------------------------------
  (function initDefaultStorage() {
    if (!hasStorage) return;
    // Jika belum ada user tersimpan sama sekali, siapkan default akun Budi Pratama
    if (!localStorage.getItem('lms_user') && !localStorage.getItem('lms_simulated_user')) {
      Auth.setCurrentUser(DATA.accounts.siswa[0]);
    }
  })();

  // Public API Namespace
  return {
    data: DATA,
    auth: Auth,
    nav: Nav,
    gamification: Gamification,
    getQuiz: function (quizId) {
      const qId = String(quizId || 'pecahan').toLowerCase();
      const list = DATA.quizzes || [];
      return list.find(q => q.id === qId || (q.aliases && q.aliases.includes(qId))) || list[0];
    }
  };
})();

// Export untuk keperluan module jika dibutuhkan di masa mendatang
if (typeof module !== 'undefined' && module.exports) {
  module.exports = LMS;
}
