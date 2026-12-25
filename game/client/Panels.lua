--!strict
-- Panel Kampus, Buku Angkatan, Toko, Harian, Stiker, dan Setelan.
local MPS = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E = require(Shared.Config.Economy)
local S = require(Shared.Config.Students)
local Ev = require(Shared.Config.Events)
local Career = require(Shared.Config.Career)
local Map = require(Shared.Config.Campus)
local Shop = require(Shared.Config.Shop)
local F = require(Shared.Formulas)
local L = require(Shared.Lang)
local Net = require(Shared.Net)
local Props = require(Shared.Props)
local U = require(script.Parent.UI)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Fx = require(script.Parent.Fx)
local M = {}
local current: { name: string, refresh: () -> () }? = nil
local C = U.C
local function clear(f: Instance)
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end
local function row(parent: Instance, h: number, order: number, color: Color3?): Frame
	return U.frame({ Size = UDim2.new(1, -12, 0, h), BackgroundColor3 = color or C.white, LayoutOrder = order, Parent = parent }, { U.corner(14), U.stroke(2) })
end
local function err(why: any)
	Audio.play("salah")
	U.toast(({ uang = L.t("Uang belum cukup", "Not enough cash"), batas = L.t("Sudah maksimal di wujud ini", "Maxed at this stage"), level = L.t("Level kampus belum cukup", "Campus level too low"), penuh = L.t("Kursi penuh, kosongkan satu dulu", "Seats are full, free one first"), slot = L.t("Slot favorit penuh", "Favorite slots are full"), sudah = L.t("Sudah diambil", "Already claimed"), salah = L.t("Kode tidak dikenal", "Unknown code"), syarat = L.t("Syarat belum lengkap", "Requirements not met") } :: any)[why] or L.t("Belum bisa", "Not yet"), C.red)
end
-- Kerangka panel bertab
local function tabbed(name: string, title: string, color: Color3, w: number, h: number, tabs: { { any } }, start: string?)
	local holder, body = U.modal(title, color, w, h)
	local bar = U.scroll({ Size = UDim2.new(1, 0, 0, 48), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = body }, { U.list(8, true), U.pad(3) })
	bar.ScrollBarThickness = 0
	local list = U.scroll({ Size = UDim2.new(1, 0, 1, if #tabs > 1 then -54 else 0), Position = UDim2.fromOffset(0, if #tabs > 1 then 54 else 0), Parent = body }, { U.list(9), U.pad(4) })
	bar.Visible = #tabs > 1
	local cur = start or tabs[1][1]
	local btns = {}
	local function draw(keep: boolean?)
		local y = list.CanvasPosition
		clear(list)
		for _, t in tabs do
			btns[t[1]].BackgroundColor3 = if t[1] == cur then C.yellow else C.paper2
			if t[1] == cur then
				t[3](list)
			end
		end
		list.CanvasPosition = if keep then y else Vector2.zero
	end
	for i, t in tabs do
		btns[t[1]] = U.button(t[2], 16, C.paper2, { Size = UDim2.fromOffset(math.max(84, #t[2] * 9 + 20), 38), LayoutOrder = i, TextColor3 = C.ink, TextWrapped = false, Parent = bar }, function()
			cur = t[1]
			draw()
		end)
	end
	draw()
	current = { name = name, refresh = function()
		draw(true)
	end }
	holder.Destroying:Connect(function()
		if current and current.name == name then
			current = nil
		end
	end)
end
M.tabbed, M.row, M.err = tabbed, row, err
-- Baris syarat dengan batang kemajuan
function M.need(list: Instance, order: number, name: string, have: number, want: number, money: boolean)
	local r = row(list, 50, order)
	local done = have >= want
	U.text((if done then "✅ " else "") .. name, 16, { Size = UDim2.new(0.5, -12, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = r })
	local b, fill = U.bar({ Size = UDim2.new(0.46, 0, 0, 26), Position = UDim2.new(0.51, 0, 0, 12), Parent = r }, if done then C.green else C.orange)
	fill.Size = UDim2.fromScale(math.clamp(have / want, 0.02, 1), 1)
	U.text(if money then L.rp(have) .. " / " .. L.rp(want) else tostring(have) .. " / " .. want, 15, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = b })
end
-- KAMPUS ------------------------------------------------------------------------
local function tabUpgrade(list: Instance)
	local d = State.data
	local stage = F.stage(d.acc)
	local top = row(list, 62, 0, C.paper2)
	U.text("🏗️ " .. L.t("Kampus terbangun ", "Campus built ") .. d.campusLevel .. "/" .. stage.maxLevel, 19, { Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 5), Parent = top })
	local _, fill = U.bar({ Size = UDim2.new(1, -24, 0, 16), Position = UDim2.fromOffset(12, 36), Parent = top }, C.orange)
	fill.Size = UDim2.fromScale(d.campusLevel / stage.maxLevel, 1)
	local open = Map.available(d.built, d.acc)
	table.sort(open, function(a, b)
		return a.idx < b.idx
	end)
	local function line(order: number, title: string, sub: string, price: string, ok: boolean, color: Color3, fn: () -> ())
		local r = row(list, 74, order)
		U.text(title, 19, { Size = UDim2.new(1, -170, 0, 28), Position = UDim2.fromOffset(12, 8), Parent = r })
		U.text(sub, 15, { Size = UDim2.new(1, -170, 0, 28), Position = UDim2.fromOffset(12, 38), TextColor3 = C.mute, Parent = r })
		U.button(price, 19, if ok then color else C.gray, { Size = UDim2.fromOffset(142, 52), Position = UDim2.new(1, -154, 0, 11), Parent = r }, fn)
	end
	for _, n in open do
		local z = Map.Zone[n.zone]
		local cost = Map.cost(n)
		line(if State.cash >= cost then n.idx else 200 + n.idx, L.pick(n.name), z.icon .. " " .. L.pick(z.name) .. "  ·  " .. L.t("+9% pemasukan", "+9% income"), L.rp(cost), State.cash >= cost, if n.kind == "gedung" then C.orange else C.green, function()
			M.buy(n.id)
		end)
	end
	if #open == 0 then
		local r = row(list, 60, 1, C.yellow)
		U.text(if stage.need then L.t("Semua sudah dibangun! Raih akreditasi untuk membuka lahan baru.", "All built! Earn accreditation to unlock new land.") else L.t("Kampusmu lengkap!", "Your campus is complete!"), 17, { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = r })
	end
	line(500, "🪑 " .. L.t("Kursi ", "Seats ") .. d.seats .. "/" .. d.maxSeats, L.t("Menampung satu mahasiswa lagi", "Room for one more student"), if d.seats >= d.maxSeats then "MAX" else L.rp(d.seatCost), State.cash >= d.seatCost and d.seats < d.maxSeats, C.blue, function()
		M.buy("kursi")
	end)
	local r3 = row(list, 92, 501, C.paper2)
	U.text(string.format("%s\n%s ×%s  ·  %s ×%s\n%s +%d%%  ·  %s +%d%%  ·  %s +%d%%", L.t("Rincian pemasukan", "Income breakdown"), L.t("Bangunan", "Buildings"), string.format("%.2f", E.LevelIncome ^ d.campusLevel), L.t("Akreditasi", "Accreditation"), tostring(stage.mult), L.t("Buku", "Yearbook"), F.yearbookSets(d.yearbook) * 5, L.t("Teman", "Friends"), math.min(30, d.friends * 10), L.t("Cabang", "Branches"), d.branch * E.BranchBonus * 100), 16, { Size = UDim2.new(1, -24, 1, -10), Position = UDim2.fromOffset(12, 5), Parent = r3 })
end
local function tabStudents(list: Instance)
	local d = State.data
	local ready = 0
	for i in d.students do
		if State.gpaOf(i) >= 4 and not d.students[i].favorite then
			ready += 1
		end
	end
	local favs = 0
	for _, st in d.students do
		favs += if st.favorite then 1 else 0
	end
	local top = row(list, 60, 0, C.paper2)
	U.text(string.format("%d/%d %s  ·  ❤️ %d/%d", #d.students, d.seats, L.t("kursi", "seats"), favs, F.favoriteSlots(d.acc)), 17, { Size = UDim2.new(1, -190, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = top })
	U.button("🎓 " .. L.t("Wisuda Massal ", "Graduate All ") .. "(" .. ready .. ")", 16, if ready > 0 then C.orange else C.gray, { Size = UDim2.fromOffset(176, 46), Position = UDim2.new(1, -184, 0, 7), Parent = top }, function()
		M.graduateAll()
	end)
	for i, st in d.students do
		local c = S.ById[st.characterId]
		local r = S.Rarity[c.rarity]
		local g = State.gpaOf(i)
		local f = row(list, 74, 100 - r.i * 10 + (if g >= 4 then -60 else 0))
		U.frame({ Size = UDim2.new(0, 10, 1, -16), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = Props.color(r.color), Parent = f }, { U.corner(5) })
		U.text(r.shape .. " " .. L.pick(c.name) .. (if st.mutation then "  " .. S.Mutations[st.mutation].icon .. "×" .. S.Mutations[st.mutation].mult else ""), 17, { Size = UDim2.new(1, -190, 0, 24), Position = UDim2.fromOffset(26, 6), TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		local _, fill = U.bar({ Size = UDim2.new(1, -200, 0, 14), Position = UDim2.fromOffset(28, 34), Parent = f }, if g >= 4 then C.orange else C.green)
		fill.Size = UDim2.fromScale(g / 4, 1)
		local inc = F.studentIncome(st.characterId, g, st.mutation) * F.campusMult(d.campusLevel, d.acc)
		U.text(string.format("IPK %.2f  ·  %s%s", g, L.rp(inc), L.t("/dtk", "/s")), 14, { Size = UDim2.new(1, -190, 0, 18), Position = UDim2.fromOffset(28, 51), TextColor3 = C.mute, Parent = f })
		U.button(if st.favorite then "❤️" else "🤍", 22, C.paper2, { Size = UDim2.fromOffset(48, 48), Position = UDim2.new(1, -164, 0, 13), Parent = f }, function()
			local ok, why = Net.fn("SetFavorite"):InvokeServer(st.id, not st.favorite)
			if not ok then
				err(why)
			end
		end)
		if g >= 4 and not st.favorite then
			U.button("🎓 " .. L.rp(F.graduateReward(st.characterId, d.campusLevel, d.acc) * (1 + d.branch * E.BranchBonus)), 15, C.orange, { Size = UDim2.fromOffset(102, 48), Position = UDim2.new(1, -110, 0, 13), Parent = f }, function()
				Net.fn("Graduate"):InvokeServer(st.id)
			end)
		else
			U.button(L.t("Lepas", "Drop"), 15, C.gray, { Size = UDim2.fromOffset(102, 48), Position = UDim2.new(1, -110, 0, 13), Parent = f }, function()
				M.confirm(L.t("Lepas ", "Drop ") .. L.pick(c.name) .. "?", L.t("Kursinya kosong lagi, tanpa hadiah wisuda.", "Frees the seat with no graduation reward."), function()
					if not Net.fn("DropStudent"):InvokeServer(st.id) then
						err("?")
					end
				end)
			end)
		end
	end
end
local function tabStaff(list: Instance)
	local d = State.data
	for i, st in E.Staff do
		local own = d.staff[st.id]
		local r = row(list, if st.id == "admin" and own then 140 else 84, i)
		U.text(st.icon .. " " .. L.pick(st.name), 20, { Size = UDim2.new(1, -170, 0, 28), Position = UDim2.fromOffset(12, 8), Parent = r })
		U.text(L.pick(st.desc), 15, { Size = UDim2.new(1, -170, 0, 38), Position = UDim2.fromOffset(12, 38), TextColor3 = C.mute, Parent = r })
		local locked = d.campusLevel < st.level
		U.button(if own then L.t("✔ Bekerja", "✔ Hired") elseif locked then "🔒 " .. st.level .. L.t(" bangunan", " builds") else L.rp(st.cost), 18, if own then C.teal elseif locked or State.cash < st.cost then C.gray else C.green, { Size = UDim2.fromOffset(140, 54), Position = UDim2.new(1, -152, 0, 14), Parent = r }, function()
			if own then
				return
			end
			local ok, why = Net.fn("BuyStaff"):InvokeServer(st.id)
			if ok then
				Audio.play("level")
				Fx.confetti(30)
			else
				err(why)
			end
		end)
		if st.id == "admin" and own then
			for k, rr in S.Order do
				local info = S.Rarity[rr]
				U.button(info.shape, 20, if d.adminFilter[rr] then Props.color(info.color) else C.paper2, { Size = UDim2.fromOffset(50, 44), Position = UDim2.fromOffset(12 + (k - 1) * 56, 88), Parent = r }, function()
					Net.fn("SetAdminFilter"):InvokeServer(rr, not d.adminFilter[rr])
				end)
			end
		end
	end
	U.text(L.t("Staf dibayar sekali dan bekerja selamanya.", "Staff are paid once and stay forever."), 15, { Size = UDim2.new(1, -12, 0, 30), LayoutOrder = 9, TextColor3 = C.mute, Parent = list })
end
local function tabSubjects(list: Instance)
	local d = State.data
	local function add(id: string, icon: string, name: string, rule: string, open: boolean, lock: string, order: number, col: Color3)
		local r = row(list, 74, order)
		U.text(icon, 34, { Size = UDim2.fromOffset(56, 74), Position = UDim2.fromOffset(6, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = r })
		U.text(name, 19, { Size = UDim2.new(1, -210, 0, 26), Position = UDim2.fromOffset(66, 9), TextColor3 = col:Lerp(C.ink, 0.25), Parent = r })
		U.text(rule, 15, { Size = UDim2.new(1, -210, 0, 32), Position = UDim2.fromOffset(66, 36), TextColor3 = C.mute, Parent = r })
		local on = d.subject == id
		U.button(if not open then "🔒 " .. lock elseif on then L.t("✔ Dipilih", "✔ Selected") else L.t("Pilih", "Select"), 16, if not open then C.gray elseif on then C.teal else C.blue, { Size = UDim2.fromOffset(122, 48), Position = UDim2.new(1, -132, 0, 13), Parent = r }, function()
			if open then
				Net.fn("SetSubject"):InvokeServer(id)
			end
		end)
	end
	add("", "🎲", L.t("Acak", "Random"), L.t("Mata kuliah berganti tiap kelas", "A new subject every class"), true, "", 0, C.ink)
	for i, s in Ev.Subjects do
		add(s.id, s.icon, L.pick(s.name), L.pick(s.rule), d.acc >= s.accreditation, if s.accreditation > 0 then E.Stages[s.accreditation].need.grade else "", i, Props.color(s.color))
	end
end
local function tabAccredit(list: Instance)
	local d = State.data
	local stage = F.stage(d.acc)
	local need = stage.need
	if not need then
		local r = row(list, 70, 1, C.yellow)
		U.text("👑 " .. L.t("Kampus Internasional! Semua akreditasi sudah kamu raih.", "International Campus! You earned every accreditation."), 19, { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = r })
		local r2 = row(list, 118, 2, C.paper2)
		U.text("🏙️ " .. L.t("Buka Cabang Baru", "Open a New Branch") .. (if d.branch > 0 then "  (" .. d.branch .. ")" else ""), 21, { Size = UDim2.new(1, -24, 0, 28), Position = UDim2.fromOffset(12, 6), Parent = r2 })
		U.text(L.t("Mulai lagi dari ruko dengan pemasukan +50% permanen.\nTetap: level dosen, staf, Buku Angkatan, dekorasi, mahasiswa favorit.", "Start again from the shophouse with +50% income forever.\nKeeps: career, staff, Yearbook, decor, favorite students."), 15, { Size = UDim2.new(1, -24, 0, 74), Position = UDim2.fromOffset(12, 36), TextColor3 = C.mute, Parent = r2 })
		local ok = d.campusLevel >= E.BranchNeed
		U.button(if ok then L.t("🏙️ BUKA CABANG", "🏙️ OPEN BRANCH") else L.t("Bangun ", "Build ") .. d.campusLevel .. "/" .. E.BranchNeed, 22, if ok then C.red else C.gray, { Size = UDim2.new(1, -12, 0, 60), LayoutOrder = 3, Parent = list }, function()
			if ok then
				M.confirm(L.t("Buka Cabang Baru?", "Open a New Branch?"), L.t("Kampus, kursi, dan uang diulang dari awal. Pemasukan +50% selamanya.", "Campus, seats and cash start over. +50% income forever."), function()
					local yes, why = Net.fn("Rebirth"):InvokeServer()
					if not yes then
						err(why)
					end
				end)
			end
		end)
		return
	end
	local nxt = E.Stages[d.acc + 2]
	local h = row(list, 76, 0, C.paper2)
	U.text(L.t("Akreditasi ", "Accreditation ") .. need.grade .. " → " .. L.pick(nxt.name), 22, { Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 8), Parent = h })
	U.text(L.t("Zona baru: ", "New zone: ") .. L.pick(nxt.zones) .. "  ·  " .. L.t("pemasukan ×", "income ×") .. nxt.mult, 16, { Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 42), TextColor3 = C.mute, Parent = h })
	for i, q in require(script.Parent.Yard).needs() do
		M.need(list, i, q[1] .. " " .. q[2], q[3], q[4], q[5] == true)
	end
	local r = row(list, 70, 8, C.paper2)
	U.text(L.t("Kampusmu tetap berdiri. Akreditasi membuka lahan baru, kursi tambahan, dan pemasukan lebih besar.", "Your campus stays. Accreditation unlocks new land, more seats, and higher income."), 15, { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = r })
	local ok = State.cash >= need.cost and d.grads >= need.grads and d.campusLevel >= need.level and d.pubs >= need.pub and d.abdi >= need.abdi and d.jab >= need.jab
	U.button(if ok then L.t("🏅 PANGGIL ASESOR!", "🏅 CALL THE ASSESSORS!") else L.t("Lengkapi syarat di atas", "Complete the goals above"), 22, if ok then C.red else C.gray, { Size = UDim2.new(1, -12, 0, 64), LayoutOrder = 9, Parent = list }, function()
		if ok then
			local yes, why = Net.fn("Accredit"):InvokeServer()
			if yes then
				U.close()
			else
				err(why)
			end
		else
			err("syarat")
		end
	end)
end
function M.campus(start: string?)
	tabbed("kampus", L.t("Kampus", "Campus"), C.blue, 600, 470, {
		{ "up", L.t("Bangun", "Build"), tabUpgrade }, { "mhs", L.t("Mahasiswa", "Students"), tabStudents }, { "staf", L.t("Staf", "Staff"), tabStaff }, { "matkul", L.t("Mata kuliah", "Subjects"), tabSubjects }, { "akre", L.t("Akreditasi", "Accreditation"), tabAccredit },
	}, start)
end
-- BUKU ANGKATAN -------------------------------------------------------------------
function M.book()
	tabbed("buku", L.t("Buku Angkatan", "Yearbook"), C.purple, 640, 470, { { "a", "", function(list: Instance)
		local d = State.data
		local sets = F.yearbookSets(d.yearbook)
		local top = row(list, 48, 0, C.paper2)
		U.text(L.t("Lengkapi satu kelangkaan: pemasukan +5% permanen", "Complete a rarity: +5% income forever") .. "  (" .. sets .. "/6)", 16, { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = top })
		local function section(name: string, r: any, chars: { any }, order: number)
			local got = 0
			local cells = {}
			for _, c in chars do
				local n = d.yearbook[c.id .. ":biasa"] or 0
				local muts = ""
				for _, m in S.MutationOrder do
					local q = d.yearbook[c.id .. ":" .. m] or 0
					n += q
					if q > 0 then
						muts ..= S.Mutations[m].icon
					end
				end
				got += if n > 0 then 1 else 0
				table.insert(cells, { c, n, muts })
			end
			local rows = math.ceil(#chars / 4)
			local f = row(list, 40 + rows * 88, order)
			U.text(r.shape .. " " .. name .. "  " .. got .. "/" .. #chars, 19, { Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(12, 2), TextColor3 = Props.color(r.color):Lerp(C.ink, 0.2), Parent = f })
			local g = U.frame({ Size = UDim2.new(1, -16, 1, -40), Position = UDim2.fromOffset(8, 36), BackgroundTransparency = 1, Parent = f }, { U.new("UIGridLayout", { CellSize = UDim2.new(0.25, -6, 0, 80), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
			for k, q in cells do
				local have = q[2] > 0
				local cell = U.frame({ BackgroundColor3 = if have then Props.color(r.color):Lerp(C.white, 0.72) else Color3.fromHex("DED6C6"), LayoutOrder = k, Parent = g }, { U.corner(10), U.stroke(2, if have then nil else C.gray) })
				U.text(if have then L.pick(q[1].name) else "???", 14, { Size = UDim2.new(1, -8, 0, 40), Position = UDim2.fromOffset(4, 6), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = if have then C.ink else C.mute, Parent = cell })
				U.text(if have then "×" .. q[2] .. " " .. q[3] else r.shape, 16, { Size = UDim2.new(1, -8, 0, 24), Position = UDim2.fromOffset(4, 50), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.mute, Parent = cell })
			end
		end
		for i, k in S.Order do
			section(L.pick(S.Rarity[k].name), S.Rarity[k], S.ByRarity[k], i)
		end
		section(L.t("Edisi Khusus (Sabtu–Minggu, saat Festival)", "Limited (weekends, during Festival)"), S.Rarity.jenius, S.Weekly, 9)
		local mr = row(list, 40 + #S.MutationOrder * 28, 10, C.paper2)
		U.text(L.t("Mutasi", "Mutations"), 19, { Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(12, 2), Parent = mr })
		for i, m in S.MutationOrder do
			local q = S.Mutations[m]
			U.text(string.format("%s %s ×%s  ·  %s", q.icon, L.pick(q.name), tostring(q.mult), L.pick(q.hint)), 16, { Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 8 + i * 27), Parent = mr })
		end
	end } })
end
-- TOKO ------------------------------------------------------------------------------
function M.shop()
	local function item(list: Instance, key: string, p: any, pass: boolean)
		local d = State.data
		local own = pass and d.passes[key]
		local r = row(list, 86, p.order)
		U.text(p.icon, 40, { Size = UDim2.fromOffset(64, 86), Position = UDim2.fromOffset(6, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = r })
		U.text(L.pick(p.name), 20, { Size = UDim2.new(1, -220, 0, 26), Position = UDim2.fromOffset(74, 6), Parent = r })
		local desc = L.pick(p.desc)
		if p.minutes then
			desc ..= " (" .. L.rp(math.max(p.minutes * 60, d.baseIncome * 60 * p.minutes)) .. ")"
		end
		U.text(desc, 14, { Size = UDim2.new(1, -224, 0, 50), Position = UDim2.fromOffset(74, 32), TextColor3 = C.mute, TextYAlignment = Enum.TextYAlignment.Top, Parent = r })
		U.button(if own then L.t("✔ Punya", "✔ Owned") elseif p.id == 0 then L.t("Segera hadir", "Coming soon") else "R$ " .. p.price, 17, if own then C.teal elseif p.id == 0 then C.gray else C.green, { Size = UDim2.fromOffset(128, 54), Position = UDim2.new(1, -138, 0, 16), Parent = r }, function()
			if own or p.id == 0 then
				return
			end
			if pass then
				MPS:PromptGamePassPurchase(Players.LocalPlayer, p.id)
			else
				MPS:PromptProductPurchase(Players.LocalPlayer, p.id)
			end
		end)
	end
	tabbed("toko", L.t("Toko", "Shop"), C.green, 600, 460, {
		{ "pass", "Gamepass", function(list)
			for k, p in Shop.Passes do
				item(list, k, p, true)
			end
		end },
		{ "uang", L.t("Uang & Festival", "Cash & Festival"), function(list)
			for k, p in Shop.Products do
				item(list, k, p, false)
			end
		end },
	})
end
-- HARIAN ----------------------------------------------------------------------------
local function rewardText(r: any): string
	local d = State.data
	local out = {}
	if r.cash then
		table.insert(out, L.rp(math.max(r.cash, d.baseIncome * 60 * (r.min or 0))))
	end
	if r.xp then
		table.insert(out, r.xp .. " XP")
	end
	if r.pick then
		table.insert(out, L.t("1 Berprestasi pilihanmu", "Pick 1 Achiever"))
	end
	return table.concat(out, " + ")
end
function M.dailyReady(): boolean
	local d = State.data
	if d.daily.lastDay ~= d.today then
		return true
	end
	for _, m in d.missions do
		if d.daily.missionDay == d.today and (d.daily.missions[m.id] or 0) >= m.goal and not d.daily.claimed[m.id] then
			return true
		end
	end
	return false
end
function M.daily(start: string?)
	local function got(r: any)
		Audio.play("level")
		Fx.confetti(40)
		local v = workspace.CurrentCamera.ViewportSize
		Fx.coins(14, v / 2)
		U.toast((if r.cash > 0 then "+" .. L.rp(r.cash) .. "  " else "") .. (if r.xp > 0 then "+" .. r.xp .. " XP" else ""), C.green)
	end
	tabbed("harian", L.t("Absen & Misi", "Daily"), C.orange, 580, 450, {
		{ "absen", L.t("Absen Dosen", "Check-in"), function(list)
			local d = State.data
			local done = d.daily.lastDay == d.today
			local idx = if done then (d.daily.streak - 1) % 7 + 1 else d.daily.streak % 7 + 1
			local box = U.frame({ Size = UDim2.new(1, -12, 0, 196), BackgroundTransparency = 1, LayoutOrder = 1, Parent = list }, { U.new("UIGridLayout", { CellSize = UDim2.new(0.25, -8, 0, 92), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
			for i, r in Career.Daily do
				local past = i < idx or (i == idx and done)
				local c = U.frame({ BackgroundColor3 = if past then Color3.fromHex("CDEFD2") elseif i == idx then C.yellow else C.white, LayoutOrder = i, Parent = box }, { U.corner(12), U.stroke(if i == idx then 4 else 2) })
				U.text(L.t("Hari ", "Day ") .. i, 15, { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 4), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
				U.text(if past then "✅" else r.icon, 28, { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 23), TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
				U.text(rewardText(r), 13, { Size = UDim2.new(1, -6, 0, 30), Position = UDim2.fromOffset(3, 58), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.mute, Parent = c })
			end
			if not done and Career.Daily[idx].pick then
				for k, c in S.ByRarity.prestasi do
					U.button(L.pick(c.name), 17, C.blue, { Size = UDim2.new(1, -12, 0, 46), LayoutOrder = 2 + k, Parent = list }, function()
						local ok, r = Net.fn("ClaimDaily"):InvokeServer(c.id)
						if ok then
							got(r)
						else
							err(r)
						end
					end)
				end
			else
				U.button(if done then L.t("Sudah absen. Sampai besok!", "Checked in. See you tomorrow!") else L.t("ABSEN SEKARANG", "CHECK IN"), 21, if done then C.gray else C.green, { Size = UDim2.new(1, -12, 0, 60), LayoutOrder = 2, Parent = list }, function()
					if not done then
						local ok, r = Net.fn("ClaimDaily"):InvokeServer()
						if ok then
							got(r)
						else
							err(r)
						end
					end
				end)
			end
			U.text(L.t("Terlewat sehari? Tenang, hitungannya tidak diulang dari awal.", "Missed a day? Relax, your progress never resets."), 15, { Size = UDim2.new(1, -12, 0, 26), LayoutOrder = 20, TextColor3 = C.mute, Parent = list })
		end },
		{ "misi", L.t("Misi hari ini", "Missions"), function(list)
			local d = State.data
			local fresh = d.daily.missionDay == d.today
			for i, m in d.missions do
				local n = if fresh then d.daily.missions[m.id] or 0 else 0
				local claimed = fresh and d.daily.claimed[m.id]
				local r = row(list, 84, i)
				U.text(m.icon .. " " .. L.pick(m.name), 18, { Size = UDim2.new(1, -160, 0, 28), Position = UDim2.fromOffset(12, 6), Parent = r })
				local b, fill = U.bar({ Size = UDim2.new(1, -170, 0, 20), Position = UDim2.fromOffset(12, 36), Parent = r }, C.orange)
				fill.Size = UDim2.fromScale(math.clamp(n / m.goal, 0, 1), 1)
				U.text(n .. "/" .. m.goal, 14, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = b })
				U.text(rewardText(Career.MissionReward), 14, { Size = UDim2.new(1, -170, 0, 20), Position = UDim2.fromOffset(12, 60), TextColor3 = C.mute, Parent = r })
				U.button(if claimed then "✅" else L.t("Ambil", "Claim"), 18, if claimed then C.teal elseif n >= m.goal then C.green else C.gray, { Size = UDim2.fromOffset(120, 54), Position = UDim2.new(1, -132, 0, 15), Parent = r }, function()
					if n >= m.goal and not claimed then
						local ok, q = Net.fn("ClaimMission"):InvokeServer(m.id)
						if ok then
							got(q)
						end
					end
				end)
			end
		end },
		{ "kode", L.t("Kode", "Codes"), function(list)
			local box = U.new("TextBox", { Size = UDim2.new(1, -12, 0, 60), PlaceholderText = L.t("Tulis kode di sini", "Type a code"), Text = "", TextSize = 24, Font = U.Font, BackgroundColor3 = C.white, TextColor3 = C.ink, ClearTextOnFocus = false, LayoutOrder = 1, Parent = list }, { U.corner(14), U.stroke(3) })
			U.button(L.t("Tukar", "Redeem"), 21, C.green, { Size = UDim2.new(1, -12, 0, 56), LayoutOrder = 2, Parent = list }, function()
				local ok, r = Net.fn("RedeemCode"):InvokeServer(box.Text)
				if ok then
					got(r)
				else
					err(r)
				end
			end)
			U.text(L.t("Kode baru dibagikan lewat TikTok dan Discord setiap update.", "New codes drop on TikTok and Discord with every update."), 15, { Size = UDim2.new(1, -12, 0, 40), LayoutOrder = 3, TextColor3 = C.mute, Parent = list })
		end },
	}, start)
end
-- LAINNYA -----------------------------------------------------------------------------
function M.emotes()
	local _, body = U.modal(L.t("Stiker", "Stickers"), C.pink, 460, 330)
	local g = U.scroll({ Size = UDim2.fromScale(1, 1), Parent = body }, { U.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 0, 58), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }), U.pad(4) })
	for i, e in Ev.Emotes do
		U.button(e[1] .. " " .. (if L.en then e[3] else e[2]), 16, C.paper2, { LayoutOrder = i, Parent = g }, function()
			U.close()
			Net.fn("Emote"):InvokeServer(i)
		end)
	end
end
function M.settings()
	tabbed("setelan", L.t("Setelan", "Settings"), C.teal, 440, 420, { { "a", "", function(list)
		for i, q in { { "music", L.t("🎵 Musik", "🎵 Music") }, { "sfx", L.t("🔊 Efek suara", "🔊 Sound effects") }, { "lite", L.t("🔋 Mode Hemat", "🔋 Lite Mode") }, { "en", "🌐 English" } } do
			local r = row(list, 60, i)
			U.text(q[2], 20, { Size = UDim2.new(1, -120, 1, 0), Position = UDim2.fromOffset(14, 0), Parent = r })
			local on = State.data.settings[q[1]]
			U.button(if on then "ON" else "OFF", 18, if on then C.green else C.gray, { Size = UDim2.fromOffset(88, 44), Position = UDim2.new(1, -98, 0, 8), Parent = r }, function()
				State.data.settings[q[1]] = not on
				task.spawn(function()
					Net.fn("Setting"):InvokeServer(q[1], not on)
				end)
				State.fire("settings")
				M.refresh()
				if q[1] == "en" then
					M.settings()
				end
			end)
		end
		if State.data.memory then
			U.text(L.t("⚠️ Penyimpanan tidak aktif di Studio ini; progres tidak disimpan.", "⚠️ Saving is off in this Studio session."), 15, { Size = UDim2.new(1, -12, 0, 44), LayoutOrder = 9, TextColor3 = C.red, Parent = list })
		end
	end } })
end
function M.confirm(title: string, desc: string, yes: () -> ())
	local _, body = U.modal(title, C.red, 420, 210)
	U.text(desc, 18, { Size = UDim2.new(1, 0, 0, 60), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	U.button(L.t("Batal", "Cancel"), 20, C.paper2, { Size = UDim2.new(0.5, -8, 0, 54), Position = UDim2.fromOffset(0, 74), Parent = body }, U.close)
	U.button(L.t("Ya", "Yes"), 20, C.red, { Size = UDim2.new(0.5, -8, 0, 54), Position = UDim2.new(0.5, 8, 0, 74), Parent = body }, function()
		U.close()
		yes()
	end)
end
function M.offline(o: any)
	local _, body = U.modal(L.t("Selamat datang kembali!", "Welcome back!"), C.orange, 460, 300)
	local h, m = o.seconds // 3600, (o.seconds % 3600) // 60
	U.text(L.t(string.format("Kamu pergi %d jam %d menit.", h, m), string.format("You were away %dh %dm.", h, m)), 18, { Size = UDim2.new(1, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.mute, Parent = body })
	U.text("+" .. L.rp(o.cash), 44, { Size = UDim2.new(1, 0, 0, 58), Position = UDim2.fromOffset(0, 30), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.green, Parent = body })
	U.text("🎓 " .. o.ready .. L.t(" mahasiswa siap wisuda!", " students ready to graduate!"), 20, { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 90), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	U.button(if o.ready > 0 then L.t("WISUDA MASSAL!", "GRADUATE ALL!") else L.t("Mantap!", "Nice!"), 26, C.orange, { Size = UDim2.new(1, 0, 0, 70), Position = UDim2.new(0, 0, 1, -76), Parent = body }, function()
		U.close()
		if o.ready > 0 then
			M.graduateAll()
		end
	end)
end
function M.graduateAll()
	local ok = Net.fn("GraduateAll"):InvokeServer()
	if not ok then
		U.toast(L.t("Belum ada yang ber-IPK 4,0", "Nobody has a 4.0 yet"), C.orange)
	end
end
local streak, lastBuy = 0, 0
-- id = "kursi" atau id bagian kampus
function M.buy(id: string): boolean
	local ok, res = Net.fn("BuyUpgrade"):InvokeServer(if id == "kursi" then "kursi" else "bangun", id)
	if ok then
		streak = if os.clock() - lastBuy < 2.2 then math.min(14, streak + 1) else 0
		lastBuy = os.clock()
		State.fire("bought", id, Map.ById[id], streak)
	else
		if res ~= "cepat" then
			err(res)
		end
	end
	return ok
end
function M.refresh()
	if current then
		current.refresh()
	end
end
function M.init()
	local due = false
	State.on("data", function()
		-- hindari menggambar ulang beruntun
		if current and not due then
			due = true
			task.delay(0.15, function()
				due = false
				if current and current.name ~= "harian" or current and State.data then
					local focused = game:GetService("UserInputService"):GetFocusedTextBox()
					if not focused then
						M.refresh()
					end
				end
			end)
		end
	end)
end
return M
