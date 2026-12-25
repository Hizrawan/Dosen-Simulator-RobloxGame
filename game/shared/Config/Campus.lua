--!strict
-- Peta kampus tycoon: zona tanah dan semua bagian yang bisa dibangun (satu bagian = satu tombol lantai).
local C = {}
export type Spot = { number } -- x, z, rot (0..3), y
export type Node = {
	id: string, model: string, zone: string, stage: number, name: { string }, req: string?, at: { Spot }, pad: Vector3, kind: string, idx: number,
	upper: boolean, ceil: boolean, scale: number, wall: boolean,
}
-- x,z = pusat zona di petak; hx,hz = setengah ukuran; stage = akreditasi minimal
C.Zones = {
	{ id = "utama", x = 0, z = -11, hx = 26, hz = 21, stage = 0, icon = "🏫", name = { "Gedung Utama", "Main Building" } },
	{ id = "lab", x = 45, z = -12, hx = 13, hz = 17, stage = 1, icon = "🧪", name = { "Lab Sains", "Science Lab" } },
	{ id = "kantin", x = -45, z = -12, hx = 13, hz = 17, stage = 1, icon = "🍜", name = { "Kantin", "Canteen" } },
	{ id = "perpus", x = -43, z = -62, hx = 16.5, hz = 18, stage = 2, icon = "📚", name = { "Perpustakaan", "Library" } },
	{ id = "lapangan", x = 43, z = -62, hx = 17, hz = 16, stage = 2, icon = "🏀", name = { "Lapangan", "Sports Court" } },
	{ id = "aula", x = 0, z = -62, hx = 17, hz = 18, stage = 3, icon = "🎭", name = { "Auditorium", "Auditorium" } },
	{ id = "robot", x = -43, z = -106, hx = 16.5, hz = 16, stage = 4, icon = "🤖", name = { "Lab Robot", "Robotics Lab" } },
	{ id = "taman", x = 43, z = -106, hx = 17, hz = 17, stage = 4, icon = "🌸", name = { "Taman Danau", "Lake Garden" } },
	{ id = "asrama", x = 0, z = -106, hx = 17, hz = 17, stage = 5, icon = "🛏️", name = { "Asrama Internasional", "International Dorm" } },
} :: { any }
C.Zone = {} :: { [string]: any }
for _, z in C.Zones do
	C.Zone[z.id] = z
end
C.Zone.halaman = { id = "halaman", x = 0, z = 0, hx = 62, hz = 34, stage = 0, icon = "🌳", name = { "Halaman", "Front Yard" } }
C.Nodes = {} :: { Node }
C.ById = {} :: { [string]: Node }
-- posisi memakai pusat zona, kecuali zona utama & halaman yang memakai koordinat petak
local ABS = { utama = true, halaman = true }
-- baris: {id, zona, nama ID, nama EN, syarat, posisi, {opsi}}
local function stage(n: number, rows: { { any } })
	for _, r in rows do
		local z = C.Zone[r[2]]
		local ox, oz = if ABS[r[2]] then 0 else z.x, if ABS[r[2]] then 0 else z.z
		local o: any = r[7] or {}
		local at: { Spot } = {}
		for _, s in r[6] do
			table.insert(at, { s[1] + ox, s[2] + oz, s[3] or 0, s[4] or 0 })
		end
		local a = at[1]
		local dir = ({ [0] = { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } } :: any)[a[3]]
		local off = if o.wall then 3.4 else 0
		local pad = if o.pad then Vector3.new(o.pad[1] + ox, 0, o.pad[2] + oz) else Vector3.new(a[1] + dir[1] * off, 0, a[2] + dir[2] * off)
		local node: Node = {
			id = r[1], model = o.model or r[1], zone = r[2], stage = n, name = { r[3], r[4] }, req = r[5], at = at, pad = pad, kind = if o.big then "gedung" elseif o.fx then "efek" else "isi",
			idx = #C.Nodes + 1, upper = o.upper == true, ceil = o.ceil == true, scale = o.scale or 1, wall = o.wall == true,
		}
		table.insert(C.Nodes, node)
		C.ById[node.id] = node
	end
end
local FRONT = { 9, 15 }
stage(0, {
	{ "papan_tulis", "utama", "Papan Tulis", "Chalkboard", nil, { { 0, -30 } }, { pad = { 0, -18 } } },
	{ "m_samping", "utama", "Dinding & Jendela", "Walls & Windows", "papan_tulis", { { 0, 0 } }, { big = true, pad = { 0, -9 } } },
	{ "meja_dosen", "utama", "Meja Dosen", "Lecturer Desk", "papan_tulis", { { -14, -26 } } },
	{ "m_depan", "utama", "Etalase Depan", "Shopfront", "m_samping", { { 0, 0 } }, { big = true, pad = { 0, 3 } } },
	{ "spidol", "utama", "Spidol Warna", "Color Markers", "meja_dosen", { { 8.6, -30 } }, { wall = true } },
	{ "m_atap", "utama", "Atap Ruko", "Shophouse Roof", "m_depan", { { 0, 0 } }, { big = true, upper = true, pad = FRONT } },
	{ "poster", "utama", "Poster", "Poster", "spidol", { { -10, -30 }, { 24, -22, 3 } }, { wall = true } },
	{ "lampu_neon", "utama", "Lampu Kelas", "Class Lights", "m_atap", { { -12, -17 }, { 12, -17 }, { -12, -3 }, { 12, -3 } }, { ceil = true, pad = { 9, 4 } } },
	{ "sofa_tunggu", "halaman", "Sofa Tunggu", "Waiting Sofa", "m_depan", { { 21, 13.5 } } },
	{ "rak_buku", "utama", "Rak Buku", "Bookshelves", "poster", { { 22.5, -16, 3 }, { 22.5, -11, 3 } } },
	{ "jam", "utama", "Jam Dinding", "Wall Clock", "lampu_neon", { { 10, -30 } }, { wall = true } },
	{ "cat_dinding", "utama", "Cat Dinding", "Wall Paint", "m_atap", { { 0, 0 } }, { fx = true, pad = FRONT } },
	{ "karpet", "utama", "Karpet", "Rug", "rak_buku", { { 0, -24 } } },
	{ "kipas", "utama", "Kipas Angin", "Ceiling Fans", "jam", { { -12, -10 }, { 12, -10 } }, { ceil = true, pad = { -9, 4 } } },
	{ "patung_maskot", "halaman", "Patung Maskot", "Mascot Statue", "sofa_tunggu", { { -28, 14 } } },
	{ "pintu_kaca", "utama", "Pintu Kaca", "Glass Door", "cat_dinding", { { 0, 9.4 } }, { pad = FRONT } },
	{ "dispenser", "utama", "Dispenser", "Water Dispenser", "kipas", { { -22.5, 5, 1 } } },
	{ "komputer", "utama", "Komputer", "Computer", "karpet", { { -21, -27 } } },
	{ "lantai_keramik", "utama", "Lantai Baru", "New Flooring", "pintu_kaca", { { 0, 0 } }, { fx = true, pad = FRONT } },
	{ "tirai", "utama", "Tirai", "Curtains", "dispenser", { { -24, -25, 1 }, { -24, -5, 1 }, { 24, -5, 3 }, { 24, 4, 3 } }, { wall = true, pad = { -19.5, -5 } } },
	{ "parkir_motor", "halaman", "Parkir Motor", "Scooter Parking", "patung_maskot", { { 25, 24 } } },
	{ "speaker", "utama", "Speaker", "Speakers", "komputer", { { -10, -28 }, { 12, -28 } } },
	{ "b_ruko", "utama", "Lantai 2 Ruko", "Second Floor", "lantai_keramik", { { 0, 0 } }, { big = true, upper = true, pad = FRONT } },
	{ "ac", "utama", "AC", "Air Conditioners", "tirai", { { -18, -30 }, { -14, -30 } }, { wall = true } },
	{ "layar", "utama", "Layar", "Screen", "speaker", { { 18, -30 } }, { wall = true } },
	{ "tanaman", "utama", "Tanaman", "Potted Plants", "layar", { { 22.5, 5 }, { -22.5, -20 }, { 22.5, -26 } } },
	{ "neon_atap", "utama", "Neon Atap", "Roof Neon", "b_ruko", { { 0, 11, 0, 12.9 } }, { upper = true, pad = FRONT } },
	{ "proyektor", "utama", "Proyektor", "Projector", "ac", { { 0, -14 } }, { ceil = true, pad = { 0, -9 } } },
	{ "papan_nama", "utama", "Papan Nama Menyala", "Glowing Sign", "neon_atap", { { 0, 10.4, 0, 0.6 } }, { pad = FRONT, upper = true } },
	{ "papan_reklame", "halaman", "Papan Reklame", "Billboard", "parkir_motor", { { -32, 30 } } },
	{ "balkon", "utama", "Balkon", "Balcony", "papan_nama", { { 0, 9.6, 0, 12.8 } }, { upper = true, pad = FRONT } },
})
stage(1, {
	{ "lab_dasar", "lab", "Bangun Lab Sains", "Build Science Lab", nil, { { 0, 0 } }, { big = true, pad = { 0, 22 } } },
	{ "kantin_dasar", "kantin", "Bangun Kantin", "Build Canteen", nil, { { 0, 0 } }, { big = true, pad = { 0, 22 } } },
	{ "meja_lab", "lab", "Meja Lab", "Lab Benches", "lab_dasar", { { -5.5, -4 }, { 5.5, -4 }, { -5.5, 4 }, { 5.5, 4 } } },
	{ "kompor", "kantin", "Dapur", "Kitchen Stoves", "kantin_dasar", { { -8, -14 }, { -3, -14 } } },
	{ "lab_atap", "lab", "Kubah Observatorium", "Observatory Roof", "lab_dasar", { { 0, 0 } }, { big = true, upper = true, pad = { 0, 22 } } },
	{ "kantin_atap", "kantin", "Atap Mangkuk Bakso", "Meatball Bowl Roof", "kantin_dasar", { { 0, 0 } }, { big = true, upper = true, pad = { 0, 22 } } },
	{ "meja_kantin", "kantin", "Meja Kantin", "Canteen Tables", "kompor", { { -6, -5 }, { 6, -5 }, { -6, 3 }, { 6, 3 } } },
	{ "mikroskop", "lab", "Mikroskop", "Microscopes", "meja_lab", { { -10.5, -13 }, { -7, -13 } } },
	{ "kulkas", "kantin", "Kulkas Minuman", "Drinks Fridges", "meja_kantin", { { 3, -14 }, { 6, -14 } } },
	{ "rak_tabung", "lab", "Rak Tabung", "Test Tube Rack", "mikroskop", { { -2, -14 } } },
	{ "b_sekolah", "utama", "Gedung Sekolah Tinggi", "College Building", "lab_dasar", { { 0, 0 } }, { big = true, upper = true, pad = FRONT } },
	{ "mesin_kopi", "kantin", "Mesin Kopi", "Coffee Machine", "kulkas", { { 9.6, -14 } } },
	{ "lemari_asam", "lab", "Lemari Asam", "Fume Hood", "rak_tabung", { { 4, -14 } } },
	{ "gerobak_siomay", "kantin", "Gerobak Siomay", "Siomay Cart", "mesin_kopi", { { -12, 36 } } },
	{ "wastafel", "lab", "Wastafel", "Sinks", "lemari_asam", { { 9, -14 } } },
	{ "payung_kantin", "kantin", "Teras Payung", "Parasol Terrace", "gerobak_siomay", { { 8, 32 }, { -1, 40 } } },
	{ "poster_unsur", "lab", "Poster Unsur", "Element Poster", "wastafel", { { 0, -15.6 } }, { wall = true } },
	{ "galon", "kantin", "Galon", "Water Gallons", "payung_kantin", { { 10.4, 8 }, { 10.4, 5 } } },
})
stage(2, {
	{ "perpus_dasar", "perpus", "Bangun Perpustakaan", "Build Library", nil, { { 0, 0 } }, { big = true, pad = { 0, 25 } } },
	{ "lapangan_dasar", "lapangan", "Bangun Lapangan", "Build Sports Court", nil, { { 0, 0 } }, { big = true, pad = { 0, 24 } } },
	{ "rak_perpus", "perpus", "Rak Perpustakaan", "Library Shelves", "perpus_dasar", { { -9, -13 }, { -2, -13 }, { 5, -13 }, { 12, -13 }, { -13.4, -6, 1 }, { -13.4, 2, 1 } } },
	{ "ring_basket", "lapangan", "Ring Basket", "Basketball Hoops", "lapangan_dasar", { { -14, 0, 1 }, { 14, 0, 3 } } },
	{ "perpus_atap", "perpus", "Atap Buku Raksasa", "Giant Book Roof", "perpus_dasar", { { 0, 0 } }, { big = true, upper = true, pad = { 0, 25 } } },
	{ "meja_baca", "perpus", "Meja Baca", "Reading Tables", "rak_perpus", { { -5, -4 }, { 5, -4 }, { -5, 4 }, { 5, 4 } } },
	{ "bangku_lapangan", "lapangan", "Tribun", "Bleachers", "ring_basket", { { -8, -13 }, { 8, -13 } } },
	{ "lampu_baca", "perpus", "Lampu Baca", "Reading Lamps", "meja_baca", { { -9, -4 }, { 9, -4 }, { -9, 4 }, { 9, 4 } } },
	{ "papan_skor", "lapangan", "Papan Skor", "Scoreboard", "bangku_lapangan", { { 0, -14.2 } } },
	{ "b_institut", "utama", "Gedung Institut", "Institute Building", "perpus_dasar", { { 0, 0 } }, { big = true, upper = true, pad = FRONT } },
	{ "globe", "perpus", "Globe", "Globe", "lampu_baca", { { 13, -7 } } },
	{ "gawang", "lapangan", "Gawang Futsal", "Futsal Goals", "papan_skor", { { -13, 9, 1 }, { 13, 9, 3 } } },
	{ "komputer_katalog", "perpus", "Komputer Katalog", "Catalog Kiosk", "globe", { { 13, 10 }, { 13, 7 } } },
	{ "rak_bola", "lapangan", "Rak Bola", "Ball Rack", "gawang", { { 0, 13.4 } } },
	{ "sofa_baca", "perpus", "Sofa Baca", "Reading Couches", "komputer_katalog", { { -12, 9, 1 }, { 13, 1, 3 } } },
	{ "lampu_sorot", "lapangan", "Lampu Sorot", "Floodlights", "rak_bola", { { -15, -14 }, { 15, -14 }, { -15, 14.6 }, { 15, 14.6 } } },
	{ "jam_besar", "perpus", "Jam Besar", "Grandfather Clock", "sofa_baca", { { -14, 13, 1 } } },
	{ "piala", "utama", "Piala", "Trophies", "b_institut", { { -22.5, 1, 1 }, { 22.5, 0, 3 } } },
})
stage(3, {
	{ "aula_dasar", "aula", "Bangun Auditorium", "Build Auditorium", nil, { { 0, 0 } }, { big = true, pad = { 0, 26 } } },
	{ "panggung", "aula", "Panggung", "Stage", "aula_dasar", { { -8, -12 }, { 0, -12 }, { 8, -12 } } },
	{ "aula_atap", "aula", "Atap & Pilar Megah", "Grand Roof & Columns", "aula_dasar", { { 0, 0 } }, { big = true, upper = true, pad = { 0, 26 } } },
	{ "kursi_auditorium", "aula", "Kursi Auditorium", "Auditorium Seats", "panggung", { { -11, -3 }, { -5.5, -3 }, { 5.5, -3 }, { 11, -3 }, { -11, 2 }, { -5.5, 2 }, { 5.5, 2 }, { 11, 2 }, { -11, 7 }, { -5.5, 7 }, { 5.5, 7 }, { 11, 7 } } },
	{ "tirai_merah", "aula", "Tirai Merah", "Red Curtains", "kursi_auditorium", { { -10, -16.4, 0, 1 }, { 10, -16.4, 0, 1 } }, { wall = true } },
	{ "b_universitas", "utama", "Gedung Universitas", "University Building", "aula_dasar", { { 0, 0 } }, { big = true, upper = true, pad = FRONT } },
	{ "layar_raksasa", "aula", "Layar Raksasa", "Giant Screen", "tirai_merah", { { 0, -16.2, 0, 1 } }, { wall = true } },
	{ "mimbar", "aula", "Mimbar", "Podium", "layar_raksasa", { { 0, -10.5, 0, 1.2 } } },
	{ "bendera", "halaman", "Tiang Bendera", "Flagpoles", "b_universitas", { { 40, 14 } } },
	{ "piano", "aula", "Piano", "Piano", "mimbar", { { -8, -12, 0, 1.2 } } },
	{ "drum", "aula", "Drum", "Drum Kit", "piano", { { 8, -13, 0, 1.2 } } },
	{ "lampu_panggung", "aula", "Lampu Panggung", "Stage Lights", "drum", { { -6, -8 }, { 6, -8 } }, { ceil = true, pad = { 0, 6 } } },
	{ "gitar_stand", "aula", "Gitar", "Guitar", "drum", { { 4, -10.5, 0, 1.2 } } },
	{ "mikrofon", "aula", "Mikrofon", "Microphones", "gitar_stand", { { -3, -9.8, 0, 1.2 }, { 11, -9.8, 0, 1.2 } } },
	{ "amplifier", "aula", "Amplifier", "Amplifiers", "mikrofon", { { -14, -9 }, { 14, -9 } } },
	{ "panel_akustik", "aula", "Panel Akustik", "Acoustic Panels", "amplifier", { { -15.6, -4, 1 }, { -15.6, 4, 1 }, { 15.6, -4, 3 }, { 15.6, 4, 3 } }, { wall = true } },
	{ "spanduk", "aula", "Spanduk Wisuda", "Graduation Banner", "panel_akustik", { { 0, 15.4, 2 } }, { wall = true } },
	{ "gazebo_belajar", "halaman", "Gazebo Belajar", "Study Gazebo", "bendera", { { 53, 26 } }, { model = "gazebo" } },
})
stage(4, {
	{ "robot_dasar", "robot", "Bangun Lab Robot", "Build Robotics Lab", nil, { { 0, 0 } }, { big = true, pad = { 0, 21.5 } } },
	{ "taman_dasar", "taman", "Bangun Taman", "Build Garden", nil, { { 0, 0 } }, { big = true, pad = { 0, 21.5 } } },
	{ "lengan_robot", "robot", "Lengan Robot", "Robot Arms", "robot_dasar", { { -6, -4 }, { 6, -4 } } },
	{ "kolam", "taman", "Danau Mini", "Mini Lake", "taman_dasar", { { 0, -3 } }, { scale = 1.9 } },
	{ "robot_atap", "robot", "Kepala Robot Raksasa", "Giant Robot Head", "robot_dasar", { { 0, 0 } }, { big = true, upper = true, pad = { 0, 21.5 } } },
	{ "pohon_sakura", "taman", "Pohon Sakura", "Cherry Trees", "kolam", { { -13, -13 }, { 13, -13 }, { -12.5, 9 } }, { scale = 1.4 } },
	{ "printer_3d", "robot", "Printer 3D", "3D Printers", "lengan_robot", { { -13, -8, 1 }, { -13, -4, 1 } } },
	{ "b_unggulan", "utama", "Menara Kaca Unggulan", "Elite Glass Towers", "robot_dasar", { { 0, 0 } }, { big = true, upper = true, pad = FRONT } },
	{ "jembatan", "taman", "Jembatan", "Bridge", "pohon_sakura", { { 0, -3, 1 } }, { scale = 2.3 } },
	{ "robot_kecil", "robot", "Robot Kecil", "Little Robots", "printer_3d", { { -3, 5 }, { 3, 7 }, { 0, 1 } } },
	{ "bangku_taman", "taman", "Bangku Taman", "Park Benches", "jembatan", { { -12.6, 0, 1 }, { 12.6, -4, 3 } } },
	{ "server_rack", "robot", "Server", "Server Racks", "robot_kecil", { { -8, -13.5 }, { -5, -13.5 }, { 5, -13.5 }, { 8, -13.5 } } },
	{ "lampu_taman", "taman", "Lampu Taman", "Garden Lamps", "bangku_taman", { { -15.5, 15.4 }, { 15, 15.4 }, { -15.8, -5 }, { 15.8, 1 } } },
	{ "meja_solder", "robot", "Meja Solder", "Solder Benches", "server_rack", { { 13, -6, 3 }, { 13, 0, 3 } } },
	{ "air_mancur", "taman", "Air Mancur", "Fountain", "lampu_taman", { { 8, 10.5 } } },
	{ "drone_pad", "robot", "Landasan Drone", "Drone Pads", "meja_solder", { { -10, 9 }, { 10, 9 } } },
	{ "perahu_bebek", "taman", "Perahu Bebek", "Swan Boat", "air_mancur", { { 4, -7, 0, 0.6 } } },
	{ "gazebo", "taman", "Gazebo Danau", "Lake Gazebo", "perahu_bebek", { { 0, 11 } } },
})
stage(5, {
	{ "asrama_dasar", "asrama", "Bangun Asrama", "Build Dormitory", nil, { { 0, 0 } }, { big = true, pad = { 0, 21.5 } } },
	{ "karpet_merah", "halaman", "Karpet Merah", "Red Carpet", nil, { { 0, 21 } } },
	{ "asrama_atap", "asrama", "Dua Lantai Kamar", "Two Dorm Floors", "asrama_dasar", { { 0, 0 } }, { big = true, upper = true, pad = { 0, 21.5 } } },
	{ "pilar_emas", "halaman", "Pilar Emas", "Golden Pillars", "karpet_merah", { { -6, 23 }, { 6, 23 }, { -6, 28 }, { 6, 28 } } },
	{ "asrama_tv", "asrama", "Ruang Santai", "Lounge TVs", "asrama_dasar", { { -8, -13 }, { 0, -13 }, { 8, -13 } }, { model = "tv_tabung" } },
	{ "gerbang_emas", "halaman", "Gerbang Emas", "Golden Gate", "pilar_emas", { { 0, 34 } }, { pad = { 0, 26 } } },
	{ "asrama_bean", "asrama", "Bean Bag", "Bean Bags", "asrama_tv", { { -8, -8 }, { -3, -7 }, { 3, -7 }, { 8, -8 } }, { model = "bean_bag" } },
	{ "patung_toga", "halaman", "Patung Toga", "Graduate Statue", "gerbang_emas", { { -21, 29 } } },
	{ "asrama_arcade", "asrama", "Arcade", "Arcade", "asrama_bean", { { -13, 2, 1 }, { -13, 6, 1 }, { 13, 2, 3 }, { 13, 6, 3 } }, { model = "arcade" } },
	{ "menara_jam", "halaman", "Menara Jam", "Clock Tower", "patung_toga", { { 36, 28 } } },
	{ "hologram", "halaman", "Hologram Bumi", "Earth Hologram", "menara_jam", { { 33, 14 } } },
	{ "b_legenda", "utama", "Istana Internasional", "International Palace", "asrama_dasar", { { 0, 0 } }, { big = true, upper = true, pad = FRONT } },
	{ "obor", "halaman", "Obor Abadi", "Eternal Torches", "hologram", { { -9, 23 }, { 9, 23 } } },
	{ "asrama_vending", "asrama", "Vending Machine", "Vending Machines", "asrama_arcade", { { -6, 6 }, { 6, 6 } }, { model = "vending" } },
	{ "taman_awan", "halaman", "Taman Awan", "Cloud Garden", "obor", { { -37, 13 } } },
	{ "mahkota", "utama", "Mahkota Menara", "Tower Crown", "b_legenda", { { 0, -13, 0, 68 } }, { upper = true, pad = FRONT } },
	{ "balon_udara", "halaman", "Balon Udara", "Hot Air Balloon", "taman_awan", { { 58, 12 } } },
	{ "roket", "halaman", "Roket Kampus", "Campus Rocket", "balon_udara", { { 46, 29 } } },
})
-- jumlah bagian kumulatif tiap akreditasi
C.Cumulative = {} :: { number }
for s = 0, 5 do
	local n = 0
	for _, node in C.Nodes do
		n += if node.stage <= s then 1 else 0
	end
	C.Cumulative[s + 1] = n
end
local F = require(script.Parent.Parent.Formulas)
function C.cost(node: Node): number
	return F.nodeCost(node.stage, node.idx - 1 - (if node.stage > 0 then C.Cumulative[node.stage] else 0))
end
function C.open(node: Node, built: { [string]: boolean }, acc: number): boolean
	return not built[node.id] and node.stage <= acc and (node.req == nil or built[node.req :: string] == true)
end
function C.available(built: { [string]: boolean }, acc: number): { Node }
	local out = {}
	for _, n in C.Nodes do
		if C.open(n, built, acc) then
			table.insert(out, n)
		end
	end
	return out
end
function C.count(built: { [string]: boolean }): number
	local n = 0
	for _, node in C.Nodes do
		n += if built[node.id] then 1 else 0
	end
	return n
end
-- Titik dan sisi jalan setapak untuk mahasiswa yang berkeliling: {x, z, akreditasi minimal}
C.Walk = { { 0, 31, 0 }, { 0, 13, 0 }, { -29, 12, 0 }, { 29, 12, 0 }, { -45, 10, 1 }, { 45, 10, 1 }, { -29, -36, 2 }, { 29, -36, 2 }, { 0, -36, 2 }, { -43, -38, 2 }, { 43, -38, 2 }, { -22, -36, 4 }, { 22, -36, 4 }, { -22, -84, 4 }, { 22, -84, 4 }, { -43, -84, 4 }, { 43, -84, 4 }, { 0, -84, 5 } }
C.Paths = { { 1, 2 }, { 2, 3 }, { 2, 4 }, { 3, 5 }, { 4, 6 }, { 3, 7 }, { 4, 8 }, { 7, 12 }, { 12, 9 }, { 8, 13 }, { 13, 9 }, { 7, 10 }, { 8, 11 }, { 12, 14 }, { 13, 15 }, { 14, 16 }, { 15, 17 }, { 14, 18 }, { 15, 18 }, { 7, 9 }, { 8, 9 } }
return C
