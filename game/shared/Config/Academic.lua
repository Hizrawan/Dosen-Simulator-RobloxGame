--!strict
-- Karier dosen: jabatan, angka kredit (KUM), penelitian, pengabdian, kerja sampingan, layanan, BKD.
local A = {}
A.BaseKum = 100 -- modal ijazah S2
A.Kinds = {
	{ id = "ajar", cap = 16, icon = "🏫", color = "FF8A2B", name = { "Pengajaran", "Teaching" } },
	{ id = "riset", cap = 60, icon = "🔬", color = "8E5BEF", name = { "Penelitian", "Research" } },
	{ id = "abdi", cap = 18, icon = "🤲", color = "35B558", name = { "Pengabdian", "Community" } },
	{ id = "tunjang", cap = 10, icon = "📎", color = "2F7DEB", name = { "Penunjang", "Support" } },
} :: { any }
A.OverCap = 0.2 -- nilai KUM setelah batas harian terlewati
-- kum, pub, abdi, intl = syarat untuk MENCAPAI jabatan ini
A.Ranks = {
	{ kum = 0, name = { "Tenaga Pengajar", "Instructor" }, short = "Pengajar", color = "9AA5B8", perk = { "Tas selempang", "Sling bag" } },
	{ kum = 150, pub = 1, abdi = 1, intl = 0, name = { "Asisten Ahli", "Assistant Lecturer" }, short = "Asisten Ahli", color = "3FBF5F", perk = { "Batik, motor kampus, kerja Narasumber", "Batik, scooter, Speaker job" } },
	{ kum = 200, pub = 3, abdi = 3, intl = 0, name = { "Lektor (200)", "Assistant Professor" }, short = "Lektor", color = "1FB5A6", perk = { "Jurnal Sinta 2, 2 riset sekaligus", "Sinta 2 journals, 2 studies at once" } },
	{ kum = 300, pub = 6, abdi = 6, intl = 0, name = { "Lektor (300)", "Assistant Professor II" }, short = "Lektor", color = "2F7DEB", perk = { "Jas dosen, jurnal Scopus Q3", "Lecturer suit, Scopus Q3 journals" } },
	{ kum = 400, pub = 9, abdi = 9, intl = 1, name = { "Lektor Kepala (400)", "Associate Professor" }, short = "Lektor Kepala", color = "5B5BEF", perk = { "3 riset sekaligus", "3 studies at once" } },
	{ kum = 550, pub = 13, abdi = 13, intl = 2, name = { "Lektor Kepala (550)", "Associate Professor II" }, short = "Lektor Kepala", color = "9A4DFF", perk = { "Mobil golf, jurnal Scopus Q1", "Golf cart, Scopus Q1 journals" } },
	{ kum = 700, pub = 17, abdi = 17, intl = 4, name = { "Lektor Kepala (700)", "Associate Professor III" }, short = "Lektor Kepala", color = "C14DFF", perk = { "4 riset sekaligus", "4 studies at once" } },
	{ kum = 850, pub = 22, abdi = 22, intl = 6, name = { "Guru Besar", "Professor" }, short = "Guru Besar", color = "FF9F1C", perk = { "Toga dan aura buku", "Gown and book aura" } },
	{ kum = 1050, pub = 28, abdi = 28, intl = 9, name = { "Guru Besar Utama", "Distinguished Professor" }, short = "Guru Besar Utama", color = "FF3D71", perk = { "Patung dirimu di kampus", "Your own statue on campus" } },
} :: { any }
A.RankIncome = 0.1 -- +10% pemasukan tiap jabatan
A.PubIncome = 0.01 -- +1% tiap publikasi (sitasi), maksimal 50%
A.PubIncomeMax = 0.5
A.Fields = {
	{ icon = "💻", name = { "Teknologi AI", "AI Technology" } }, { icon = "🩺", name = { "Kesehatan", "Health" } }, { icon = "🌱", name = { "Lingkungan", "Environment" } },
	{ icon = "📈", name = { "Ekonomi", "Economics" } }, { icon = "🎓", name = { "Pendidikan", "Education" } }, { icon = "🎭", name = { "Budaya", "Culture" } },
} :: { any }
A.HotMult = 1.5
-- jab = indeks jabatan minimal; cost = menit pemasukan
A.Journals = {
	{ id = "s4", icon = "📄", jab = 1, seconds = 600, kum = 8, cost = 1.5, floor = 150, name = { "Jurnal Sinta 4", "National Journal" } },
	{ id = "s2", icon = "📰", jab = 3, seconds = 3600, kum = 16, cost = 4, floor = 5e3, name = { "Jurnal Sinta 2", "Top National Journal" } },
	{ id = "q3", icon = "🌏", jab = 4, seconds = 4 * 3600, kum = 28, cost = 10, floor = 5e4, intl = true, name = { "Scopus Q3", "Scopus Q3" } },
	{ id = "q1", icon = "🏆", jab = 6, seconds = 8 * 3600, kum = 40, cost = 20, floor = 5e5, intl = true, name = { "Scopus Q1", "Scopus Q1" } },
} :: { any }
A.FirstPaperSeconds = 90 -- riset pertama cepat supaya pemain paham alurnya
A.ClassBoost = 45 -- detik riset yang dipangkas tiap bintang kelas
A.RevisionShare = 0.2
function A.slots(jab: number): number
	return 1 + (if jab >= 3 then 1 else 0) + (if jab >= 5 then 1 else 0) + (if jab >= 7 then 1 else 0)
end
function A.kum(k: { [string]: number }): number
	local n = A.BaseKum
	for _, q in A.Kinds do
		n += k[q.id] or 0
	end
	return n
end
-- Layanan mahasiswa di loket
A.Orders = {
	krs = { icon = "📄", model = "i_krs", hold = 0.4, level = 0, pay = 1, name = { "Cetak KRS", "Print Form" } },
	modul = { icon = "📚", model = "i_modul", hold = 0.6, level = 3, pay = 1.2, name = { "Modul Kuliah", "Textbook" } },
	stempel = { icon = "✅", model = "i_stempel", hold = 0.9, level = 9, pay = 1.45, name = { "Legalisir Ijazah", "Certified Copy" } },
	kopi = { icon = "☕", model = "i_kopi", hold = 1.1, level = 16, pay = 1.7, name = { "Kopi Begadang", "Coffee" } },
} :: { [string]: any }
A.OrderList = { "krs", "modul", "stempel", "kopi" }
A.OrderEvery = 6
A.OrderPatience = 50
A.OrderSeconds = 7 -- nilai satu layanan dalam detik pemasukan
A.OrderFloor = 12
A.ServedKum = 0.2
-- Pengabdian di Desa Binaan
A.Village = {
	tasks = 8, seconds = 150, cooldown = 180, kum = 6, minutes = 3, floor = 200, xp = 60, goal = 40,
	kinds = {
		tanam = { icon = "🌱", model = "d_bibit", hold = 0.8, name = { "Tanam pohon", "Plant a tree" } },
		sampah = { icon = "🧹", model = "d_sampah", hold = 0.5, name = { "Bersihkan sampah", "Clean up" } },
		ajar = { icon = "📖", model = "d_belajar", hold = 1.2, name = { "Ajari anak desa", "Teach kids" } },
		sumur = { icon = "💧", model = "d_sumur", hold = 1.2, name = { "Perbaiki sumur", "Fix the well" } },
	},
	spots = {
		{ -20, -40, "tanam" }, { -5, -50, "tanam" }, { 10, -40, "tanam" }, { 24, -50, "tanam" }, { -26, 22, "sampah" }, { 0, 34, "sampah" },
		{ 22, 20, "sampah" }, { -10, 58, "sampah" }, { 30, -14, "ajar" }, { 16, 56, "ajar" }, { -17, -14, "sumur" }, { 34, 40, "sumur" },
	},
} :: any
A.Jobs = {
	{ id = "kurir", icon = "🛵", jab = 1, seconds = 90, cooldown = 75, pay = 14, floor = 25, name = { "Kurir Dokumen", "Document Courier" }, desc = { "Antar 5 paket ke kampus lain sebelum waktu habis", "Deliver 5 parcels to other campuses in time" } },
	{ id = "privat", icon = "✏️", jab = 1, seconds = 60, cooldown = 75, pay = 10, floor = 20, name = { "Les Privat", "Private Tutor" }, desc = { "Jawab 6 soal murid dengan cepat", "Answer 6 quick questions" } },
	{ id = "seminar", icon = "🎤", jab = 2, seconds = 45, cooldown = 75, pay = 14, floor = 40, name = { "Narasumber Seminar", "Seminar Speaker" }, desc = { "Tekan tepat saat penanda di tengah", "Tap when the marker hits the middle" } },
} :: { any }
A.JobKum = 2
A.JobXp = 40
A.Seminar = { taps = 6, period = 1.15, zone = 0.17 }
A.QuizSeconds = 9
A.SidangQuestions = 5
A.SidangPass = 4
A.SidangCooldown = 90
-- Beban Kerja Dosen: target harian dan mingguan
A.Bkd = {
	goals = { ajar = 2, riset = 1, abdi = 1, tunjang = 8 },
	text = { ajar = { "Mengajar 2 kelas", "Teach 2 classes" }, riset = { "Mulai atau terbitkan riset", "Start or publish research" }, abdi = { "1 program pengabdian", "1 community program" }, tunjang = { "8 layanan (kerja sampingan = 4)", "8 services (a side job = 4)" } },
	reward = { min = 25, cash = 1500, xp = 300 }, kum = 6,
	week = 5, weekReward = { min = 120, cash = 10000, xp = 1500 },
} :: any
-- {tanya ID, tanya EN, benar ID, benar EN, salah ID, salah EN}
A.Questions = {
	{ "Memakai karya orang tanpa sumber?", "Using work without a source?", "Plagiarisme", "Plagiarism", "Kolaborasi", "Teamwork" },
	{ "Ringkasan di awal artikel?", "Summary at the start of a paper?", "Abstrak", "Abstract", "Lampiran", "Appendix" },
	{ "Dugaan yang akan diuji?", "A guess to be tested?", "Hipotesis", "Hypothesis", "Kesimpulan", "Conclusion" },
	{ "Daftar sumber di akhir artikel?", "Source list at the end?", "Daftar pustaka", "References", "Kata pengantar", "Foreword" },
	{ "Sebagian dari populasi?", "A part of the population?", "Sampel", "Sample", "Variabel", "Variable" },
	{ "Alat mengumpulkan pendapat?", "Tool to collect opinions?", "Kuesioner", "Survey", "Termometer", "Thermometer" },
	{ "Ahli yang menilai artikel?", "Expert who judges a paper?", "Reviewer", "Reviewer", "Penerjemah", "Translator" },
	{ "Data berbentuk angka?", "Data made of numbers?", "Kuantitatif", "Quantitative", "Kualitatif", "Qualitative" },
	{ "Data dari wawancara mendalam?", "Data from deep interviews?", "Kualitatif", "Qualitative", "Kuantitatif", "Quantitative" },
	{ "Tugas dosen ada tiga, disebut?", "The three duties of a lecturer?", "Tridharma", "Tridharma", "Trisula", "Trident" },
	{ "Nilai tengah data terurut?", "Middle of sorted data?", "Median", "Median", "Modus", "Mode" },
	{ "Nilai yang paling sering muncul?", "The most frequent value?", "Modus", "Mode", "Median", "Median" },
	{ "Jurnal harus punya nomor?", "A journal has this number?", "ISSN", "ISSN", "NIK", "Passport" },
	{ "Artikel yang dikutip peneliti lain mendapat?", "A paper quoted by others gains?", "Sitasi", "Citations", "Denda", "Fines" },
	{ "Izin subjek sebelum penelitian?", "Permission from participants?", "Persetujuan etik", "Informed consent", "Surat cuti", "Leave letter" },
	{ "Bagian yang menjelaskan cara penelitian?", "Section on how it was done?", "Metode", "Methods", "Judul", "Title" },
	{ "Rata-rata dari 4, 6, 8?", "Average of 4, 6, 8?", "6", "6", "8", "8" },
	{ "Grafik terbaik untuk tren waktu?", "Best chart for a trend?", "Grafik garis", "Line chart", "Diagram lingkaran", "Pie chart" },
} :: { { string } }
return A
