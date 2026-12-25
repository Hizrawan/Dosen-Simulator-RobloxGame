--!strict
local S = {}
S.Order = { "reguler", "rajin", "prestasi", "jenius", "legenda", "mitos" }
-- shape: ikon pembeda untuk pemain buta warna
S.Rarity = {
	reguler = { i = 1, name = { "Reguler", "Regular" }, color = "9AA5B8", shape = "●", chance = 60, cost = 25, income = 1, minutes = 4 },
	rajin = { i = 2, name = { "Rajin", "Diligent" }, color = "3FBF5F", shape = "▲", chance = 25, cost = 150, income = 4, minutes = 6 },
	prestasi = { i = 3, name = { "Berprestasi", "Achiever" }, color = "2F7DEB", shape = "■", chance = 11, cost = 1200, income = 18, minutes = 8 },
	jenius = { i = 4, name = { "Jenius", "Genius" }, color = "9A4DFF", shape = "◆", chance = 3.3, cost = 12000, income = 90, minutes = 10 },
	legenda = { i = 5, name = { "Legenda", "Legend" }, color = "FF9F1C", shape = "★", chance = 0.6, cost = 150000, income = 500, minutes = 12 },
	mitos = { i = 6, name = { "Mitos", "Mythic" }, color = "FF3D71", shape = "❖", chance = 0.1, cost = 2500000, income = 3500, minutes = 14 },
} :: { [string]: any }
S.Mutations = {
	hujan = { name = { "Kehujanan", "Rained On" }, mult = 1.5, color = "53B7F0", icon = "🌧️", model = "m_payung", hint = { "Muncul saat hujan", "Appears in the rain" } },
	begadang = { name = { "Begadang", "All-Nighter" }, mult = 2, color = "6C5CE7", icon = "☕", model = "m_kopi", hint = { "Muncul saat malam", "Appears at night" } },
	emas = { name = { "Emas", "Golden" }, mult = 3, color = "FFC53D", icon = "✨", hint = { "2% dari Ide Cemerlang", "2% from a Bright Idea" } },
	viral = { name = { "Viral", "Viral" }, mult = 5, color = "FF4FA3", icon = "📸", model = "m_kamera", hint = { "Event Sabtu–Minggu", "Weekend event" } },
} :: { [string]: any }
S.MutationOrder = { "hujan", "begadang", "emas", "viral" }
S.MutationChance = { hujan = 0.0012, begadang = 0.0006, viral = 0.0015, emas = 0.02 }

local L, M, D = "F2C9A0", "D9A06B", "9C6640"
local function c(id: string, rarity: string, idn: string, en: string, skin: string, shirt: string, pants: string, hair: string, hairColor: string, acc: { string }, qi: string, qe: string)
	return { id = id, rarity = rarity, name = { idn, en }, skin = skin, shirt = shirt, pants = pants, hair = hair, hairColor = hairColor, acc = acc, quote = { qi, qe } }
end
local BK, BR, GY = "2A2430", "5B3A22", "B9BEC8"
S.List = {
	c("budi", "reguler", "Budi Titip Absen", "Budi Sign-Me-In", M, "F0483E", "27356B", "h_pendek", BK, {}, "Titip absen ya, bro!", "Sign me in, bro!"),
	c("siti", "reguler", "Siti Catat Semua", "Siti Writes-It-All", L, "FF7EB6", "565C6B", "h_hijab", "FF7EB6", { "a_kacamata" }, "Tadi titik apa koma, Pak?", "Was that a dot or a comma?"),
	c("joko", "reguler", "Joko Duduk Belakang", "Joko Back-Row", D, "565C6B", "23252E", "h_jabrik", BK, { "a_topi" }, "Belakang itu strategi.", "The back row is strategy."),
	c("rina", "reguler", "Rina Kipas Angin", "Rina Handy-Fan", L, "7FD8FF", "2F7DEB", "h_panjang", BR, { "a_kipas" }, "Gerah banget, sumpah.", "It is SO hot in here."),
	c("dodi", "reguler", "Dodi Sandal Jepit", "Dodi Flip-Flop", M, "4CC45E", "D6A062", "h_belah", BK, { "a_sandal" }, "Sepatunya lagi dicuci.", "My shoes are in the wash."),
	c("wati", "reguler", "Wati Bekal Nasi", "Wati Lunchbox", M, "FFD23F", "80502F", "h_kuncir", BK, { "a_bekal" }, "Mau nasi? Ada sambalnya.", "Want rice? I have sambal."),
	c("agus", "reguler", "Agus Telat Lima Menit", "Agus Five-Late", D, "FF8A2B", "27356B", "h_pendek", BK, { "a_jam" }, "Macet, Pak. Serius.", "Traffic. I swear."),
	c("maya", "reguler", "Maya Pulpen Hilang", "Maya Lost-Pen", L, "8E5BEF", "23252E", "h_kuncir2", BR, { "a_pulpen" }, "Ada yang lihat pulpenku?", "Has anyone seen my pen?"),
	c("depan", "rajin", "Anak Baris Depan", "Front-Row Kid", L, "F7F7F2", "27356B", "h_belah", BK, { "a_kacamata", "a_ransel" }, "Pak, PR-nya belum ditagih.", "You forgot our homework, sir."),
	c("ketua", "rajin", "Ketua Kelas", "Class President", M, "2F7DEB", "23252E", "h_pendek", BK, { "a_toa" }, "Semua tenang, ya!", "Settle down, everyone!"),
	c("rangkuman", "rajin", "Si Rangkuman Warna-warni", "Rainbow Notes", L, "9BE8B8", "8E5BEF", "h_kuncir2", "B5507A", { "a_pita", "a_buku" }, "Kuning penting, merah wajib.", "Yellow is key, red is a must."),
	c("perpus", "rajin", "Penunggu Perpus", "Library Regular", M, "80502F", "565C6B", "h_keriting", BK, { "a_kacamata", "a_buku" }, "Ssst...", "Shhh..."),
	c("beasiswa", "rajin", "Pejuang Beasiswa", "Scholarship Fighter", D, "24784A", "D6A062", "h_hijab", "24784A", { "a_ransel" }, "IPK aman, dompet aman.", "Good GPA, happy wallet."),
	c("himpunan", "rajin", "Anak Himpunan", "Club Member", M, "F0483E", "23252E", "h_jabrik", BK, { "a_selempang" }, "Rapat lagi habis ini.", "Another meeting after this."),
	c("bendahara", "rajin", "Bendahara Kas", "Class Treasurer", L, "1FB5A6", "27356B", "h_panjang", BK, { "a_uang" }, "Kas minggu ini belum, ya?", "You still owe the class fund."),
	c("debat", "prestasi", "Juara Debat", "Debate Champion", M, "27356B", "23252E", "h_belah", BK, { "a_medali", "a_toa" }, "Izin menyanggah, Pak.", "I respectfully disagree."),
	c("atlet", "prestasi", "Atlet Kampus", "Campus Athlete", D, "FF8A2B", "F7F7F2", "h_pendek", BK, { "a_ikat", "a_medali" }, "Lari dulu, baru kuis.", "Run first, quiz later."),
	c("robotik", "prestasi", "Anak Robotik", "Robotics Kid", L, "A9B0BC", "27356B", "h_jabrik", BR, { "a_robot", "a_kacamata" }, "Robotku yang mengerjakan.", "My robot did it."),
	c("penyiar", "prestasi", "Penyiar Radio Kampus", "Campus Radio Host", M, "8E5BEF", "23252E", "h_keriting", "7A3E1D", { "a_headphone" }, "Selamat pagi, pendengar!", "Good morning, listeners!"),
	c("duta", "prestasi", "Duta Kampus", "Campus Ambassador", L, "F7F7F2", "80502F", "h_panjang", BK, { "a_selempang", "a_pita" }, "Senyum dulu, kakak!", "Smile, everyone!"),
	c("posterjuara", "prestasi", "Juara Lomba Poster", "Poster Champion", M, "FF7EB6", "2F7DEB", "h_hijab", "2F7DEB", { "a_poster", "a_medali" }, "Kerning-nya kurang, Pak.", "Your kerning is off, sir."),
	c("coder", "jenius", "Coder Tiga Monitor", "Triple-Monitor Coder", L, "23252E", "565C6B", "h_jabrik", BK, { "u_monitor", "a_headphone" }, "Di laptop saya jalan, kok.", "Works on my machine."),
	c("profcilik", "jenius", "Profesor Cilik", "Tiny Professor", L, "F7F7F2", "80502F", "h_botak", "F7F7F2", { "u_profesor", "a_kacamata" }, "Elementer, Bapak.", "Elementary, professor."),
	c("kamus", "jenius", "Hafal Kamus", "Walking Dictionary", M, "F0483E", "27356B", "h_belah", BK, { "u_kamus", "a_kacamata" }, "Itu halaman 847.", "That is on page 847."),
	c("rumus", "jenius", "Si Rumus Berjalan", "Living Formula", D, "7FD8FF", "27356B", "h_keriting", BK, { "u_rumus" }, "X-nya ketemu!", "Found X!"),
	c("semester14", "legenda", "Mahasiswa Semester 14", "14th-Semester Student", M, "80502F", "565C6B", "h_botak", GY, { "u_janggut", "a_ransel" }, "Dulu saya kakak kelas Bapak.", "I was your senior once."),
	c("kupu", "legenda", "Mahasiswa Kupu-Kupu", "Butterfly Student", L, "8E5BEF", "FF7EB6", "h_panjang", "5A2A7A", { "u_kupu", "a_pita" }, "Kuliah, pulang. Kuliah, pulang.", "Class, home. Class, home."),
	c("raja", "legenda", "Raja Organisasi", "King of Clubs", M, "F0483E", "27356B", "h_pendek", BK, { "u_raja", "a_selempang" }, "Saya ketua di sebelas UKM.", "I chair eleven clubs."),
	c("ipk5", "mitos", "Mahasiswa IPK 5,0", "The 5.0 GPA", L, "FFEFD0", "F5B829", "h_belah", "F5B829", { "u_ipk5", "a_medali" }, "Empat itu batas kalian.", "Four is YOUR limit."),
	c("hantu", "mitos", "Hantu Perpustakaan Lantai 4", "4th-Floor Library Ghost", "DDEBFF", "DDEBFF", "DDEBFF", "h_panjang", "23252E", { "u_hantu" }, "Bukunya... belum... kembali...", "Your book... is... overdue..."),
} :: { any }
-- Edisi khusus mingguan: hanya muncul Sabtu–Minggu saat Festival, bergilir tiap minggu.
S.Weekly = {
	c("w_neon", "jenius", "Anak Konser", "Concert Kid", M, "FF4FA3", "23252E", "h_jabrik", "7FD8FF", { "u_neon", "a_headphone" }, "Encore! Encore!", "Encore! Encore!"),
	c("w_kurir", "jenius", "Kurir Skripsi", "Thesis Courier", D, "FF8A2B", "23252E", "h_pendek", BK, { "a_topi", "a_ransel", "a_poster" }, "Paket revisi, Pak!", "Revision delivery!"),
	c("w_kucing", "jenius", "Sahabat Kucing Kampus", "Campus Cat Friend", L, "FFD23F", "2F7DEB", "h_kuncir2", "FF8A2B", { "a_pita", "a_bekal", "u_rumus" }, "Kucingnya ikut absen.", "The cat signed in too."),
	c("w_mudik", "jenius", "Pejuang Mudik", "Homecoming Hero", M, "4CC45E", "80502F", "h_belah", BK, { "a_ransel", "a_bekal", "a_topi" }, "Tiketnya habis, Pak.", "Tickets are sold out, sir."),
} :: { any }
S.ById = {} :: { [string]: any }
S.ByRarity = {} :: { [string]: { any } }
for _, r in S.Order do
	S.ByRarity[r] = {}
end
for _, s in S.List do
	S.ById[s.id] = s
	table.insert(S.ByRarity[s.rarity], s)
end
for _, s in S.Weekly do
	s.weekly = true
	S.ById[s.id] = s
end
return S
