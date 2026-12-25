--!strict
local C = {}
C.Ranks = {
	{ 1, "Asisten Dosen", "Assistant", "Kemeja polos, tas selempang", "Plain shirt, sling bag", "9AA5B8" },
	{ 10, "Dosen Pemula", "Junior Lecturer", "Batik dan lanyard", "Batik and lanyard", "3FBF5F" },
	{ 20, "Dosen Tetap", "Lecturer", "Motor kampus", "Campus scooter", "1FB5A6" },
	{ 35, "Asisten Ahli", "Senior Lecturer", "Penghapus edisi khusus", "Special edition eraser", "2F7DEB" },
	{ 50, "Lektor", "Assistant Professor", "Jas dan ruang kerja", "Suit and private office", "5B5BEF" },
	{ 65, "Lektor Kepala", "Associate Professor", "Mobil golf", "Golf cart", "9A4DFF" },
	{ 80, "Guru Besar", "Professor", "Toga dan aura buku", "Gown and book aura", "FF9F1C" },
	{ 100, "Rektor Legenda", "Legendary Rector", "Patung diri di gerbang", "Your own statue", "FF3D71" },
} :: { { any } }
function C.rank(level: number): (any, number)
	local best, idx = C.Ranks[1], 1
	for i, r in C.Ranks do
		if level >= r[1] then
			best, idx = r, i
		end
	end
	return best, idx
end
C.Daily = {
	{ min = 10, cash = 500, icon = "💰" }, { min = 15, cash = 1000, icon = "💰" }, { xp = 300, icon = "⭐" }, { min = 25, cash = 2500, icon = "💰" }, { xp = 800, icon = "⭐" }, { min = 45, cash = 6000, icon = "💰" }, { pick = true, icon = "🎓" },
} :: { any }
C.Missions = {
	{ id = "bintang3", goal = 3, icon = "⭐", name = { "3 kelas bintang 3", "Teach 3 three-star classes" } },
	{ id = "wisuda", goal = 5, icon = "🎓", name = { "Wisuda 5 mahasiswa", "Graduate 5 students" } },
	{ id = "tamu", goal = 1, icon = "🤝", name = { "Jadi dosen tamu sekali", "Guest-teach once" } },
	{ id = "rekrut", goal = 8, icon = "📣", name = { "Rekrut 8 mahasiswa", "Recruit 8 students" } },
	{ id = "upgrade", goal = 6, icon = "🔨", name = { "Beli 6 upgrade", "Buy 6 upgrades" } },
	{ id = "kombo", goal = 2, icon = "🔥", name = { "Raih kombo 10 dua kali", "Reach a 10 combo twice" } },
	{ id = "ide", goal = 2, icon = "💡", name = { "Tangkap 2 Ide Cemerlang", "Catch 2 Bright Ideas" } },
	{ id = "tidur", goal = 10, icon = "💤", name = { "Bangunkan 10 yang tidur", "Wake 10 sleepers" } },
	{ id = "suka", goal = 2, icon = "❤️", name = { "Sukai 2 kampus lain", "Like 2 other campuses" } },
} :: { any }
C.MissionReward = { min = 12, cash = 800, xp = 200 }
C.Codes = {
	DOSENBARU = { cash = 1000, min = 5 },
	REVISILAGI = { xp = 250 },
	KELASHIDUP = { min = 15, cash = 2000 },
	WISUDA2026 = { xp = 400, cash = 1500, min = 5 },
} :: { [string]: any }
return C
