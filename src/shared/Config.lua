--!strict
-- Dosen Simulator: Kampus Nusantara
-- Central balance + content configuration (shared by server and client).

local Config = {}

Config.GAME_NAME = "DOSEN SIMULATOR"
Config.SUBTITLE = "Kampus Nusantara"
Config.VERSION = "1.0.0"
Config.DATA_SCHEMA = 1
Config.DATASTORE_NAME = "DosenSimulator_Data_v1"
Config.LEADERBOARD_NAME = "DosenSimulator_Leaderboard_v1"

Config.STARTING = {
	money = 500,
	energy = 100,
	rep = 5,
	level = 1,
	xp = 0,
	skillPoints = 1,
	researchPoints = 0,
}

Config.MAX_ENERGY = 100
Config.SAVE_INTERVAL = 60
Config.PROMPT_DISTANCE = 13

-- XP needed to advance FROM the given level to the next level.
function Config.xpForLevel(level: number): number
	return 80 + (math.max(1, level) - 1) * 55
end

-- ---------------------------------------------------------------------------
-- Academic career
-- ---------------------------------------------------------------------------
Config.SKILL_ORDER = { "teaching", "research", "communication", "administration", "leadership" }

Config.SKILLS = {
	teaching = {
		name = "Teaching",
		icon = "📚",
		desc = "Bonus gaji mengajar +8% per level.",
	},
	research = {
		name = "Research",
		icon = "🔬",
		desc = "Bonus hadiah riset +8% per level.",
	},
	communication = {
		name = "Communication",
		icon = "💬",
		desc = "Bonus hadiah konsultasi +10% per level.",
	},
	administration = {
		name = "Administration",
		icon = "🗂️",
		desc = "Bonus hadiah rapat +10% per level.",
	},
	leadership = {
		name = "Leadership",
		icon = "🌟",
		desc = "Pendapatan kampus +5% per level.",
	},
}

Config.SKILL_MAX = 10

Config.RANKS = {
	{ name = "Dosen Baru", minLevel = 1, minRep = 0, icon = "🌱" },
	{ name = "Dosen Tetap", minLevel = 2, minRep = 12, icon = "📗" },
	{ name = "Asisten Ahli", minLevel = 4, minRep = 24, icon = "📘" },
	{ name = "Lektor", minLevel = 6, minRep = 40, icon = "📙" },
	{ name = "Lektor Kepala", minLevel = 9, minRep = 65, icon = "📕" },
	{ name = "Guru Besar", minLevel = 12, minRep = 100, icon = "🏆" },
}

-- ---------------------------------------------------------------------------
-- Teaching minigame
-- ---------------------------------------------------------------------------
Config.TEACHING = {
	energy = 20,
	cooldown = 10,
	questionCount = 4,
	timePerQuestion = 14,
	basePay = 100,
	baseXp = 40,
	xpPerCorrect = 20,
	gradeBonus = { [0] = 0, [1] = 0, [2] = 30, [3] = 70, [4] = 120 },
	gradeName = {
		[0] = "Perlu Evaluasi",
		[1] = "Perlu Evaluasi",
		[2] = "Cukup Baik",
		[3] = "Baik Sekali",
		[4] = "Luar Biasa!",
	},
}

Config.CLASS_QUESTIONS = {
	{
		id = "sleepy",
		student = "Budi",
		emoji = "😴",
		archetype = "The Sleepy",
		title = "Ada yang terlelap...",
		prompt = "Budi tertidur pulas di baris belakang saat kamu menjelaskan teori. Apa yang kamu lakukan?",
		answers = {
			{ text = "Tegur dengan pertanyaan ringan dan ajak dia berdiskusi", ok = true },
			{ text = "Diamkan saja, nanti juga bangun sendiri", ok = false },
			{ text = "Suruh keluar kelas tanpa penjelasan", ok = false },
		},
		explain = "Teguran ringan menjaga suasana kelas tetap hidup tanpa mempermalukan mahasiswa.",
	},
	{
		id = "gamer",
		student = "Rizky",
		emoji = "🎮",
		archetype = "The Gamer",
		title = "Ranked match di jam kuliah",
		prompt = "Rizky asyik bermain game di balik meja saat materi berlangsung. Respons terbaikmu?",
		answers = {
			{ text = "Kaitkan materi dengan game-nya, lalu minta dia menutup layar", ok = true },
			{ text = "Rebut ponselnya di depan kelas", ok = false },
			{ text = "Biarkan, yang penting kelas tidak ribut", ok = false },
		},
		explain = "Mengaitkan materi dengan minat mahasiswa membuat mereka merasa dilibatkan.",
	},
	{
		id = "questioner",
		student = "Sari",
		emoji = "🙋‍♀️",
		archetype = "The Questioner",
		title = "Pertanyaan di luar dugaan",
		prompt = "Sari bertanya tentang hal yang belum kamu bahas dan kamu belum tahu jawabannya. Apa yang kamu katakan?",
		answers = {
			{ text = "Akui belum dibahas, catat pertanyaannya untuk pertemuan berikutnya", ok = true },
			{ text = "Bilang pertanyaannya tidak penting", ok = false },
			{ text = "Mengarang jawaban agar terlihat pintar", ok = false },
		},
		explain = "Kejujuran akademik justru meningkatkan kepercayaan mahasiswa.",
	},
	{
		id = "projector",
		student = "Tim Teknisi",
		emoji = "📽️",
		archetype = "Gangguan Teknis",
		title = "Proyektor mati mendadak",
		prompt = "Di tengah presentasi, proyektor mati total. Kelas mulai gaduh. Apa langkahmu?",
		answers = {
			{ text = "Lanjutkan dengan papan tulis dan diskusi kelompok", ok = true },
			{ text = "Batalkan kelas dan pulang", ok = false },
			{ text = "Duduk menunggu teknisi tanpa memberi instruksi", ok = false },
		},
		explain = "Rencana cadangan membuat kelas tetap produktif meski fasilitas bermasalah.",
	},
	{
		id = "deadline",
		student = "Dimas",
		emoji = "⏰",
		archetype = "The Deadline Fighter",
		title = "Telat lima menit",
		prompt = "Dimas mengumpulkan tugas lima menit setelah tenggat karena ikut lomba. Sikapmu?",
		answers = {
			{ text = "Terima dengan catatan pengurangan kecil yang transparan", ok = true },
			{ text = "Nilai nol, aturan adalah aturan", ok = false },
			{ text = "Abaikan saja, tidak perlu dicatat", ok = false },
		},
		explain = "Kebijakan yang jelas dan manusiawi tetap menjaga keadilan bagi semua mahasiswa.",
	},
	{
		id = "dominant",
		student = "Nadia",
		emoji = "🗣️",
		archetype = "The Group Leader",
		title = "Satu suara mendominasi",
		prompt = "Nadia terus menjawab dan mahasiswa lain mulai diam. Apa yang kamu lakukan?",
		answers = {
			{ text = "Puji jawabannya lalu arahkan pertanyaan ke mahasiswa lain", ok = true },
			{ text = "Suruh Nadia diam sampai kelas selesai", ok = false },
			{ text = "Biarkan sampai diskusi selesai", ok = false },
		},
		explain = "Pemimpin kelompok yang baik membantu semua orang mendapat ruang bicara.",
	},
	{
		id = "leak",
		student = "Fajar",
		emoji = "🕵️",
		archetype = "The Deadline Fighter",
		title = "Minta bocoran soal",
		prompt = "Fajar menghampiri meja dosen dan meminta bocoran soal ujian. Bagaimana responsmu?",
		answers = {
			{ text = "Tolak dengan tegas lalu bagikan kisi-kisi umum ke seluruh kelas", ok = true },
			{ text = "Beri bocoran sedikit saja asal dia tenang", ok = false },
			{ text = "Marahi dia di depan kelas", ok = false },
		},
		explain = "Kisi-kisi yang adil membantu semua mahasiswa tanpa membocorkan soal.",
	},
	{
		id = "noisy",
		student = "Kelas",
		emoji = "📣",
		archetype = "Suasana Kelas",
		title = "Kelas mulai ramai",
		prompt = "Saat kamu menjelaskan, banyak mahasiswa mengobrol sendiri. Apa yang paling efektif?",
		answers = {
			{ text = "Adakan kuis cepat berhadiah poin untuk memikat perhatian", ok = true },
			{ text = "Naikkan suara sampai terdengar", ok = false },
			{ text = "Tinggalkan kelas beberapa menit", ok = false },
		},
		explain = "Interaksi singkat lebih efektif daripada berbicara lebih keras.",
	},
	{
		id = "offtopic",
		student = "Bagas",
		emoji = "💡",
		archetype = "The Genius",
		title = "Pertanyaan di luar topik",
		prompt = "Bagas mengajukan pertanyaan menarik tapi di luar topik perkuliahan hari ini. Sikapmu?",
		answers = {
			{ text = "Akui menarik, jadwalkan diskusi setelah kelas", ok = true },
			{ text = "Potong pembicaraannya dengan kasar", ok = false },
			{ text = "Ikuti terus sampai kelas bubar", ok = false },
		},
		explain = "Menghargai rasa ingin tahu tanpa mengorbankan agenda kelas adalah seni mengajar.",
	},
	{
		id = "ghost",
		student = "Yoga",
		emoji = "👻",
		archetype = "The Ghost",
		title = "Si Ghost muncul",
		prompt = "Yoga, mahasiswa yang jarang terlihat, tiba-tiba hadir dan tampak kebingungan. Apa yang kamu lakukan?",
		answers = {
			{ text = "Sambut dan beri kesempatan mengejar materi lewat teman sebangku", ok = true },
			{ text = "Sindir ketidakhadirannya di depan kelas", ok = false },
			{ text = "Abaikan karena dia memang jarang masuk", ok = false },
		},
		explain = "Sambutan hangat membuat mahasiswa yang tertinggal lebih mungkin kembali aktif.",
	},
	{
		id = "unprepared",
		student = "Kelompok 3",
		emoji = "😰",
		archetype = "The Group Leader",
		title = "Kelompok belum siap",
		prompt = "Kelompok 3 belum siap presentasi karena file tertinggal. Kelas menunggu. Apa keputusanmu?",
		answers = {
			{ text = "Beri 5 menit menyusun versi ringkas, lalu presentasi", ok = true },
			{ text = "Hukum seluruh kelompok dengan nilai nol", ok = false },
			{ text = "Ganti dengan ceramah tambahan dua jam", ok = false },
		},
		explain = "Solusi proporsional tetap menguji mahasiswa tanpa merusak suasana belajar.",
	},
	{
		id = "consolation",
		student = "Laras",
		emoji = "😢",
		archetype = "The Sleepy",
		title = "Nilai di bawah ekspektasi",
		prompt = "Laras menangis karena nilainya jauh di bawah target. Bagaimana kamu menanggapinya?",
		answers = {
			{ text = "Ajak bicara empat mata, jelaskan evaluasi dan langkah perbaikan", ok = true },
			{ text = "Langsung naikkan nilainya agar dia berhenti menangis", ok = false },
			{ text = "Katakan bahwa itu memang salahnya sendiri", ok = false },
		},
		explain = "Umpan balik yang jelas dan empatik membantu mahasiswa tumbuh.",
	},
}

-- ---------------------------------------------------------------------------
-- Consultation & meeting (one-scenario interactive activities)
-- ---------------------------------------------------------------------------
Config.CONSULT = {
	energy = 10,
	cooldown = 4,
	basePay = 30,
	bonusPay = 25,
	baseXp = 18,
	bonusXp = 12,
	baseRep = 1,
	bonusRep = 2,
}

Config.MEETING = {
	energy = 15,
	cooldown = 8,
	basePay = 40,
	bonusPay = 25,
	baseXp = 20,
	bonusXp = 12,
	baseRep = 1,
	bonusRep = 1,
}

Config.CONSULT_SCENARIOS = {
	{
		id = "signature",
		student = "Mahasiswa Bimbingan",
		emoji = "📄",
		title = "Minta tanda tangan",
		prompt = "Seorang mahasiswa meminta tanda tangan dosen pembimbing untuk formulir seminar proposal. Kamu sedang sibuk menilai tugas.",
		answers = {
			{ text = "Periksa kelengkapan berkas sebentar, lalu tanda tangani", ok = true },
			{ text = "Tanda tangani tanpa melihat berkas sama sekali", ok = false },
			{ text = "Katakan datang lagi minggu depan tanpa alasan", ok = false },
		},
		explain = "Pemeriksaan singkat memastikan berkas benar dan mahasiswa tetap terbantu.",
	},
	{
		id = "thesis",
		student = "Putri",
		emoji = "📚",
		title = "Bimbingan skripsi",
		prompt = "Putri bingung menentukan rumusan masalah skripsi dan datanya belum lengkap.",
		answers = {
			{ text = "Bantu mempersempit masalah lalu buat target bimbingan mingguan", ok = true },
			{ text = "Bilang saja 'pokoknya ikuti contoh kakak tingkat'", ok = false },
			{ text = "Minta dia mengganti judul tanpa penjelasan", ok = false },
		},
		explain = "Target yang jelas membuat proses bimbingan lebih terarah.",
	},
	{
		id = "grade",
		student = "Andi",
		emoji = "📝",
		title = "Protes nilai",
		prompt = "Andi merasa nilainya tidak adil dan meminta rincian penilaian.",
		answers = {
			{ text = "Tunjukkan rubrik penilaian dan jelaskan cara perhitungannya", ok = true },
			{ text = "Langsung tambah nilai supaya dia berhenti protes", ok = false },
			{ text = "Tolak tanpa mendengar alasannya", ok = false },
		},
		explain = "Transparansi rubrik meredakan konflik dan menjaga kredibilitas penilaian.",
	},
	{
		id = "research",
		student = "Dewi",
		emoji = "🔎",
		title = "Izin penelitian",
		prompt = "Dewi meminta izin melakukan wawancara untuk proyek penelitiannya di lingkungan kampus.",
		answers = {
			{ text = "Setujui dengan catatan etika penelitian dan jadwal yang jelas", ok = true },
			{ text = "Setujui saja tanpa syarat apa pun", ok = false },
			{ text = "Larang karena merepotkan", ok = false },
		},
		explain = "Persetujuan bersyarat melindungi responden sekaligus mendukung riset mahasiswa.",
	},
}

Config.MEETING_SCENARIOS = {
	{
		id = "schedule",
		student = "Bu Ratna, Ketua Prodi",
		emoji = "🧑‍💼",
		title = "Rapat mendadak",
		prompt = "Ketua prodi mengadakan rapat mendadak untuk membahas jadwal ujian yang bentrok dengan kegiatan mahasiswa.",
		answers = {
			{ text = "Usulkan solusi jadwal alternatif dengan data yang jelas", ok = true },
			{ text = "Diam saja sepanjang rapat", ok = false },
			{ text = "Setujui semua usulan tanpa membaca datanya", ok = false },
		},
		explain = "Usulan berbasis data membuat rapat lebih produktif dan keputusan lebih baik.",
	},
	{
		id = "accreditation",
		student = "Pak Hendra, Dekan",
		emoji = "🏛️",
		title = "Persiapan akreditasi",
		prompt = "Dekan meminta setiap dosen melengkapi dokumen pembelajaran untuk visitasi akreditasi minggu depan.",
		answers = {
			{ text = "Susun daftar dokumen, bagi tugas tim, dan tetapkan tenggat", ok = true },
			{ text = "Kumpulkan seadanya di hari terakhir", ok = false },
			{ text = "Serahkan semuanya ke asisten tanpa koordinasi", ok = false },
		},
		explain = "Perencanaan tim yang rapi mencegah kerja lembur di menit terakhir.",
	},
	{
		id = "budget",
		student = "Bu Maya, Bagian Keuangan",
		emoji = "💼",
		title = "Rapat anggaran",
		prompt = "Rapat membahas penghematan anggaran laboratorium. Beberapa alat sudah rusak dan perlu diganti.",
		answers = {
			{ text = "Ajukan prioritas perbaikan berdasarkan dampak ke mahasiswa", ok = true },
			{ text = "Minta anggaran dipotong untuk semua unit", ok = false },
			{ text = "Tunda pembahasan tanpa memberi masukan", ok = false },
		},
		explain = "Prioritas berbasis dampak membantu keputusan anggaran yang sulit.",
	},
}

-- ---------------------------------------------------------------------------
-- Library
-- ---------------------------------------------------------------------------
Config.LIBRARY = {
	energy = 10,
	cooldown = 6,
	xp = 28,
	rp = 2,
}

-- ---------------------------------------------------------------------------
-- Research
-- ---------------------------------------------------------------------------
Config.RESEARCH = {
	reviewSeconds = 15,
	analysisEnergy = 12,
	writeEnergy = 15,
}

Config.RESEARCH_TOPICS = {
	{
		id = "literasi",
		name = "Literasi Digital Mahasiswa",
		field = "Pendidikan",
		icon = "📱",
		desc = "Survei kebiasaan belajar digital 120 mahasiswa di kampus.",
		levelReq = 1,
		dataSteps = 3,
		stepEnergy = 8,
		reward = { money = 220, xp = 70, rep = 4, rp = 3 },
		result = "Diterima di Jurnal Pendidikan Nusantara",
	},
	{
		id = "umkm",
		name = "AI untuk UMKM",
		field = "Teknologi",
		icon = "🤖",
		desc = "Rancang model adopsi AI untuk pedagang kecil di sekitar kampus.",
		levelReq = 3,
		dataSteps = 4,
		stepEnergy = 10,
		reward = { money = 450, xp = 130, rep = 8, rp = 6 },
		result = "Diterima di Jurnal Teknologi Terapan",
	},
	{
		id = "pangan",
		name = "Ketahanan Pangan Nusantara",
		field = "Sains",
		icon = "🌾",
		desc = "Studi rantai pasok pangan lokal bersama mitra daerah.",
		levelReq = 6,
		dataSteps = 5,
		stepEnergy = 12,
		reward = { money = 850, xp = 240, rep = 14, rp = 10 },
		result = "Diterima di Jurnal Riset Unggulan",
	},
}

-- ---------------------------------------------------------------------------
-- Shop / canteen
-- ---------------------------------------------------------------------------
Config.SHOP_ORDER = { "kopi", "gorengan", "nasipadang" }
Config.SHOP = {
	kopi = { name = "Kopi Dosen", icon = "☕", price = 25, energy = 30, desc = "Hangat, pahit, bikin semangat." },
	gorengan = { name = "Gorengan Kantin", icon = "🥟", price = 40, energy = 50, desc = "Renyah, cocok saat istirahat." },
	nasipadang = { name = "Nasi Padang Komplit", icon = "🍛", price = 70, energy = 100, desc = "Mengenyangkan sampai kelas sore." },
}

-- ---------------------------------------------------------------------------
-- Quests (sequential main mission chain)
-- ---------------------------------------------------------------------------
Config.QUESTS = {
	{
		title = "Dosen Baru Beraksi",
		desc = "Selesaikan 1 sesi mengajar di Ruang Kelas A.",
		target = 1,
		metric = "teachingSessions",
		reward = { money = 150, xp = 40, rep = 3 },
		hint = "Datangi Ruang Kelas A di sisi barat utara plaza, lalu tekan prompt di podium.",
	},
	{
		title = "Dengar Curhat Mahasiswa",
		desc = "Selesaikan 1 sesi konsultasi di Kantor Dosen.",
		target = 1,
		metric = "consultations",
		reward = { money = 100, xp = 30, rep = 2 },
		hint = "Kantor Dosen ada di tengah deretan gedung utara plaza.",
	},
	{
		title = "Mulai Meneliti",
		desc = "Terbitkan 1 publikasi dari Lab Riset.",
		target = 1,
		metric = "publications",
		reward = { money = 250, xp = 80, rep = 5, rp = 3 },
		hint = "Buka Lab Riset, pilih topik, kumpulkan data, analisis, tulis, lalu kirim ke jurnal.",
	},
	{
		title = "Punya Kampus Sendiri",
		desc = "Beli Lahan Kampus Mandiri.",
		target = 1,
		metric = "campusOwned",
		reward = { money = 400, xp = 100, rep = 5 },
		hint = "Gunakan Portal Kampus di sebelah kiri area spawn, lalu kelola papan lahannya.",
	},
	{
		title = "Bata Pertama",
		desc = "Bangun 1 fasilitas di kampusmu.",
		target = 1,
		metric = "campusBuildings",
		reward = { money = 300, xp = 90, rep = 4 },
		hint = "Buka tab Kampus, pilih lahan kosong, lalu bangun Ruang Kelas pertamamu.",
	},
	{
		title = "Cari Rekan Kerja",
		desc = "Rekrut 1 dosen atau staf administrasi.",
		target = 1,
		metric = "campusStaff",
		reward = { money = 200, xp = 80, rep = 3 },
		hint = "Di tab Kampus bagian Dosen & Staf, rekrut orang pertama untuk timmu.",
	},
	{
		title = "Sambut Mahasiswa",
		desc = "Miliki 15 mahasiswa aktif di kampusmu.",
		target = 15,
		metric = "campusStudents",
		reward = { money = 400, xp = 120, rep = 6 },
		hint = "Mahasiswa datang tiap siklus. Gunakan Promosi Kampus untuk mempercepat pendaftaran.",
	},
	{
		title = "Kampus Berkembang",
		desc = "Naikkan institusi menjadi Sekolah Tinggi.",
		target = 2,
		metric = "campusTier",
		reward = { money = 800, xp = 200, rep = 10, rp = 5 },
		hint = "Sekolah Tinggi butuh 2 gedung, 15 mahasiswa, dan 20 reputasi.",
	},
	{
		title = "Menuju Institut",
		desc = "Naikkan institusi menjadi Institut.",
		target = 3,
		metric = "campusTier",
		reward = { money = 1500, xp = 350, rep = 15, rp = 5 },
		hint = "Institut butuh 4 gedung, 40 mahasiswa, 1 program studi, dan 45 reputasi.",
	},
	{
		title = "Universitas Impian",
		desc = "Naikkan institusi menjadi Universitas.",
		target = 4,
		metric = "campusTier",
		reward = { money = 3000, xp = 500, rep = 25, rp = 10 },
		hint = "Universitas butuh 6 gedung, 80 mahasiswa, 2 program studi, dan 80 reputasi.",
	},
}

-- ---------------------------------------------------------------------------
-- University tycoon
-- ---------------------------------------------------------------------------
Config.PLOT = {
	landCost = 500,
	pads = 8,
	cols = 6,
	rows = 5,
	spacingX = 112,
	spacingZ = 104,
	startX = -280,
	startZ = 250,
	padsX = { -36, -12, 12, 36 },
	padsZ = { -20, 8 },
	arrival = Vector3.new(0, 4.5, 44),
	padSize = Vector3.new(20, 0.4, 22),
}

-- World-space position of a player's personal plot.
function Config.plotOrigin(slot: number): Vector3
	local n = math.max(1, slot) - 1
	local col = n % Config.PLOT.cols
	local row = math.floor(n / Config.PLOT.cols)
	return Vector3.new(Config.PLOT.startX + col * Config.PLOT.spacingX, 0, Config.PLOT.startZ + row * Config.PLOT.spacingZ)
end

function Config.plotPadPosition(slot: number, pad: number): Vector3
	local origin = Config.plotOrigin(slot)
	local i = math.clamp(pad, 1, Config.PLOT.pads) - 1
	local col = i % 4
	local row = math.floor(i / 4)
	return origin + Vector3.new(Config.PLOT.padsX[col + 1], 0, Config.PLOT.padsZ[row + 1])
end

Config.CAMPUS = {
	cycle = 12,
	baseTuition = 6,
	satisfactionBase = 50,
	enrollMinSatisfaction = 35,
	promoCost = 120,
	promoStudents = 6,
	promoRep = 1,
	promoCooldown = 20,
	maxLevel = 3,
	staffMax = 8,
}

Config.BUILDING_ORDER = { "classroom", "library", "complab", "reallab", "canteen", "auditorium", "dorm", "sport" }

Config.BUILDINGS = {
	classroom = {
		name = "Ruang Kelas",
		icon = "🏫",
		price = 800,
		cap = 20,
		quality = 8,
		upkeep = 12,
		color = Color3.fromRGB(46, 134, 193),
		desc = "Kapasitas 20 mahasiswa. Jantung setiap kampus.",
	},
	library = {
		name = "Perpustakaan",
		icon = "📚",
		price = 1100,
		cap = 5,
		quality = 12,
		upkeep = 15,
		color = Color3.fromRGB(146, 84, 52),
		desc = "Kualitas +12. Tempat mahasiswa mengejar referensi.",
	},
	complab = {
		name = "Lab Komputer",
		icon = "💻",
		price = 1500,
		cap = 15,
		quality = 12,
		upkeep = 20,
		color = Color3.fromRGB(31, 160, 170),
		desc = "Kapasitas 15, kualitas +12. Syarat program Informatika.",
	},
	reallab = {
		name = "Lab Riset",
		icon = "🧪",
		price = 1700,
		cap = 5,
		quality = 15,
		upkeep = 22,
		color = Color3.fromRGB(126, 87, 194),
		desc = "Kualitas +15. Syarat program Ilmu Kesehatan.",
	},
	canteen = {
		name = "Kantin Kampus",
		icon = "🍜",
		price = 900,
		cap = 0,
		quality = 9,
		upkeep = 12,
		color = Color3.fromRGB(230, 126, 34),
		desc = "Kualitas +9. Mahasiswa senang, pendaftar betah.",
	},
	auditorium = {
		name = "Auditorium",
		icon = "🎤",
		price = 2300,
		cap = 35,
		quality = 20,
		upkeep = 32,
		color = Color3.fromRGB(192, 57, 43),
		desc = "Kapasitas 35, kualitas +20. Untuk seminar dan wisuda.",
	},
	dorm = {
		name = "Asrama",
		icon = "🛏️",
		price = 1900,
		cap = 15,
		quality = 10,
		upkeep = 22,
		color = Color3.fromRGB(211, 84, 0),
		desc = "Kapasitas 15, kualitas +10. Mahasiswa rantau tenang.",
	},
	sport = {
		name = "Lapangan Olahraga",
		icon = "⚽",
		price = 1400,
		cap = 0,
		quality = 11,
		upkeep = 15,
		color = Color3.fromRGB(39, 174, 96),
		desc = "Kualitas +11. Sehat jasmani, semangat kuliah.",
	},
}

function Config.buildingStats(typeId: string, level: number)
	local cfg = Config.BUILDINGS[typeId]
	if not cfg then
		return nil
	end
	local lv = math.clamp(level or 1, 1, Config.CAMPUS.maxLevel)
	return {
		capacity = math.floor(cfg.cap * (1 + 0.5 * (lv - 1)) + 0.5),
		quality = math.floor(cfg.quality * (1 + 0.4 * (lv - 1)) + 0.5),
		upkeep = math.floor(cfg.upkeep * (1 + 0.25 * (lv - 1)) + 0.5),
	}
end

function Config.upgradeCost(typeId: string, currentLevel: number): number
	local cfg = Config.BUILDINGS[typeId]
	if not cfg then
		return 0
	end
	if currentLevel >= Config.CAMPUS.maxLevel then
		return 0
	end
	return math.floor(cfg.price * 0.55 * currentLevel + 0.5)
end

Config.PROGRAM_ORDER = { "informatika", "bisnis", "kesehatan" }

Config.PROGRAMS = {
	informatika = {
		name = "Informatika",
		icon = "💻",
		cost = 500,
		repReq = 15,
		reqBuilding = "complab",
		fee = 3,
		quality = 5,
		cap = 10,
		desc = "Biaya kuliah +3/mhs, kualitas +5, kapasitas +10.",
	},
	bisnis = {
		name = "Manajemen & Bisnis",
		icon = "📈",
		cost = 600,
		repReq = 20,
		reqBuilding = "library",
		fee = 2,
		quality = 4,
		cap = 5,
		desc = "Biaya kuliah +2/mhs, kualitas +4, kapasitas +5.",
	},
	kesehatan = {
		name = "Ilmu Kesehatan",
		icon = "🩺",
		cost = 900,
		repReq = 35,
		reqBuilding = "reallab",
		fee = 4,
		quality = 6,
		cap = 10,
		desc = "Biaya kuliah +4/mhs, kualitas +6, kapasitas +10.",
	},
}

Config.STAFF_ORDER = { "dosen", "admin" }

Config.STAFF = {
	dosen = {
		name = "Dosen",
		icon = "👩‍🏫",
		hireCost = 300,
		salary = 25,
		quality = 5,
		satisfaction = 0,
		desc = "Kualitas +5. Gaji 25/siklus.",
	},
	admin = {
		name = "Staf Admin",
		icon = "🧑‍💼",
		hireCost = 180,
		salary = 15,
		quality = 1,
		satisfaction = 3,
		desc = "Kepuasan +3, kualitas +1. Gaji 15/siklus.",
	},
}

Config.TIERS = {
	{
		name = "Akademi",
		icon = "🏫",
		minBuildings = 0,
		minStudents = 0,
		minPrograms = 0,
		minRep = 0,
		bonus = 0,
		reward = nil,
	},
	{
		name = "Sekolah Tinggi",
		icon = "🏛️",
		minBuildings = 2,
		minStudents = 15,
		minPrograms = 0,
		minRep = 20,
		bonus = 0.05,
		reward = { money = 250, xp = 100, rep = 5 },
	},
	{
		name = "Institut",
		icon = "🏛️",
		minBuildings = 4,
		minStudents = 40,
		minPrograms = 1,
		minRep = 45,
		bonus = 0.12,
		reward = { money = 600, xp = 200, rep = 10 },
	},
	{
		name = "Universitas",
		icon = "🎓",
		minBuildings = 6,
		minStudents = 80,
		minPrograms = 2,
		minRep = 80,
		bonus = 0.25,
		reward = { money = 1500, xp = 400, rep = 20, rp = 10 },
	},
}

return Config
