--!strict
-- Kelas: kejadian, mata kuliah, dan soal bergambar.
local E = {
	Duration = 45,
	Cooldown = 30,
	MiniDuration = 15,
	MinEvents = 8,
	MaxEvents = 16,
	CoopMult = 1.5,
	Grace = 0.25,
	PeekPeriod = 1.5, -- siklus menyontek; melirik pada paruh pertama
	IdeaChance = 0.05,
	RevealDelay = 1.6, -- petunjuk titip absen; Satpam mempercepat 1 detik
	Combo = { { 15, 3 }, { 10, 2 }, { 5, 1.5 } },
}
E.Types = {
	tidur = { points = 10, window = 5, taps = 1, icon = "💤", color = "7FB8FF", anim = "tidur", name = { "Tidur", "Asleep" }, hint = { "Lempar penghapus!", "Throw the eraser!" } },
	hp = { points = 10, window = 4.6, taps = 1, icon = "📱", color = "42C6FF", anim = "main_hp", name = { "Main HP", "On phone" }, hint = { "Sita HP-nya!", "Take the phone!" } },
	tanya = { points = 20, window = 6.5, taps = 1, icon = "✋", color = "FFD23F", anim = "bertanya", name = { "Bertanya", "Question" }, hint = { "Pilih jawabannya!", "Pick the answer!" } },
	ngobrol = { points = 20, window = 5.5, taps = 2, icon = "💬", color = "9BE8B8", anim = "ngobrol", name = { "Ngobrol", "Chatting" }, hint = { "Ketuk keduanya!", "Tap both!" } },
	nyontek = { points = 25, window = 6, taps = 1, icon = "👀", color = "FF7EB6", anim = "nyontek", name = { "Nyontek", "Cheating" }, hint = { "Ketuk saat melirik!", "Tap while peeking!" } },
	titip = { points = 30, window = 6.5, taps = 1, icon = "📦", color = "D6A062", anim = "duduk", name = { "Titip absen", "Fake attendance" }, hint = { "Cari yang palsu!", "Find the fake!" } },
	proyektor = { points = 20, window = 5.5, taps = 3, icon = "📽️", color = "2F7DEB", anim = "", name = { "Proyektor mati", "Projector down" }, hint = { "Ketuk 3 kali!", "Tap 3 times!" } },
	ide = { points = 50, window = 2, taps = 1, icon = "💡", color = "FFC53D", anim = "ide", name = { "Ide cemerlang", "Bright idea" }, hint = { "CEPAT!", "QUICK!" } },
	tabung = { points = 20, window = 3.6, taps = 1, icon = "🧪", color = "FF4FA3", anim = "kaget", name = { "Tabung meluap", "Beaker overflow" }, hint = { "Sebelum meletus!", "Before it pops!" } },
	robot = { points = 25, window = 5.5, taps = 2, icon = "🤖", color = "FF8A2B", anim = "kaget", name = { "Robot nakal", "Rogue robot" }, hint = { "Matikan robotnya!", "Shut it down!" } },
} :: { [string]: any }
-- accreditation = akreditasi minimal
E.Subjects = {
	{ id = "komputer", accreditation = 0, icon = "💻", color = "2F7DEB", name = { "Dasar Komputer", "Computer Basics" }, rule = { "Aturan standar", "Standard rules" }, weights = { tidur = 22, hp = 22, tanya = 18, ngobrol = 14, nyontek = 10, titip = 8, proyektor = 6 } },
	{ id = "kimia", accreditation = 1, icon = "🧪", color = "FF4FA3", name = { "Praktikum Kimia", "Chemistry Lab" }, rule = { "Amankan tabung sebelum meletus", "Catch beakers before they pop" }, weights = { tabung = 34, tidur = 12, hp = 12, tanya = 16, ngobrol = 12, nyontek = 8, titip = 6 } },
	{ id = "olahraga", accreditation = 2, icon = "🏃", color = "4CC45E", name = { "Olahraga", "Sports" }, rule = { "Mahasiswa berlari ke mana-mana", "Students run everywhere" }, moving = true, weights = { tidur = 24, hp = 24, tanya = 22, ngobrol = 18, nyontek = 12 } },
	{ id = "musik", accreditation = 3, icon = "🎵", color = "8E5BEF", name = { "Seni Musik", "Music" }, rule = { "Kejadian muncul mengikuti ketukan", "Trouble arrives on the beat" }, beat = 60 / 122 * 2, weights = { tidur = 24, hp = 20, tanya = 16, ngobrol = 18, nyontek = 14, proyektor = 8 } },
	{ id = "robotika", accreditation = 4, icon = "🤖", color = "FF8A2B", name = { "Robotika", "Robotics" }, rule = { "Robot ikut membuat masalah", "Robots join the chaos" }, weights = { robot = 34, tidur = 12, hp = 14, tanya = 14, nyontek = 10, titip = 8, proyektor = 8 } },
} :: { any }
-- {tanya ID, tanya EN, benar, salah}
E.Questions = {
	{ "Mana alat mengetik?", "Which one types?", "⌨️", "🐟" },
	{ "Mana yang menyimpan data?", "Which stores data?", "💾", "🍩" },
	{ "Mana planet kita?", "Which is our planet?", "🌍", "🧀" },
	{ "Mana hasil 2 + 3?", "What is 2 + 3?", "5️⃣", "8️⃣" },
	{ "Mana yang bisa terbang?", "Which one flies?", "🦅", "🐢" },
	{ "Mana alat ukur suhu?", "Which measures heat?", "🌡️", "🎺" },
	{ "Mana sumber cahaya?", "Which gives light?", "💡", "🧦" },
	{ "Mana hasil 3 × 3?", "What is 3 × 3?", "9️⃣", "6️⃣" },
	{ "Mana yang mamalia?", "Which is a mammal?", "🐳", "🦎" },
	{ "Mana alat musik?", "Which is an instrument?", "🎸", "🔨" },
	{ "Mana untuk melihat bintang?", "Which sees the stars?", "🔭", "🥄" },
	{ "Mana yang tumbuh dari tanah?", "Which grows from soil?", "🌱", "🧊" },
	{ "Mana yang paling besar?", "Which is the biggest?", "🐘", "🐜" },
	{ "Mana yang dipakai membaca?", "Which do you read?", "📖", "🛞" },
	{ "Mana simbol daur ulang?", "Which means recycle?", "♻️", "⛔" },
	{ "Mana hasil 10 − 3?", "What is 10 − 3?", "7️⃣", "4️⃣" },
	{ "Mana magnet?", "Which is a magnet?", "🧲", "🥨" },
	{ "Mana yang mengukur waktu?", "Which tells time?", "⏰", "🥁" },
	{ "Mana yang hidup di laut?", "Which lives in the sea?", "🐙", "🐫" },
	{ "Mana kendaraan listrik?", "Which runs on rails?", "🚆", "🛶" },
} :: { { string } }
E.Emotes = {
	{ "📢", "Nilai keluar!", "Grades are out!" }, { "📝", "Revisi lagi", "Revise again" }, { "👏", "Mantap!", "Great job!" }, { "😂", "Ngakak", "LOL" },
	{ "☕", "Butuh kopi", "Need coffee" }, { "🏃", "Telat!", "I'm late!" }, { "🙏", "Makasih ya", "Thank you" }, { "🔥", "Kelas Hidup!", "Class on fire!" },
	{ "😴", "Ngantuk...", "Sleepy..." }, { "🎓", "Ayo wisuda", "Graduation time" }, { "🤝", "Ajar bareng?", "Teach together?" }, { "😭", "Skripsi...", "My thesis..." },
} :: { { string } }
return E
