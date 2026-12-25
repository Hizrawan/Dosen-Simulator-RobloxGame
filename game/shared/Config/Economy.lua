--!strict
-- Semua angka ekonomi dari GDD. Setel di sini tanpa mengubah kode.
local E = {
	DataStore = "DosenSimulator_v2",
	DataVersion = 4,
	StartCash = 100,
	StarterStudents = 2,
	SeatStart = 4,
	SeatBase = 60,
	SeatGrowth = 1.7,
	-- harga bagian kampus per akreditasi: {harga pertama, kelipatan tiap bagian}
	StageCost = { { 40, 1.3 }, { 4.5e5, 1.215 }, { 2.2e7, 1.225 }, { 2.2e9, 1.23 }, { 1.6e11, 1.22 }, { 1.4e13, 1.2 } },
	BranchBonus = 0.5,
	BranchNeed = 115,
	LevelIncome = 1.09,
	GraduateSeconds = 90,
	BailoutCash = 25,
	BuffSeconds = 75,
	OfflineRate = 0.25,
	OfflineMaxSeconds = 4 * 3600,
	FriendBonus = 0.1,
	FriendMax = 0.3,
	YearbookBonus = 0.05,
	XpBase = 100,
	XpPower = 1.6,
	MaxPlacedItems = 150,
	BuildModeLevel = 5,
	UndoSteps = 10,
	FestivalEvery = 15 * 60,
	FestivalFirst = 8 * 60,
	FestivalSeconds = 90,
	FestivalSpawnMult = 5,
	FestivalRareMult = 2.5,
	SpawnEvery = 5,
	WalkSeconds = 24,
	GuaranteedGeniusAt = 5 * 60,
	GuaranteedGeniusHold = 5 * 60,
	HoldSeconds = 1.5,
	RecruitDistance = 26,
	PityRecruitGrace = 0.05,
}
-- Wujud kampus. Indeks = akreditasi + 1. "need" = syarat menuju wujud berikutnya.
E.Stages = {
	{ id = "ruko", name = { "Ruko Kursus", "Shophouse Course" }, seats = 12, maxLevel = 31, mult = 1, zones = { "Kelas & meja pendaftaran", "Classroom & front desk" }, need = { grade = "C", cost = 1e6, grads = 5, level = 24, pub = 1, abdi = 1, jab = 1 } },
	{ id = "sekolah", name = { "Sekolah Tinggi", "College" }, seats = 16, maxLevel = 49, mult = 1.5, zones = { "Lab & kantin", "Lab & canteen" }, need = { grade = "B", cost = 60e6, grads = 15, level = 41, pub = 3, abdi = 3, jab = 2 } },
	{ id = "institut", name = { "Institut", "Institute" }, seats = 20, maxLevel = 67, mult = 2.25, zones = { "Lapangan & perpustakaan", "Field & library" }, need = { grade = "A", cost = 5e9, grads = 30, level = 59, pub = 7, abdi = 7, jab = 4 } },
	{ id = "universitas", name = { "Universitas", "University" }, seats = 24, maxLevel = 85, mult = 3.5, zones = { "Auditorium megah", "Grand auditorium" }, need = { grade = "Unggul", cost = 4.5e11, grads = 50, level = 77, pub = 13, abdi = 13, jab = 6 } },
	{ id = "unggulan", name = { "Universitas Unggulan", "Elite University" }, seats = 28, maxLevel = 103, mult = 5, zones = { "Lab robot & taman danau", "Robot lab & lake garden" }, need = { grade = "Internasional", cost = 3e13, grads = 80, level = 95, pub = 22, abdi = 22, jab = 8 } },
	{ id = "legenda", name = { "Kampus Internasional", "International Campus" }, seats = 32, maxLevel = 121, mult = 8, zones = { "Asrama, istana & gerbang emas", "Dorm, palace & golden gate" } },
} :: { any }
E.Stars = {
	{ min = 0, income = 1.5, gpa = 1.25 },
	{ min = 0.6, income = 2, gpa = 1.5 },
	{ min = 0.9, income = 2.5, gpa = 2 },
}
E.Staff = {
	{ id = "layanan", level = 8, cost = 400, icon = "🙋", name = { "Staf Layanan", "Service Clerk" }, desc = { "Melayani antrean loket otomatis, setengah upah", "Serves the queue automatically for half pay" } },
	{ id = "asisten", level = 13, cost = 1500, icon = "🧑‍🏫", name = { "Asisten Dosen", "Teaching Assistant" }, desc = { "Mengajar otomatis, hasil 1 bintang", "Teaches automatically for 1 star" } },
	{ id = "admin", level = 20, cost = 12000, icon = "📋", name = { "Admin Pendaftaran", "Enrollment Admin" }, desc = { "Merekrut otomatis kelangkaan pilihanmu", "Auto-recruits the rarities you pick" } },
	{ id = "satpam", level = 28, cost = 60000, icon = "💂", name = { "Satpam", "Security Guard" }, desc = { "Titip absen ketahuan 1 detik lebih awal", "Spots fake attendance 1 second sooner" } },
	{ id = "panitia", level = 34, cost = 400000, icon = "🎓", name = { "Panitia Wisuda", "Graduation Crew" }, desc = { "Mewisuda otomatis Reguler dan Rajin", "Auto-graduates Regular and Diligent" } },
} :: { any }
return E
