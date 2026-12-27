extends Node
# Semua data statis: bahan, pekerjaan, pelanggan, upgrade, pegawai.

const DIFF = {
	"Mudah": {"capital": 750000, "patience": 1.5, "tolerance": 1.5, "cost": 0.7, "ship": 0.6, "penalty": 0.5, "hints": true},
	"Normal": {"capital": 500000, "patience": 1.0, "tolerance": 1.0, "cost": 1.0, "ship": 1.0, "penalty": 1.0, "hints": true},
	"Hard": {"capital": 300000, "patience": 0.7, "tolerance": 0.75, "cost": 1.35, "ship": 1.25, "penalty": 1.75, "hints": false},
}

# id: [nama, kategori, harga dasar, deskripsi]
const ITEMS = {
	"benang_hitam": ["Benang Hitam", "Benang", 5000, "Benang polyester serbaguna."],
	"benang_putih": ["Benang Putih", "Benang", 5000, "Untuk kemeja dan seragam."],
	"benang_merah": ["Benang Merah", "Benang", 5500, "Warna cerah tidak mudah pudar."],
	"benang_biru": ["Benang Biru", "Benang", 5500, "Cocok untuk denim."],
	"benang_warna": ["Set Benang Warna", "Benang", 18000, "Aneka warna untuk bordir."],
	"benang_khusus": ["Benang Khusus Jeans", "Benang", 12000, "Tebal dan kuat."],
	"katun": ["Kain Katun 1m", "Kain", 28000, "Adem, mudah dijahit."],
	"denim": ["Kain Denim 1m", "Kain", 40000, "Denim tebal."],
	"satin": ["Kain Satin 1m", "Kain", 38000, "Halus mengilap."],
	"wol": ["Kain Wol 1m", "Kain", 65000, "Hangat, untuk jas."],
	"polyester": ["Kain Polyester 1m", "Kain", 24000, "Tidak mudah kusut."],
	"linen": ["Kain Linen 1m", "Kain", 45000, "Serat alami."],
	"jarum": ["Jarum Jahit", "Perlengkapan", 2000, "Satu jarum; bisa patah."],
	"kancing": ["Kancing", "Perlengkapan", 1500, "Kancing 4 lubang."],
	"resleting": ["Resleting", "Perlengkapan", 7000, "Resleting 20 cm."],
	"kapur": ["Kapur Kain", "Perlengkapan", 3000, "Penanda pola."],
	"peniti": ["Peniti", "Perlengkapan", 2500, "Penahan kain."],
	"pola": ["Kertas Pola", "Perlengkapan", 6000, "Untuk pakaian baru."],
	"gunting": ["Gunting Kain Tajam", "Perlengkapan", 65000, "Alat permanen: potong lebih mudah."],
	"meteran": ["Meteran Presisi", "Perlengkapan", 35000, "Alat permanen: ukur lebih mudah."],
	"mesin_listrik": ["Mesin Jahit Listrik", "Mesin", 850000, "Jahit lebih stabil."],
	"mesin_obras": ["Mesin Obras", "Mesin", 950000, "Wajib untuk obras. Level 3."],
	"mesin_bordir": ["Mesin Bordir", "Mesin", 1800000, "Untuk seragam. Level 4."],
	"mesin_manual": ["Mesin Jahit Manual", "Mesin", 350000, "Tetap jalan saat listrik padam."],
	"meja_jahit": ["Meja Jahit", "Perlengkapan Workshop", 220000, "Waktu kerja pegawai -5%."],
	"kursi": ["Kursi Tunggu", "Perlengkapan Workshop", 90000, "Kesabaran pelanggan +5%."],
	"lemari": ["Lemari Kain", "Perlengkapan Workshop", 300000, "Menambah kenyamanan toko."],
	"rak": ["Rak Penyimpanan", "Perlengkapan Workshop", 180000, "Menambah kenyamanan toko."],
	"lampu": ["Lampu Kerja", "Perlengkapan Workshop", 75000, "Toleransi mini-game +5%."],
	"qris": ["Standing QRIS", "Pembayaran", 120000, "Pelanggan bisa bayar scan QRIS. Biaya admin 0,7%."],
	"mesin_sablon": ["Mesin Sablon", "Mesin", 1400000, "Untuk kaos sablon. Level 4."],
	"tinta": ["Tinta Sablon", "Perlengkapan", 9000, "Tinta untuk sablon kaos."],
	"mesin_edc": ["Mesin EDC Kartu Debit", "Pembayaran", 950000, "Terima kartu ATM/debit. Biaya admin 1,5%."],
}
const DURABLE = ["gunting", "meteran", "mesin_listrik", "mesin_obras", "mesin_bordir", "mesin_sablon", "mesin_manual", "meja_jahit", "kursi", "lemari", "rak", "lampu", "qris", "mesin_edc"]

# nama, pengali harga, rating, pengali waktu kirim
const SELLERS = [["Toko Sinar Benang", 1.0, 4.8, 1.0], ["Grosir Tanah Abang", 0.88, 4.3, 1.4], ["Premium Tekstil", 1.18, 4.9, 0.8]]
const REVIEWS = ["Barang sesuai deskripsi.", "Pengiriman aman, penjual ramah.", "Kualitas bagus untuk harganya.", "Kemasan agak penyok, isinya oke."]
const SHIPPING = {"Reguler": [8000, 360], "Express": [18000, 150], "Instant": [35000, 30]}

const LEVELS = ["Penjahit Rumahan", "Toko Jahit Kecil", "Toko Jahit Berkembang", "Tailor Profesional", "Workshop Fashion", "Perusahaan Konveksi"]
# syarat naik ke level 2..6: [pesanan selesai, reputasi, biaya]
const LEVEL_REQ = [[5, 3.0, 300000], [15, 3.5, 900000], [30, 3.8, 2000000], [55, 4.0, 5000000], [90, 4.3, 12000000]]

# id: [nama barang, keluhan, level, upah dasar, kesulitan 1-5, langkah, bahan]
# langkah: periksa, ukur, pola, potong, benang, jahit, kancing, resleting, obras
# Pesanan desain dari HP/sosmed. Elemen ke-8 (true) menandai pesanan online.
const PLATFORMS = ["Instagram", "WhatsApp", "TikTok"]
const DM_NOTES = ["Ukuran M ya kak.", "Tolong dijahit rapi, buat acara minggu depan.", "Ukuran L, jangan terlalu ketat.", "Buat hadiah ulang tahun, mohon cepat ya.", "Bahannya yang adem ya kak.", "Boleh minta kancing/aksesoris senada?"]
const DM_NAMES = ["nadia", "rafi", "salsa", "dimas", "citra", "yoga", "anisa", "fikri", "tasya", "bagas", "livia", "reza"]

const JOBS = {
	"tambal_jeans": ["Celana Jeans", "Celana saya robek di bagian lutut, bisa diperbaiki?", 1, 25000, 2, ["periksa", "potong", "benang", "jahit", "periksa"], {"denim": 1, "benang_biru": 1}],
	"pendek": ["Celana Panjang", "Celananya kepanjangan, tolong dipendekkan.", 1, 20000, 1, ["ukur", "potong", "benang", "jahit", "periksa"], {"benang_hitam": 1}],
	"resleting": ["Jaket", "Resletingnya rusak, tidak bisa ditutup.", 1, 25000, 2, ["periksa", "benang", "resleting", "periksa"], {"resleting": 1, "benang_hitam": 1}],
	"kancing": ["Kemeja", "Kancing kemeja saya lepas.", 1, 12000, 1, ["periksa", "benang", "kancing", "periksa"], {"kancing": 3, "benang_putih": 1}],
	"jahitan": ["Rok Sekolah", "Jahitannya lepas di samping.", 1, 15000, 1, ["periksa", "benang", "jahit", "periksa"], {"benang_hitam": 1}],
	"tambal": ["Tas Kain", "Ada lubang, bisa ditambal?", 1, 18000, 1, ["periksa", "potong", "benang", "jahit"], {"katun": 1, "benang_merah": 1}],
	"lengan": ["Baju Batik", "Lengannya sobek dan kepanjangan.", 2, 30000, 2, ["ukur", "potong", "benang", "jahit", "periksa"], {"katun": 1, "benang_hitam": 1}],
	"kecil": ["Gaun", "Gaun ini kebesaran, tolong dikecilkan.", 2, 40000, 3, ["ukur", "potong", "benang", "jahit", "periksa"], {"benang_merah": 1}],
	"besar": ["Celana Kantor", "Sudah sempit, bisa dilonggarkan?", 2, 40000, 3, ["ukur", "potong", "benang", "jahit", "periksa"], {"polyester": 1, "benang_hitam": 1}],
	"kerah": ["Kemeja Kerja", "Kerahnya sudah rusak.", 2, 32000, 3, ["periksa", "potong", "benang", "jahit", "periksa"], {"katun": 1, "benang_putih": 1}],
	"baju_baru": ["Baju Baru", "Tolong buatkan baju dari kain.", 3, 90000, 4, ["ukur", "pola", "potong", "benang", "jahit", "obras", "kancing", "periksa"], {"katun": 2, "pola": 1, "kancing": 5, "benang_putih": 1}],
	"celana_baru": ["Celana Baru", "Saya mau pesan celana baru.", 3, 95000, 4, ["ukur", "pola", "potong", "benang", "jahit", "obras", "resleting", "periksa"], {"denim": 2, "pola": 1, "resleting": 1, "benang_khusus": 1}],
	"custom": ["Gaun Pesanan Khusus", "Saya ingin gaun untuk acara spesial.", 4, 250000, 5, ["ukur", "pola", "potong", "benang", "jahit", "obras", "resleting", "periksa"], {"satin": 3, "pola": 1, "resleting": 1, "benang_merah": 2}],
	"seragam_sekolah": ["Seragam Sekolah (6)", "Pesan enam seragam untuk les kami.", 5, 480000, 4, ["ukur", "pola", "potong", "benang", "jahit", "obras", "kancing", "periksa"], {"katun": 8, "pola": 2, "kancing": 30, "benang_putih": 3}],
	"seragam_kantor": ["Seragam Kantor (8)", "Kontrak seragam karyawan berlogo.", 5, 900000, 5, ["ukur", "pola", "potong", "benang", "jahit", "obras", "kancing", "periksa"], {"polyester": 12, "pola": 2, "kancing": 40, "benang_warna": 2}],
	"grosir": ["Pakaian Grosir (30)", "Produksi 30 kaus seragam perusahaan.", 6, 2200000, 5, ["pola", "potong", "benang", "jahit", "obras", "periksa"], {"katun": 30, "pola": 3, "benang_hitam": 8}],
	"bordir_logo": ["Seragam Bordir Logo (4)", "Tolong bordir logo usaha kami di empat seragam.", 4, 160000, 4, ["ukur", "potong", "bordir", "jahit", "periksa"], {"katun": 3, "benang_warna": 2, "benang_putih": 1}],
	"sablon_kaos": ["Kaos Sablon Komunitas (12)", "Sablon desain komunitas di 12 kaos.", 4, 280000, 3, ["pola", "sablon", "periksa"], {"katun": 6, "tinta": 3}],
	"bordir_jaket": ["Jaket Bordir Tim (6)", "Jaket tim dengan bordir nama dan logo.", 5, 520000, 5, ["ukur", "pola", "potong", "bordir", "jahit", "obras", "periksa"], {"polyester": 6, "benang_warna": 3, "resleting": 6, "benang_hitam": 2}],
	"d_kaos": ["Kaos Desain Sendiri", "Pesanan desain dari sosmed.", 2, 45000, 2, ["ukur", "pola", "potong", "jahit", "periksa"], {"katun": 1, "benang_putih": 1}, true],
	"d_kemeja": ["Kemeja Desain Sendiri", "Pesanan desain dari sosmed.", 2, 70000, 3, ["ukur", "pola", "potong", "jahit", "kancing", "periksa"], {"katun": 1, "benang_putih": 1, "kancing": 6}, true],
	"d_rok": ["Rok Desain Sendiri", "Pesanan desain dari sosmed.", 2, 60000, 3, ["ukur", "pola", "potong", "jahit", "resleting", "periksa"], {"polyester": 1, "benang_hitam": 1, "resleting": 1}, true],
	"d_dress": ["Dress Desain Sendiri", "Pesanan desain dari sosmed.", 3, 120000, 4, ["ukur", "pola", "potong", "jahit", "resleting", "periksa"], {"satin": 1, "benang_putih": 1, "resleting": 1}, true]
}
const STEP_NAMES = {"periksa": "Pemeriksaan kain", "ukur": "Pengukuran", "pola": "Membuat pola", "potong": "Pemotongan kain", "benang": "Memasang benang", "jahit": "Proses menjahit", "kancing": "Memasang kancing", "resleting": "Memasang resleting", "obras": "Obras tepi", "bordir": "Bordir logo", "sablon": "Sablon kaos"}

# tipe: pengali budget, pengali kesabaran
const CUSTOMERS = {"Pelajar": [0.85, 1.1], "Pekerja Kantoran": [1.1, 1.0], "Ibu Rumah Tangga": [0.95, 1.2], "Mahasiswa": [0.9, 1.0], "Pengusaha": [1.35, 0.85], "Pelanggan Kaya": [1.7, 0.9], "Pelanggan Biasa": [1.0, 1.0], "Pelanggan Terburu-buru": [1.4, 0.55]}
const NAMES = ["Sari", "Budi", "Dewi", "Agus", "Rina", "Joko", "Putri", "Andi", "Maya", "Rizki", "Lina", "Bayu", "Wati", "Fajar"]

const UPGRADES = {
	"ruang": ["Perbesar Ruangan (Ruang Kedua)", 17000000, "Buka ruang jahit kedua: +6 meja mesin, +4 batas pegawai, +4 kapasitas pesanan.", 3],
	"lantai": ["Ganti Lantai Kayu", 250000, "Kepuasan pelanggan +3.", 1],
	"dinding": ["Cat Dinding Baru", 200000, "Kepuasan pelanggan +3.", 1],
	"interior": ["Dekorasi Interior", 350000, "Kesabaran +10%.", 2],
	"gudang": ["Ruang Gudang", 600000, "Diskon 5% di GASS MART.", 3],
	"ruang_pegawai": ["Ruang Pegawai", 800000, "Pegawai bekerja 15% lebih cepat.", 3],
}

# Level mesin jahit utama: [nama, biaya naik ke level ini, bonus toleransi]
const MACHINE_LV = [["Standar", 0, 0.0], ["Servis Besar", 250000, 0.08], ["Motor Dinamo", 550000, 0.16], ["Presisi Pro", 1000000, 0.25]]

const ROLES = {"Penjahit": 60000, "Kasir": 40000, "Pemotong Kain": 45000, "Petugas Toko": 35000}

# warna kain di mini-game
const FABRIC_COL = {"denim": "3d5a8c", "katun": "efe6d2", "satin": "b0405a", "wol": "6b5a4a", "polyester": "5a6a7a", "linen": "d8c9a3"}

# ---------- pembayaran ----------
# id: [nama, biaya admin]
const PAY = {"tunai": ["Tunai", 0.0], "qris": ["QRIS", 0.007], "debit": ["Kartu Debit (EDC)", 0.015], "transfer": ["Transfer", 0.0]}
const PAY_WEIGHTS = {
	"Pelajar": {"tunai": 40, "qris": 55, "debit": 5}, "Mahasiswa": {"tunai": 30, "qris": 60, "debit": 10},
	"Pelanggan Kaya": {"tunai": 10, "qris": 30, "debit": 60}, "Pengusaha": {"tunai": 20, "qris": 40, "debit": 40},
	"default": {"tunai": 45, "qris": 40, "debit": 15}}
const BILLS = [100000, 50000, 20000, 10000, 5000, 2000, 1000, 500]
const BILL_COL = {100000: "c0392b", 50000: "3a78b5", 20000: "4f9a6a", 10000: "8a5fb8", 5000: "a67c52", 2000: "8b95a1", 1000: "c9a43a", 500: "b8b8b8"}

# ---------- pelanggan langganan (cerita berlanjut) ----------
# tiap tahap: [daftar pekerjaan (diambil yang sesuai level), kalimat pelanggan, hadiah teks]
const NPCS = {
	"rini": {"name": "Bu Rini", "type": "Ibu Rumah Tangga", "bio": "Ibu dua anak, tetangga toko. Hobi arisan dan suka kebaya.", "stages": [
		[["kecil", "lengan", "jahitan"], "Saya mau rapikan baju buat arisan minggu ini.", "Bu Rini jadi pelanggan tetap."],
		[["kecil", "kerah", "lengan"], "Anak saya mau lamaran, tolong jahitkan yang rapi ya.", "Bu Rini memberi tip Rp50.000."],
		[["custom", "baju_baru", "kecil"], "Alhamdulillah anak saya menikah! Tolong buatkan baju pengantin ibu.", "Bu Rini membawa kue dan merekomendasikan tokomu."]]},
	"budi": {"name": "Pak Budi", "type": "Pekerja Kantoran", "bio": "Staf kantor yang sering lembur. Selalu minta cepat dan rapi.", "stages": [
		[["besar", "kerah", "pendek"], "Kemeja kerja saya sempit, bisa cepat?", "Pak Budi mulai percaya."],
		[["besar", "kerah", "celana_baru"], "Saya naik jabatan, butuh pakaian kerja yang lebih pantas.", "Pak Budi memberi tip Rp75.000."],
		[["seragam_kantor", "celana_baru", "baju_baru"], "Kantor saya mau pesan seragam, saya rekomendasikan tokomu.", "Kontrak seragam kantor datang lewat Pak Budi."]]},
	"siti": {"name": "Siti", "type": "Pelajar", "bio": "Siswi SMA yang mau ikut lomba fashion sekolah.", "stages": [
		[["jahitan", "pendek", "kancing"], "Rok sekolahku robek, kak. Bisa hari ini?", "Siti senang dengan hasilnya."],
		[["tambal", "kecil", "lengan"], "Aku mau ikut lomba fashion, bantu rapikan bajuku ya.", "Siti memberi tip Rp25.000."],
		[["baju_baru", "kecil", "lengan"], "Aku juara 2 lomba! Ini baju yang kupakai, kakak yang jahit!", "Siti mempostingmu di sosmed. Pengikut +40."]]},
	"raka": {"name": "Raka", "type": "Mahasiswa", "bio": "Mahasiswa desain yang suka bikin kaos sendiri.", "stages": [
		[["tambal_jeans", "pendek", "kancing"], "Jeans andalanku bolong, kak.", "Raka jadi langganan."],
		[["tambal_jeans", "lengan", "besar"], "Mau jahit jaket angkatan, bisa dirapikan?", "Raka memberi tip Rp30.000."],
		[["baju_baru", "celana_baru", "kecil"], "Karya tugas akhirku butuh jahitan rapi. Percaya sama kakak.", "Raka membagikan portofoliomu. Pengikut +40."]]},
	"joko": {"name": "Pak Joko", "type": "Pengusaha", "bio": "Pemilik warung makan besar. Tegas soal harga.", "stages": [
		[["besar", "kerah", "lengan"], "Celemek dan seragam warung saya perlu dirapikan.", "Pak Joko mulai menghargai tokomu."],
		[["seragam_kantor", "seragam_sekolah", "baju_baru"], "Saya mau seragam untuk pegawai warung.", "Pak Joko memberi tip Rp100.000."],
		[["grosir", "seragam_kantor", "custom"], "Saya buka cabang baru. Tolong penuhi seragam semua pegawai.", "Pak Joko jadi mitra tetap: reputasi naik."]]},
	"laras": {"name": "Nyonya Laras", "type": "Pelanggan Kaya", "bio": "Kolektor kebaya dan gaun. Hanya percaya jahitan terbaik.", "min_level": 4, "stages": [
		[["custom", "kecil"], "Saya dengar tokomu bagus. Buktikan dengan gaun ini.", "Nyonya Laras terkesan."],
		[["custom", "kecil", "baju_baru"], "Saya perlu busana untuk gala amal.", "Nyonya Laras memberi tip Rp200.000."],
		[["custom", "seragam_kantor"], "Saya mau kamu jadi penjahit langganan keluarga saya.", "Nyonya Laras membawa teman-teman sosialitanya: reputasi naik."]]},
}

# ---------- event musiman (satu tahun = 96 hari) ----------
const YEAR_DAYS = 96
const EVENTS = [
	{"name": "Tahun Ajaran Baru", "from": 8, "to": 16, "spawn": 1.4, "budget": 1.0, "bias": ["seragam_sekolah", "jahitan", "pendek", "kancing"], "col": "5a7fa8", "tip": "Banyak pesanan seragam dan perbaikan sekolah."},
	{"name": "Agustusan 17", "from": 34, "to": 40, "spawn": 1.2, "budget": 1.05, "bias": ["baju_baru", "kerah", "tambal"], "col": "b8503f", "tip": "Pesanan baju untuk lomba dan karnaval."},
	{"name": "Lebaran", "from": 56, "to": 68, "spawn": 1.65, "budget": 1.25, "bias": ["baju_baru", "custom", "kecil", "celana_baru"], "col": "4f8f5f", "tip": "Toko ramai sekali, budget pelanggan naik."},
	{"name": "Natal dan Tahun Baru", "from": 84, "to": 94, "spawn": 1.3, "budget": 1.15, "bias": ["custom", "baju_baru", "kecil"], "col": "c8643a", "tip": "Pesanan gaun dan busana pesta meningkat."},
]

# ---------- spesialisasi pegawai ----------
# id: [nama, deskripsi, biaya latihan, peran]
const SPECS = {
	"cepat": ["Penjahit Kilat", "Kecepatan kerja +20%.", 250000, "Penjahit"],
	"teliti": ["Penjahit Teliti", "Kualitas tiap langkah +10.", 250000, "Penjahit"],
	"desain": ["Spesialis Desain", "Pesanan online dibayar +20%, kualitas +6.", 400000, "Penjahit"],
	"ramah": ["Kasir Ramah", "Kesabaran pelanggan +10%.", 200000, "Kasir"],
	"presisi": ["Potong Presisi", "Bonus pemotong menjadi +35%.", 250000, "Pemotong Kain"],
	"sigap": ["Petugas Sigap", "Kepuasan pelanggan +2.", 150000, "Petugas Toko"],
}

# ---------- pencapaian ----------
# id: [nama, deskripsi, kunci statistik, target]
const ACHIEVEMENTS = {
	"a1": ["Jahitan Pertama", "Selesaikan 1 pesanan.", "done", 1],
	"a2": ["Seratus Pesanan", "Selesaikan 100 pesanan.", "done", 100],
	"a3": ["Bintang Lima", "Dapat 10 ulasan bintang 5.", "stars5", 10],
	"a4": ["Sempurna", "Hasil kualitas 98% ke atas, 5 kali.", "perfect", 5],
	"a5": ["Selebgram Jahit", "Selesaikan 10 pesanan online.", "online", 10],
	"a6": ["Cashless", "Terima 15 pembayaran QRIS.", "qris", 15],
	"a7": ["Mesin Gesek", "Terima 10 pembayaran kartu debit.", "debit", 10],
	"a8": ["Berani Mahal", "Jual 10 pesanan dengan harga MAHAL.", "mahal", 10],
	"a9": ["Juragan", "Kumpulkan pemasukan Rp10.000.000.", "earned", 10000000],
	"a10": ["Bos Tim", "Rekrut 5 pegawai.", "hired", 5],
	"a11": ["Ruang Kedua", "Buka ruang kedua.", "ruang", 1],
	"a12": ["Sahabat Pelanggan", "Selesaikan 3 cerita pelanggan langganan.", "story", 3],
	"a13": ["Rajin Belanja", "Belanja di GASS MART 10 kali.", "mart", 10],
	"a14": ["Misi Harian", "Selesaikan 10 misi harian.", "missions", 10],
	"a15": ["Konglomerat Jahit", "Capai level 6.", "level", 6],
	"a16": ["Menang dari Saingan", "Lewati 14 hari dengan saingan aktif.", "rival_days", 14],
	"a17": ["Grosir Handal", "Beli 100 lembar kain grosir.", "bulk", 100],
	"a18": ["Bebas Utang", "Lunasi pinjaman bank.", "loan_paid", 1],
	"a19": ["Guru Magang", "Ajari magang 5 kali.", "teach", 5],
	"a20": ["Juragan Cabang", "Jalankan cabang 10 hari.", "branch_days", 10],
	"a21": ["Tahan Banting", "Hadapi 5 kejadian tak terduga.", "incident", 5],
	"a22": ["Fotografer", "Ambil 5 foto di studio.", "foto", 5],
	"a23": ["Ahli Bordir", "Selesaikan 8 langkah bordir.", "bordir", 8],
	"a24": ["Raja Sablon", "Selesaikan 8 langkah sablon.", "sablon", 8],
}

# ---------- misi harian ----------
# [teks, kunci statistik, target, hadiah uang]
const MISSION_POOL = [
	["Selesaikan %d pesanan hari ini", "done", [2, 3, 4], 80000],
	["Raih %d ulasan bintang 5", "stars5", [1, 2], 120000],
	["Jual %d pesanan dengan harga MAHAL", "mahal", [1, 2], 100000],
	["Terima %d pembayaran QRIS", "qris", [1, 2], 70000],
	["Terima %d pembayaran kartu debit", "debit", [1], 90000],
	["Selesaikan %d pesanan online", "online", [1], 110000],
	["Belanja di GASS MART %d kali", "mart", [1], 60000],
	["Hasil kualitas 98%% ke atas %d kali", "perfect", [1], 130000],
	["Ambil %d foto di studio HP", "foto", [1], 90000],
	["Beli kain grosir %d lembar", "bulk", [10, 20], 100000],
]

# ---------- bab cerita ----------
# [judul, deskripsi, kunci, target, hadiah uang, hadiah reputasi]
const CHAPTERS = [
	["Mulai dari Nol", "Selesaikan 3 pesanan pertamamu.", "done", 3, 100000, 0.0],
	["Pelanggan Puas", "Dapat 3 ulasan bintang 5.", "stars5", 3, 150000, 0.05],
	["Naik Kelas", "Capai level 2.", "level", 2, 200000, 0.0],
	["Toko Online", "Selesaikan 2 pesanan online dari HP.", "online", 2, 250000, 0.05],
	["Era Cashless", "Terima 3 pembayaran QRIS.", "qris", 3, 300000, 0.0],
	["Tim Pertama", "Rekrut 2 pegawai.", "hired", 2, 300000, 0.05],
	["Tailor Profesional", "Capai level 4.", "level", 4, 800000, 0.1],
	["Ruang Kedua", "Buka ruang kedua toko.", "ruang", 1, 1500000, 0.1],
	["Bintang Empat Setengah", "Capai reputasi 4,5.", "rep", 4.5, 2000000, 0.0],
	["Perusahaan Konveksi", "Capai level 6.", "level", 6, 5000000, 0.0],
]

# ---------- aksesoris karakter utama ----------
# id: [nama, syarat teks, kunci syarat, nilai]
const OUTFITS = {
	"polos": ["Celemek Standar", "Sejak awal", "", 0],
	"pita": ["Pita Ukur di Leher", "Level 2", "level", 2],
	"topi": ["Topi Penjahit", "Level 3", "level", 3],
	"kacamata": ["Kacamata Bulat", "Selesaikan 20 pesanan", "done", 20],
	"selendang": ["Selendang Batik", "Selesaikan 1 cerita pelanggan", "story", 1],
	"blazer": ["Blazer Bos", "Capai level 5", "level", 5],
}

# ---------- v0.9 ----------
const FABRICS = ["katun", "denim", "satin", "polyester", "linen", "wol"]
const BULK_MIN = 10
const LOAN_TERMS = [[1000000, 10], [3000000, 10], [8000000, 14], [20000000, 20]]  # jumlah, hari cicilan
const LOAN_RATE = 0.12
const INSURANCE_PRICE = 400000
const INSURANCE_DAYS = 7
const INTERN_DAYS = 5
const BRANCH_PRICE = 24000000
const BRANCH_UPGRADE = [0, 0, 8000000, 14000000]  # harga naik ke level 2 dan 3 (indeks = level tujuan)
const BRANCH_STRATEGY = {"hemat": ["Hemat", 0.85, 0.0, "Biaya turun, pemasukan turun."], "normal": ["Normal", 1.0, 0.0, "Seimbang."], "promo": ["Promo besar", 1.3, 0.12, "Pemasukan naik, risiko keluhan lebih besar."]}
const BACKDROPS = {"krem": ["Krem hangat", "e9e2d2"], "biru": ["Biru langit", "a9cdea"], "merah": ["Merah bata", "c9604a"], "hijau": ["Hijau sage", "a9c3a1"], "gelap": ["Hitam studio", "1b1a1f"]}
