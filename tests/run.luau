-- Uji logika murni di luar Roblox. Bagian: logika | aktif | santai | karier (tanpa argumen = semua)
-- Paralel: for p in logika aktif santai; do lune run tests/run.luau $p & done; wait
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local PART = require("@lune/process").args[1]
local ROOT = "game/shared/"
local cache = {}
local function node(path)
	return setmetatable({ __path = path }, { __index = function(_, k)
		if k == "Parent" then return node((string.match(path, "^(.*)/[^/]+$")) or "") end
		return node(if path == "" then k else path .. "/" .. k)
	end })
end
local function load(path)
	if cache[path] == nil then
		local fnn = luau.load(luau.compile(fs.readFile(ROOT .. path .. ".lua")), { debugName = path, environment = {
			script = node(path), require = function(n) return load(n.__path) end, CFrame = roblox.CFrame, Vector3 = roblox.Vector3 } })
		cache[path] = fnn()
	end
	return cache[path]
end
local E, S, I, Ev = load("Config/Economy"), load("Config/Students"), load("Config/Items"), load("Config/Events")
local F, R, Models, W = load("Formulas"), load("BuildRules"), load("Models"), load("Config/World")
local C, A = load("Config/Campus"), load("Config/Academic")
local pass, fail = 0, 0
local function ok(c, name)
	if c then pass += 1 else fail += 1; print("GAGAL  " .. name) end
end
if not PART or PART == "logika" then
-- Katalog
ok(#I.Upgrades == 98, "98 benda upgrade"); ok(#I.Decor == 40, "40 dekorasi, dapat " .. #I.Decor)
ok(#C.Nodes == 121, "121 bagian kampus, dapat " .. #C.Nodes)
ok(#S.List == 30, "30 karakter"); ok(#Ev.Subjects == 5, "5 mata kuliah"); ok(#Ev.Emotes == 12, "12 stiker"); ok(#E.Stages == 6, "6 wujud")
for id in I.ById do ok(Models[id] ~= nil, "model " .. id) end
for _, c in S.ById do
	ok(Models[c.hair] ~= nil, "rambut " .. c.hair)
	for _, a in c.acc do ok(Models[a] ~= nil, "aksesori " .. a) end
end
local n = { 8, 7, 6, 4, 3, 2 }; local ch = 0
for i, r in S.Order do ok(#S.ByRarity[r] == n[i], "jumlah " .. r); ch += S.Rarity[r].chance end
ok(math.abs(ch - 100) < 1e-6, "peluang 100%")
-- Rumus
ok(F.seatCost(4) == 60 and F.seatCost(5) == 102, "harga kursi"); ok(C.cost(C.Nodes[1]) == 40, "harga awal"); ok(R.check({}, "kaktus", 21, -5, 0), "dekorasi boleh di kelas")
ok(math.abs(F.studentIncome("budi", 4) / F.studentIncome("budi", 0) - 3) < 1e-9, "IPK 4 = 3x"); ok(F.xpNeeded(1) == 100, "xp")
ok(F.star(.59) == 1 and F.star(.6) == 2 and F.star(.9) == 3, "bintang")
local st = { { characterId = "budi", gpa = 0 } }
local num = 0; for i = 0, 3599 do num += F.studentIncome("budi", math.min(4, i * F.gpaPerSecond("budi"))) end
ok(math.abs(F.offline(st, 0, 0, 1, 3600) - num * .25) < 5, "integral offline")
ok(F.offline(st, 0, 0, 1, 1e6) == F.offline(st, 0, 0, 1, E.OfflineMaxSeconds), "batas offline 4 jam")
-- 36 kursi muat di antara isi kampus; tiap bagian punya model, syarat yang sah, dan tidak bertumpuk
local lay = {}
for _ = 1, 36 do local p = R.placeSeat(lay); ok(p ~= nil, "kursi"); if p then table.insert(lay, p) end end
for i, a in R.Blocks do for j = i + 1, #R.Blocks do local b = R.Blocks[j]
	if a.layer == b.layer and not (a.id == "kolam" or b.id == "kolam") then
		local x, y = a.rect, b.rect
		ok(not (x.x0 < y.x1 - .01 and y.x0 < x.x1 - .01 and x.z0 < y.z1 - .01 and y.z0 < x.z1 - .01), "bertumpuk: " .. a.id .. " x " .. b.id)
	end
end end
do
	local built, acc, n = {}, 0, 0
	for _, node in C.Nodes do
		ok(node.kind == "efek" or Models[node.model] ~= nil, "model bagian " .. node.id)
		ok(node.req == nil or (C.ById[node.req] and C.ById[node.req].idx < node.idx), "syarat " .. node.id)
	end
	while true do
		local av = C.available(built, acc)
		if #av == 0 then if acc == 5 then break end; ok(C.count(built) == C.Cumulative[acc + 1], "tahap tuntas " .. acc); acc += 1 else
			ok(#av <= 6, "daftar bangun tidak terlalu ramai: " .. #av)
			table.sort(av, function(a, b) return a.idx < b.idx end)
			built[av[1].id] = true; n += 1
		end
	end
	ok(n == 121, "semua bagian bisa dibangun"); ok(E.Stages[6].maxLevel == n and E.BranchNeed <= n, "jumlah tahap cocok")
end
for i, p in lay do ok(R.check(lay, p.itemId, p.x, p.z, p.rot, i), "valid ulang " .. p.itemId) end
ok(#lay <= 150, "di bawah batas 150: " .. #lay)
ok(not R.check({}, "kaktus", 1, -5, 0), "lorong dijaga"); ok(not R.check({}, "kaktus", 3, -27, 0), "area papan dijaga")
ok(not R.check({}, "seat", 28, 20, 0), "kursi harus di dalam"); ok(not R.check({}, "kaktus", 0 / 0, 0, 0), "NaN ditolak"); ok(not R.check({}, "kaktus", 25, -5, 0), "dinding luar dijaga"); ok(not R.check({}, "kaktus", 45, -5, 0), "gedung lain dijaga")
for _, c in W.Plots do ok(math.abs(math.abs(c.Position.Z) - 48) < 1e-6, "petak berjarak sama") end
ok(#W.Plots == 10, "10 kampus per server")
-- Karier: syarat naik terus, soal lengkap, model ada, meja layanan tidak menabrak isi halaman
for i = 2, #A.Ranks do local a, b = A.Ranks[i - 1], A.Ranks[i]; ok(b.kum > a.kum and b.pub >= (a.pub or 0) and b.abdi >= (a.abdi or 0), "jabatan " .. i) end
ok(#A.Questions >= A.SidangQuestions + 5, "soal cukup"); for _, q in A.Questions do ok(#q == 6, "soal lengkap") end
for k, o in A.Orders do ok(Models[o.model] ~= nil and Models["st_" .. k] ~= nil and W.Stations[k] ~= nil, "layanan " .. k) end
for _, k in A.Village.kinds do ok(Models[k.model] ~= nil, "model desa " .. k.model) end
for _, s in A.Village.spots do ok(A.Village.kinds[s[3]] ~= nil, "tugas desa") end; ok(#A.Village.spots >= A.Village.tasks, "tugas desa cukup")
for _, k in A.Kinds do ok(A.Bkd.goals[k.id] ~= nil and A.Bkd.text[k.id] ~= nil, "BKD " .. k.id) end
for _, st in E.Stages do if st.need then ok(st.need.jab <= #A.Ranks, "jabatan akreditasi") end end
do
	local spots = { { W.Research, 4.2, 2.6 }, { W.JobBoard, 2.7, 0.8 }, { W.Kasir, 3.9, 2.4 } }
	for _, p in W.Stations do table.insert(spots, { p, 2, 1.4 }) end
	for i, a in spots do
		for j = i + 1, #spots do local b = spots[j]; ok(math.abs(a[1].X - b[1].X) >= a[2] + b[2] or math.abs(a[1].Z - b[1].Z) >= a[3] + b[3], "meja berimpit " .. i .. "x" .. j) end
		for _, b in R.Blocks do if b.layer == "floor" then local r = b.rect
			ok(a[1].X - a[2] >= r.x1 - .01 or a[1].X + a[2] <= r.x0 + .01 or a[1].Z - a[3] >= r.z1 - .01 or a[1].Z + a[3] <= r.z0 + .01, "meja " .. i .. " menabrak " .. b.id) end end
	end
end
end
-- Simulasi pemain bot yang membeli rakus
local function sim(active, seed)
	math.randomseed(seed)
	local t, cash, seats, level, acc, grads = 0, 100, 4, 0, 0, 0
	local students = { { characterId = "budi", gpa = 0 }, { characterId = "siti", gpa = 0 } }
	local out, gap, last = {}, 0, 0
	while acc < 5 and t < 40 * 3600 do
		t += 1
		local k, g = 1, 1
		if active then k, g = 2.3, 1.8 elseif t % 250 < 75 then k, g = 2, 1.5 end
		cash += F.income(students, level, acc, k, 1)
		-- melayani mahasiswa di sela kelas (sekitar 5 layanan per menit)
		if active and t % 12 == 0 then cash += math.max(A.OrderFloor, F.income(students, level, acc, 1, 1) * A.OrderSeconds) * 1.5 end
		local stage = F.stage(acc)
		for i = #students, 1, -1 do
			local s = students[i]; s.gpa = math.min(4, s.gpa + F.gpaPerSecond(s.characterId) * g)
			if s.gpa >= 4 and S.Rarity[S.ById[s.characterId].rarity].i <= (if grads < stage.need.grads and #students >= seats then (if cash >= stage.need.cost then 6 else 4) else 2) then
				cash += F.graduateReward(s.characterId, level, acc); grads += 1; table.remove(students, i)
			end
		end
		if t % 5 == 0 then
			local r, x = "reguler", math.random() * 100
			for _, o in S.Order do x -= S.Rarity[o].chance; if x <= 0 then r = o break end end
			local info = S.Rarity[r]
			if cash >= info.cost then
				if #students >= seats then
					local w, wi = math.huge, 0
					for i, s in students do local b = F.base(s.characterId); if b < w then w, wi = b, i end end
					if w < info.income then table.remove(students, wi) end
				end
				if #students < seats then cash -= info.cost; table.insert(students, { characterId = S.ByRarity[r][1].id, gpa = 0 }) end
			end
		end
		if #students == 0 and cash < 25 then table.insert(students, { characterId = "budi", gpa = 0 }) end
		local need = stage.need
		if cash >= need.cost and grads >= need.grads and level >= need.level then
			acc += 1; table.insert(out, t / 60); cash -= need.cost; grads = 0; last = t
		else
			local a, b = F.seatCost(seats), (if level < 121 then C.cost(C.Nodes[level + 1]) else math.huge)
			if seats < stage.seats and a <= cash and a <= b * 4 then cash -= a; seats += 1; gap = math.max(gap, t - last); last = t
			elseif level < stage.maxLevel and b <= cash and (level < need.level or cash < need.cost) then cash -= b; level += 1; gap = math.max(gap, t - last); last = t end
		end
	end
	return out, gap
end
local G = { "C", "B", "A", "Unggul", "Internasional" }
for _, mode in { true, false } do
	if PART and PART ~= (if mode then "aktif" else "santai") then continue end
	local all = { {}, {}, {}, {}, {} }
	for s = 1, 9 do local o = sim(mode, s); for i, v in o do table.insert(all[i], v) end end
	local line = if mode then "aktif  " else "santai "
	for i, l in all do table.sort(l); line ..= string.format("%s=%.0fmnt  ", G[i], l[math.ceil(#l / 2)] or -1) end
	print(line); ok(#all[5] == 9, "bot selalu tamat (tidak terkunci)")
end
-- Karier: pemain harian 45 menit dan pemain rajin 2 jam. Riset panjang berjalan semalaman.
if not PART or PART == "karier" then
	local function career(classes, village, jobs, serves, short)
		local d = { jab = 1, pubs = 0, abdi = 0, intl = 0, kum = { ajar = 0, riset = 0, abdi = 0, tunjang = 0 } }
		local days, overnight, acc, accDays = {}, {}, 0, {}
		for day = 1, 120 do
			local today = {}
			local function credit(k, n)
				local cap; for _, q in A.Kinds do if q.id == k then cap = q.cap end end
				local full = math.clamp(cap - (today[k] or 0), 0, n); today[k] = (today[k] or 0) + n
				d.kum[k] += full + (n - full) * A.OverCap
			end
			local function publish(j) d.pubs += 1; if A.Journals[j].intl then d.intl += 1 end; credit("riset", A.Journals[j].kum) end
			for _, j in overnight do publish(j) end
			for _ = 1, short do publish(1) end
			for _ = 1, classes do credit("ajar", 2.4) end
			for _ = 1, village do credit("abdi", A.Village.kum); d.abdi += 1 end
			credit("tunjang", jobs * A.JobKum + serves * A.ServedKum + A.Bkd.kum)
			while true do
				local n = A.Ranks[d.jab + 1]
				if not n or A.kum(d.kum) < n.kum or d.pubs < n.pub or d.abdi < n.abdi or d.intl < n.intl then break end
				d.jab += 1; days[d.jab] = day
			end
			while acc < 5 do local n = E.Stages[acc + 1].need; if d.pubs >= n.pub and d.abdi >= n.abdi and d.jab >= n.jab then acc += 1; accDays[acc] = day else break end end
			overnight = {}
			for i = 1, A.slots(d.jab) do local best = 1; for k, j in A.Journals do if d.jab >= j.jab then best = k end end; overnight[i] = best end
		end
		return days, accDays
	end
	for name, a in { santai = { 5, 1, 1, 15, 1 }, rajin = { 14, 4, 5, 60, 6 } } do
		local d, acc = career(table.unpack(a))
		print(string.format("%s  Asisten Ahli=h%d Lektor=h%d Lektor Kepala=h%d Guru Besar=h%d Utama=h%d | syarat akreditasi C=h%d B=h%d A=h%d Unggul=h%d Intl=h%d", name, d[2], d[3], d[5], d[8], d[9], table.unpack(acc)))
		ok(d[2] <= 2, name .. ": Asisten Ahli cepat"); ok(d[8] >= (if name == "rajin" then 6 else 12), name .. ": Guru Besar tidak instan"); ok(d[8] <= 35, name .. ": Guru Besar bisa dicapai")
	end
end
print(string.format("%d lulus, %d gagal", pass, fail))
if fail > 0 then require("@lune/process").exit(1) end
