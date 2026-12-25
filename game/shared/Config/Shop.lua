--!strict
-- Isi "id" setelah membuat gamepass/produk di Creator Dashboard. id = 0 tampil sebagai "Segera hadir".
local S = {}
S.Passes = {
	starter = { id = 0, price = 49, icon = "🎁", name = { "Paket Dosen Baru", "New Lecturer Pack" }, desc = { "Rp5.000, kostum, dan 1 Berprestasi: Juara Debat", "Rp5,000, a costume, and 1 Achiever: Debate Champion" }, order = 1 },
	uang2 = { id = 0, price = 249, icon = "💸", name = { "Uang ×2", "2× Cash" }, desc = { "Pemasukan dua kali lipat, permanen", "Doubles your income forever" }, order = 2 },
	vip = { id = 0, price = 149, icon = "👑", name = { "Dosen VIP", "VIP Lecturer" }, desc = { "Tag nama, parkir khusus, misi harian keempat", "Name tag, reserved parking, fourth daily mission" }, order = 3 },
	asisten = { id = 0, price = 199, icon = "🧑‍🏫", name = { "Asisten Pro", "Pro Assistant" }, desc = { "Asisten Dosen mengajar dengan hasil 2 bintang", "Your assistant teaches for 2 stars" }, order = 4 },
	kursi = { id = 0, price = 129, icon = "🪑", name = { "Kursi Tambahan", "Extra Seats" }, desc = { "+4 kursi di setiap wujud kampus", "+4 seats at every campus stage" }, order = 5 },
	golf = { id = 0, price = 99, icon = "🛺", name = { "Mobil Golf Neon", "Neon Golf Cart" }, desc = { "Kendaraan bersinar (kosmetik)", "A glowing ride (cosmetic)" }, order = 6 },
	kostum = { id = 0, price = 75, icon = "🦸", name = { "Kostum Dosen Neon", "Neon Lecturer Outfit" }, desc = { "Hanya tampilan", "Cosmetic only" }, order = 7 },
	tema = { id = 0, price = 99, icon = "🎨", name = { "Semua Gaya Ruangan", "All Room Styles" }, desc = { "Membuka semua lantai, cat, dan atap", "Unlocks every floor, paint, and roof" }, order = 8 },
} :: { [string]: any }
S.Products = {
	uang15 = { id = 0, price = 25, icon = "💴", name = { "Amplop Honor", "Honorarium" }, desc = { "15 menit pemasukan", "15 minutes of income" }, minutes = 15, order = 1 },
	uang60 = { id = 0, price = 79, icon = "💵", name = { "Dana Hibah", "Research Grant" }, desc = { "1 jam pemasukan", "1 hour of income" }, minutes = 60, order = 2 },
	uang180 = { id = 0, price = 189, icon = "💰", name = { "Dana Abadi", "Endowment" }, desc = { "3 jam pemasukan", "3 hours of income" }, minutes = 180, order = 3 },
	uang480 = { id = 0, price = 399, icon = "🏦", name = { "Donatur Besar", "Major Donor" }, desc = { "8 jam pemasukan", "8 hours of income" }, minutes = 480, order = 4 },
	festival = { id = 0, price = 59, icon = "🎉", name = { "Festival Sekarang", "Festival Now" }, desc = { "Calon mahasiswa 5× lebih banyak untuk seluruh server selama 90 detik. Peluang kelangkaan TETAP normal.", "5× more applicants for the whole server for 90 seconds. Rarity chances stay NORMAL." }, festival = true, order = 5 },
} :: { [string]: any }
return S
