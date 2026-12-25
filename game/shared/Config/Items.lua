--!strict
-- Katalog benda: 98 benda upgrade (urut level) + 40 dekorasi. Ukuran petak dihitung dari model Blender.
local Models = require(script.Parent.Parent.Models) :: { [string]: { { any } } }
export type Item = { id: string, name: { string }, zone: string, layer: string, w: number, d: number, kind: string, level: number?, minutes: number? }
local I = {}
I.ById = {} :: { [string]: Item }
I.Upgrades = {} :: { Item }
I.Decor = {} :: { Item }

local function footprint(id: string): (number, number)
	local x0: number, x1: number, z0: number, z1: number = math.huge, -math.huge, math.huge, -math.huge
	for _, p: any in Models[id] or {} do
		-- kotak pembatas setelah rotasi (cukup konservatif)
		local cf = CFrame.Angles(math.rad(p[11] or 0), math.rad(p[12] or 0), math.rad(p[13] or 0))
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local hx: number = (math.abs(r.X) * p[5] + math.abs(u.X) * p[6] + math.abs(l.X) * p[7]) / 2
		local hz: number = (math.abs(r.Z) * p[5] + math.abs(u.Z) * p[6] + math.abs(l.Z) * p[7]) / 2
		x0, x1 = math.min(x0, p[2] - hx), math.max(x1, p[2] + hx)
		z0, z1 = math.min(z0, p[4] - hz), math.max(z1, p[4] + hz)
	end
	local w = math.max(-x0, x1) * 2
	local d = math.max(-z0, z1) * 2
	return math.max(1, math.ceil((w - 0.7) / 2)), math.max(1, math.ceil((d - 0.7) / 2))
end
local LAYER = { room = "floor", yard = "floor", front = "floor", rug = "rug", wall = "wall", ceil = "ceil", fix = "fix" } :: { [string]: string }
local function add(list: { Item }, kind: string, row: { any })
	local id = row[1]
	local w, d = footprint(id)
	if row[2] == "wall" then
		d = 1
	end
	local item: Item = { id = id, name = { row[3], row[4] }, zone = row[2], layer = LAYER[row[2]], w = w, d = d, kind = kind }
	table.insert(list, item)
	I.ById[id] = item
	return item
end
-- zone: room (dalam), front (samping papan tulis), yard (halaman), wall, ceil, rug, fix (menyatu dengan bangunan)
for lv, row in {
	{ "papan_tulis", "fix", "Papan Tulis", "Chalkboard" }, { "spidol", "fix", "Spidol Warna", "Color Markers" }, { "kipas", "ceil", "Kipas Angin", "Ceiling Fan" }, { "lampu_neon", "ceil", "Lampu Neon", "Tube Light" }, { "jam", "wall", "Jam Dinding", "Wall Clock" }, { "poster", "wall", "Poster", "Poster" }, { "cat_dinding", "fix", "Cat Dinding", "Wall Paint" },
	{ "meja_dosen", "front", "Meja Dosen", "Lecturer Desk" }, { "proyektor", "fix", "Proyektor", "Projector" }, { "layar", "wall", "Layar", "Screen" }, { "dispenser", "room", "Dispenser", "Water Dispenser" }, { "rak_buku", "room", "Rak Buku", "Bookshelf" }, { "karpet", "rug", "Karpet", "Rug" }, { "tirai", "wall", "Tirai", "Curtains" },
	{ "ac", "wall", "AC", "Air Conditioner" }, { "papan_nama", "fix", "Papan Nama Menyala", "Glowing Sign" }, { "rak_sepatu", "yard", "Rak Sepatu", "Shoe Rack" }, { "sofa_tunggu", "yard", "Sofa Tunggu", "Waiting Sofa" }, { "tanaman", "room", "Tanaman", "Potted Plant" }, { "speaker", "front", "Speaker", "Speaker" }, { "komputer", "front", "Komputer", "Computer" },
	{ "lantai_keramik", "fix", "Lantai Keramik", "Tiled Floor" }, { "pintu_kaca", "fix", "Pintu Kaca", "Glass Door" }, { "neon_atap", "fix", "Neon Atap", "Roof Neon" }, { "patung_maskot", "yard", "Patung Maskot", "Mascot Statue" }, { "parkir_motor", "yard", "Parkir Motor", "Scooter Parking" }, { "balkon", "fix", "Balkon", "Balcony" }, { "papan_reklame", "yard", "Papan Reklame", "Billboard" },
	{ "meja_lab", "yard", "Meja Lab", "Lab Bench" }, { "mikroskop", "room", "Mikroskop", "Microscope" }, { "rak_tabung", "room", "Rak Tabung", "Test Tube Rack" }, { "lemari_asam", "room", "Lemari Asam", "Fume Hood" }, { "wastafel", "room", "Wastafel", "Sink" }, { "poster_unsur", "wall", "Poster Unsur", "Element Poster" }, { "kompor", "yard", "Kompor Kantin", "Canteen Stove" }, { "gerobak_siomay", "yard", "Gerobak Siomay", "Siomay Cart" }, { "meja_kantin", "yard", "Meja Kantin", "Canteen Table" }, { "kulkas", "room", "Kulkas Minuman", "Drinks Fridge" }, { "mesin_kopi", "room", "Mesin Kopi", "Coffee Machine" }, { "payung_kantin", "yard", "Payung Kantin", "Canteen Parasol" }, { "spanduk", "wall", "Spanduk Wisuda", "Graduation Banner" }, { "galon", "room", "Galon", "Water Gallons" },
	{ "ring_basket", "yard", "Ring Basket", "Basketball Hoop" }, { "gawang", "yard", "Gawang", "Goal" }, { "bangku_lapangan", "yard", "Bangku Lapangan", "Bleachers" }, { "lampu_sorot", "yard", "Lampu Sorot", "Floodlight" }, { "papan_skor", "yard", "Papan Skor", "Scoreboard" }, { "matras", "rug", "Matras", "Gym Mat" }, { "rak_bola", "yard", "Rak Bola", "Ball Rack" }, { "rak_perpus", "room", "Rak Perpustakaan", "Library Shelf" }, { "meja_baca", "yard", "Meja Baca", "Reading Table" }, { "lampu_baca", "room", "Lampu Baca", "Reading Lamp" }, { "globe", "room", "Globe", "Globe" }, { "komputer_katalog", "room", "Komputer Katalog", "Catalog Kiosk" }, { "sofa_baca", "yard", "Sofa Baca", "Reading Couch" }, { "jam_besar", "room", "Jam Besar", "Grandfather Clock" },
	{ "panggung", "yard", "Panggung Mini", "Mini Stage" }, { "mimbar", "front", "Mimbar", "Podium" }, { "drum", "yard", "Drum", "Drum Kit" }, { "piano", "front", "Piano", "Piano" }, { "gitar_stand", "front", "Gitar", "Guitar" }, { "mikrofon", "front", "Mikrofon", "Microphone" }, { "amplifier", "front", "Amplifier", "Amplifier" }, { "panel_akustik", "wall", "Panel Akustik", "Acoustic Panels" }, { "lampu_panggung", "ceil", "Lampu Panggung", "Stage Lights" }, { "kursi_auditorium", "yard", "Kursi Auditorium", "Auditorium Seats" }, { "tirai_merah", "wall", "Tirai Merah", "Red Curtain" }, { "piala", "room", "Piala", "Trophy" }, { "layar_raksasa", "wall", "Layar Raksasa", "Giant Screen" }, { "bendera", "yard", "Bendera", "Flagpole" },
	{ "lengan_robot", "yard", "Lengan Robot", "Robot Arm" }, { "printer_3d", "room", "Printer 3D", "3D Printer" }, { "robot_kecil", "room", "Robot Kecil", "Little Robot" }, { "server_rack", "room", "Server", "Server Rack" }, { "drone_pad", "yard", "Landasan Drone", "Drone Pad" }, { "meja_solder", "yard", "Meja Solder", "Solder Bench" }, { "kolam", "yard", "Danau Mini", "Mini Lake" }, { "jembatan", "yard", "Jembatan", "Bridge" }, { "bangku_taman", "yard", "Bangku Taman", "Park Bench" }, { "lampu_taman", "yard", "Lampu Taman", "Garden Lamp" }, { "air_mancur", "yard", "Air Mancur", "Fountain" }, { "pohon_sakura", "yard", "Pohon Sakura", "Cherry Tree" }, { "gazebo", "yard", "Gazebo", "Gazebo" }, { "perahu_bebek", "yard", "Perahu Bebek", "Swan Boat" },
	{ "gerbang_emas", "yard", "Gerbang Emas", "Golden Gate" }, { "kristal", "yard", "Kristal Melayang", "Floating Crystal" }, { "patung_toga", "yard", "Patung Toga", "Graduate Statue" }, { "hologram", "yard", "Hologram Bumi", "Earth Hologram" }, { "teleskop", "yard", "Teleskop", "Telescope" }, { "menara_jam", "yard", "Menara Jam", "Clock Tower" }, { "pilar_emas", "yard", "Pilar Emas", "Golden Pillar" }, { "taman_awan", "yard", "Taman Awan", "Cloud Garden" }, { "karpet_merah", "rug", "Karpet Merah", "Red Carpet" }, { "obor", "yard", "Obor Abadi", "Eternal Torch" }, { "papan_bintang", "wall", "Papan Bintang", "Star Board" }, { "balon_udara", "yard", "Balon Udara", "Hot Air Balloon" }, { "roket", "yard", "Roket Kampus", "Campus Rocket" }, { "mahkota", "fix", "Mahkota Menara", "Tower Crown" },
} :: { { any } } do
	add(I.Upgrades, "upgrade", row).level = lv
end
-- minutes = harga dalam menit pemasukan
for _, row in {
	{ "kaktus", "room", "Kaktus", "Cactus", 2 }, { "bonsai", "room", "Bonsai", "Bonsai", 3 }, { "bunga_matahari", "yard", "Bunga Matahari", "Sunflower", 2 }, { "papan_bunga", "yard", "Papan Bunga", "Flower Board", 4 }, { "boneka_beruang", "room", "Boneka Beruang", "Teddy Bear", 3 }, { "lampu_lava", "room", "Lampu Lava", "Lava Lamp", 3 }, { "akuarium", "room", "Akuarium", "Aquarium", 5 }, { "bola_disko", "ceil", "Bola Disko", "Disco Ball", 6 },
	{ "gitar_tua", "room", "Gitar Tua", "Old Guitar", 3 }, { "radio", "room", "Radio", "Radio", 3 }, { "tv_tabung", "room", "TV Tabung", "Tube TV", 4 }, { "kursi_malas", "yard", "Kursi Malas", "Lounge Chair", 3 }, { "bean_bag", "room", "Bean Bag", "Bean Bag", 3 }, { "hammock", "yard", "Hammock", "Hammock", 5 }, { "payung_pantai", "yard", "Payung Pantai", "Beach Umbrella", 3 }, { "gapura_bambu", "yard", "Gapura Bambu", "Bamboo Arch", 6 },
	{ "lampion", "ceil", "Lampion", "Lantern", 3 }, { "ondel", "yard", "Ondel-ondel", "Ondel-ondel", 8 }, { "becak", "yard", "Becak", "Pedicab", 8 }, { "onthel", "yard", "Sepeda Onthel", "Vintage Bike", 5 }, { "motor_bebek", "yard", "Motor Bebek", "Moped", 7 }, { "warung_kopi", "yard", "Warung Kopi", "Coffee Stall", 9 }, { "gerobak_bakso", "yard", "Gerobak Bakso", "Meatball Cart", 7 }, { "gerobak_es", "yard", "Gerobak Es", "Ice Cream Cart", 7 },
	{ "tempat_sampah", "yard", "Tempat Sampah", "Trash Bins", 2 }, { "hydrant", "yard", "Hydrant", "Hydrant", 2 }, { "pagar", "yard", "Pagar", "Fence", 2 }, { "semak", "yard", "Semak", "Bush", 2 }, { "pohon_mangga", "yard", "Pohon Mangga", "Mango Tree", 5 }, { "pohon_kelapa", "yard", "Pohon Kelapa", "Palm Tree", 5 }, { "batu", "yard", "Batu", "Rock", 2 }, { "kandang_kucing", "yard", "Rumah Kucing", "Cat House", 4 },
	{ "kucing", "yard", "Kucing Tidur", "Sleepy Cat", 6 }, { "papan_catur", "room", "Papan Catur", "Chess Table", 4 }, { "arcade", "room", "Mesin Arcade", "Arcade Cabinet", 10 }, { "vending", "room", "Vending Machine", "Vending Machine", 8 }, { "trampolin", "yard", "Trampolin", "Trampoline", 9 }, { "karpet_bundar", "rug", "Karpet Bundar", "Round Rug", 4 }, { "karpet_bintang", "rug", "Karpet Bintang", "Star Rug", 6 }, { "lukisan", "wall", "Lukisan", "Painting", 4 },
} :: { { any } } do
	add(I.Decor, "decor", row).minutes = row[5]
end
-- Dinding dalam & pintu: gratis, dihitung dalam batas 150 benda.
I.Walls = {} :: { Item }
add(I.Walls, "wall", { "dinding", "room", "Dinding Dalam", "Inner Wall" })
add(I.Walls, "wall", { "dinding_pintu", "room", "Pintu Dalam", "Inner Door" })
I.ById.seat = { id = "seat", name = { "Kursi", "Seat" }, zone = "room", layer = "floor", w = 2, d = 2, kind = "seat" }
I.Styles = {
	floor = { { "kayu", "Kayu", "Wood", "D6A062", "WoodPlanks", 0 }, { "krem", "Krem", "Cream", "F4E3C3", "SmoothPlastic", 2 }, { "mint", "Mint", "Mint", "A8E6C8", "SmoothPlastic", 3 }, { "biru", "Biru", "Blue", "8EC5F5", "Marble", 4 }, { "malam", "Malam", "Midnight", "3A3F5C", "Slate", 6 }, { "emas", "Emas", "Gold", "F2C14E", "Marble", 10 } },
	wall = { { "polos", "Polos", "Plain", "EDE6D8", "SmoothPlastic", 0 }, { "kuning", "Kuning", "Yellow", "FFD56B", "SmoothPlastic", 2 }, { "langit", "Langit", "Sky", "9ED8F7", "SmoothPlastic", 3 }, { "jambon", "Merah Jambu", "Pink", "FFB3CF", "SmoothPlastic", 4 }, { "bata", "Bata", "Brick", "C96F4A", "Brick", 6 }, { "ungu", "Ungu", "Purple", "B79CF2", "SmoothPlastic", 10 } },
	roof = { { "merah", "Genteng Merah", "Red Tile", "E2574C", "SmoothPlastic", 0 }, { "hijau", "Hijau", "Green", "3FA66B", "SmoothPlastic", 2 }, { "birutua", "Biru", "Blue", "2F62C9", "SmoothPlastic", 3 }, { "teh", "Toska", "Teal", "1FB5A6", "SmoothPlastic", 4 }, { "hitam", "Hitam", "Black", "33363F", "Slate", 6 }, { "emas", "Emas", "Gold", "F5B829", "Metal", 10 } },
} :: { [string]: { { any } } }
return I
