--!strict
local C = {}
C.Daily = {
	{ min = 10, cash = 500, icon = "💰" }, { min = 15, cash = 1000, icon = "💰" }, { xp = 300, icon = "⭐" }, { min = 25, cash = 2500, icon = "💰" }, { xp = 800, icon = "⭐" }, { min = 45, cash = 6000, icon = "💰" }, { pick = true, icon = "🎓" },
} :: { any }
C.Missions = {
	{ id = "bintang3", goal = 3, icon = "⭐", name = { "3 kelas bintang 3", "Teach 3 three-star classes" } },
	{ id = "wisuda", goal = 5, icon = "🎓", name = { "Wisuda 5 mahasiswa", "Graduate 5 students" } },
	{ id = "tamu", goal = 1, icon = "🤝", name = { "Jadi dosen tamu sekali", "Guest-teach once" } },
	{ id = "rekrut", goal = 8, icon = "📣", name = { "Rekrut 8 mahasiswa", "Recruit 8 students" } },
	{ id = "upgrade", goal = 6, icon = "🔨", name = { "Bangun 6 bagian kampus", "Build 6 campus parts" } },
	{ id = "kombo", goal = 2, icon = "🔥", name = { "Raih kombo 10 dua kali", "Reach a 10 combo twice" } },
	{ id = "ide", goal = 2, icon = "💡", name = { "Tangkap 2 Ide Cemerlang", "Catch 2 Bright Ideas" } },
	{ id = "tidur", goal = 10, icon = "💤", name = { "Bangunkan 10 yang tidur", "Wake 10 sleepers" } },
	{ id = "layani", goal = 20, icon = "🙋", name = { "Layani 20 mahasiswa", "Serve 20 students" } },
	{ id = "terbit", goal = 1, icon = "📄", name = { "Terbitkan 1 artikel", "Publish 1 paper" } },
	{ id = "abdi", goal = 2, icon = "🤲", name = { "2 program pengabdian", "2 community programs" } },
	{ id = "kerja", goal = 3, icon = "🛵", name = { "3 kerja sampingan", "Finish 3 side jobs" } },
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
