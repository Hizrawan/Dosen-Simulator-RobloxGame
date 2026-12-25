--!strict
-- HUD: uang kiri atas, target tengah atas, empat tombol kanan, tombol kelas bawah tengah.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local F = require(Shared.Formulas)
local A = require(Shared.Config.Academic)
local Props = require(Shared.Props)
local L = require(Shared.Lang)
local Net = require(Shared.Net)
local W = require(Shared.Config.World)
local Map = require(Shared.Config.Campus)
local U = require(script.Parent.UI)
local State = require(script.Parent.State)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local Panels = require(script.Parent.Panels)
local Class = require(script.Parent.Class)
local Career = require(script.Parent.Career)
local Activity = require(script.Parent.Activity)
local Yard = require(script.Parent.Yard)
local Build = require(script.Parent.Build)
local M = {}
local C = U.C
local ui: any = {}
M.UI = ui
local shown = 0
local badges: () -> ()
local function outline(l: TextLabel, t: number?)
	U.new("UIStroke", { Thickness = t or 3, Color = C.ink, Parent = l })
end
local function build()
	if ui.root then
		ui.root:Destroy()
	end
	local vp = U.Gui.AbsoluteSize
	local small = vp.Y < 500 or vp.X < 700
	State.compact = small
	local root = U.frame({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = U.Gui })
	ui.root = root
	-- uang
	local money = U.frame({ Size = UDim2.fromOffset(if small then 176 else 214, if small then 62 else 74), Position = UDim2.fromOffset(8, 8), Parent = root }, { U.corner(18), U.stroke(4) })
	ui.cash = U.text("Rp0", if small then 25 else 31, { Size = UDim2.new(1, -20, 0.56, 0), Position = UDim2.new(0, 12, 0, 3), TextWrapped = false, Parent = money })
	ui.income = U.text("", if small then 15 else 17, { Size = UDim2.new(1, -20, 0.36, 0), Position = UDim2.new(0, 12, 0.57, 0), TextColor3 = C.green, TextWrapped = false, Parent = money })
	Fx.CashTarget = money
	-- jabatan & XP
	local rk = U.new("TextButton", { Text = "", Size = UDim2.fromOffset(if small then 176 else 214, 30), Position = UDim2.fromOffset(8, if small then 78 else 92), BackgroundColor3 = C.paper2, ClipsDescendants = true, Parent = root }, { U.corner(12), U.stroke(3) })
	U.press(rk, function()
		Career.open("jabatan")
	end)
	ui.xp = U.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.yellow, Parent = rk }, { U.corner(12) })
	ui.rank = U.text("", 14, { Size = UDim2.new(1, -14, 0.62, 0), Position = UDim2.new(0, 8, 0.19, 0), TextScaled = true, ZIndex = 2, TextWrapped = false, Parent = rk })
	-- target
	local tg = U.new("TextButton", { Size = UDim2.fromOffset(if small then math.min(250, vp.X - 390) else 340, 50), Position = UDim2.new(0.5, if small then 0 else 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.paper, Text = "", Parent = root }, { U.corner(16), U.stroke(3) })
	if vp.X < 620 then
		tg.Position = UDim2.new(0.5, 0, 0, 116)
		tg.Size = UDim2.fromOffset(vp.X - 190, 50)
	end
	U.press(tg, function()
		Panels.campus(ui.goalTab or "akre")
	end)
	ui.goal = U.text("", if small then 14 else 17, { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 3), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Parent = tg })
	local _, gf = U.bar({ Size = UDim2.new(1, -20, 0, 14), Position = UDim2.fromOffset(10, 29), Parent = tg }, C.orange)
	ui.goalFill = gf
	ui.goalBox = tg
	-- kanan
	local size = if small then 56 else 68
	local right = U.frame({ Size = UDim2.fromOffset(size, size * 4 + 30), Position = UDim2.new(1, -8, 0, 8), AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1, Parent = root }, { U.list(8) })
	for i, b in { { "🏫", L.t("Kampus", "Campus"), C.blue, function() Panels.campus() end }, { "🎖️", L.t("Karier", "Career"), C.purple, function() Career.open(if Career.ready() then nil else "jabatan") end }, { "🛋️", L.t("Tata", "Decorate"), C.pink, Build.enter }, { "🛒", L.t("Toko", "Shop"), C.green, Panels.shop } } do
		local btn = U.button("", 12, b[3] :: Color3, { Name = "Menu" .. i, Size = UDim2.fromOffset(size, size), LayoutOrder = i, Parent = right }, b[4] :: any)
		U.text(b[1] :: string, size * 0.45, { Size = UDim2.new(1, 0, 0.62, 0), Position = UDim2.fromScale(0, 0.03), TextXAlignment = Enum.TextXAlignment.Center, Parent = btn })
		local l = U.text(b[2] :: string, if small then 12 else 14, { Size = UDim2.new(1, 0, 0.32, 0), Position = UDim2.fromScale(0, 0.63), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.white, TextWrapped = false, Parent = btn })
		outline(l, 2)
		if i <= 2 then
			ui["dot" .. i] = U.text("", 13, { Size = UDim2.fromOffset(24, 22), Position = UDim2.fromOffset(-9, -6), BackgroundTransparency = 0, BackgroundColor3 = C.red, TextColor3 = C.white, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 4, Parent = btn })
			U.corner(11).Parent = ui["dot" .. i]
		end
	end
	-- kiri: ikon kecil
	local left = U.frame({ Size = UDim2.fromOffset(270, 46), Position = UDim2.fromOffset(8, if small then 114 else 130), BackgroundTransparency = 1, Parent = root }, { U.list(7, true) })
	for i, b in { { "📅", function() Panels.daily() end, "daily" }, { "📒", Panels.book }, { "😄", Panels.emotes }, { "🛵", function()
		if not Net.fn("Vehicle"):InvokeServer() then
			U.toast(L.t("Motor kampus terbuka setelah jadi Asisten Ahli", "The scooter unlocks at Assistant Lecturer"), C.orange)
		end
	end }, { "📷", function()
		State.photo = true
		State.fire("hud")
	end }, { "⚙️", Panels.settings } } do
		local k = U.button(b[1] :: string, 23, C.paper, { Size = UDim2.fromOffset(if small then 40 else 44, if small then 40 else 44), LayoutOrder = i, Parent = left }, b[2] :: any)
		if b[3] then
			ui.dailyDot = U.frame({ Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -9, 0, -5), BackgroundColor3 = C.red, Visible = false, ZIndex = 3, Parent = k }, { U.corner(8), U.stroke(2) })
		end
	end
	-- tombol kelas
	ui.classBtn = U.button("", 24, C.orange, { Size = UDim2.fromOffset(if small then 176 else 226, 62), Position = UDim2.new(0.5, if small then 84 else 108, 1, -12), AnchorPoint = Vector2.new(0.5, 1), Parent = root }, function()
		if ui.joinPlot then
			local v = State.views[ui.joinPlot]
			local ok, why = Net.fn("JoinClass"):InvokeServer(v and v.owner)
			if not ok then
				U.toast(why, C.red)
			end
		elseif ui.nearPlot ~= State.data.plot then
			-- pulang cepat ke depan kampus sendiri
			local char = Players.LocalPlayer.Character
			if char then
				Audio.play("wush")
				char:PivotTo(W.Plots[State.data.plot] * CFrame.new(0, 4, 24))
			end
		else
			Class.request()
		end
	end)
	ui.actBtn = U.button("📋 " .. L.t("KEGIATAN", "ACTIVITIES"), if small then 19 else 23, C.purple, { Size = UDim2.fromOffset(if small then 158 else 206, 62), Position = UDim2.new(0.5, if small then -88 else -114, 1, -12), AnchorPoint = Vector2.new(0.5, 1), Parent = root }, function()
		Career.open("kegiatan")
	end)
	-- kemajuan kegiatan yang sedang berjalan
	ui.job = U.text("", 22, { Size = UDim2.fromOffset(210, 42), Position = UDim2.new(0.5, 0, 0, 98), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0, BackgroundColor3 = C.yellow, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, Parent = root })
	U.corner(14).Parent = ui.job
	U.stroke(3).Parent = ui.job
	ui.like = U.button("❤️", 20, C.pink, { Size = UDim2.fromOffset(150, 48), Position = UDim2.new(0.5, 0, 1, -88), AnchorPoint = Vector2.new(0.5, 1), Visible = false, Parent = root }, function()
		local v = State.views[ui.nearPlot or 0]
		if v then
			local ok = Net.fn("LikeCampus"):InvokeServer(v.owner)
			U.toast(if ok then L.t("Kamu menyukai kampus ", "You liked ") .. v.name else L.t("Sudah disukai hari ini", "Already liked today"), C.pink)
		end
	end)
	-- festival
	ui.fest = U.text("", 17, { Size = UDim2.fromOffset(250, 30), Position = UDim2.new(0.5, 0, 0, if vp.X < 620 then 172 else 64), AnchorPoint = Vector2.new(0.5, 0), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.white, TextWrapped = false, Parent = root })
	outline(ui.fest, 2.5)
	-- penutup mode foto
	if ui.photo then
		ui.photo:Destroy()
	end
	ui.photo = U.button("📷 ✖", 18, C.paper, { Size = UDim2.fromOffset(70, 48), Position = UDim2.new(1, -8, 1, -8), AnchorPoint = Vector2.new(1, 1), Visible = false, BackgroundTransparency = 0.4, Parent = U.Gui }, function()
		State.photo = false
		State.fire("hud")
	end)
end
local function goal()
	local d = State.data
	local stage = F.stage(d.acc)
	local need = stage.need
	for i in d.students do
		if State.gpaOf(i) >= 4 and not d.students[i].favorite and (not need or d.grads < need.grads) then
			ui.goal.Text = "🎓 " .. L.t("Ada yang siap wisuda!", "Someone can graduate!")
			ui.goalFill.Size = UDim2.fromScale(1, 1)
			ui.goalTab = "mhs"
			return
		end
	end
	ui.goalTab = "akre"
	if not need then
		ui.goal.Text = "👑 " .. L.t("Kampus Internasional", "International Campus")
		ui.goalFill.Size = UDim2.fromScale(1, 1)
		return
	end
	if d.campusLevel < need.level then
		ui.goal.Text = "🏫 " .. L.t("Akreditasi ", "Accreditation ") .. need.grade .. ": " .. L.t("Bangun ", "Build ") .. d.campusLevel .. "/" .. need.level
		ui.goalFill.Size = UDim2.fromScale(d.campusLevel / need.level, 1)
	elseif d.grads < need.grads then
		ui.goal.Text = "🎓 " .. L.t("Akreditasi ", "Accreditation ") .. need.grade .. ": " .. L.t("Wisuda ", "Graduate ") .. d.grads .. "/" .. need.grads
		ui.goalFill.Size = UDim2.fromScale(d.grads / need.grads, 1)
	else
		-- syarat akreditasi berikutnya yang belum terpenuhi
		for _, q in { "4", "5", "6", "1" } do
			local n = Yard.needs()[tonumber(q) :: number]
			if n[3] < n[4] then
				ui.goal.Text = n[1] .. " " .. L.t("Akreditasi ", "Accreditation ") .. need.grade .. ": " .. n[2] .. " " .. (if n[5] then L.rp(n[3]) .. "/" .. L.rp(n[4]) else n[3] .. "/" .. n[4])
				ui.goalFill.Size = UDim2.fromScale(math.clamp(n[3] / n[4], 0, 1), 1)
				return
			end
		end
		ui.goal.Text = "🏅 " .. L.t("SIAP AKREDITASI! Ketuk di sini", "READY! Tap here")
		ui.goalFill.Size = UDim2.fromScale(1, 1)
	end
end
local function visibility()
	local hide = State.inClass or State.building or State.photo or State.cutscene
	ui.root.Visible = not hide
	ui.photo.Visible = State.photo
end
-- angka merah: berapa bagian kampus yang sudah terbeli uangnya, dan karier yang siap diambil
function badges()
	local d = State.data
	local n = 0
	for _, node in Map.available(d.built, d.acc) do
		n += if State.cash >= Map.cost(node) then 1 else 0
	end
	ui.dot1.Visible = n > 0
	ui.dot1.Text = tostring(n)
	ui.dot2.Visible = Career.ready()
	ui.dot2.Text = "!"
end
function M.refresh()
	local d = State.data
	if not d then
		return
	end
	local rank, nxt = A.Ranks[d.jab], A.Ranks[d.jab + 1]
	local kum = A.kum(d.kum)
	ui.rank.Text = "🎖️ " .. L.pick(rank.name) .. "  " .. math.floor(kum) .. (if nxt then "/" .. nxt.kum else "")
	ui.xp.BackgroundColor3 = Props.color(rank.color):Lerp(C.white, 0.35)
	ui.xp.Size = UDim2.fromScale(if nxt then math.clamp((kum - rank.kum) / (nxt.kum - rank.kum), 0, 1) else 1, 1)
	badges()
	ui.dailyDot.Visible = d.tutorial >= 4 and Panels.dailyReady()
	goal()
	visibility()
end
function M.init()
	build()
	local lastSize = U.Gui.AbsoluteSize
	U.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if (U.Gui.AbsoluteSize - lastSize).Magnitude > 40 then
			lastSize = U.Gui.AbsoluteSize
			build()
			M.refresh()
		end
	end)
	State.on("data", M.refresh)
	State.on("hud", visibility)
	State.on("class", visibility)
	State.on("settings", function()
		L.en = State.data.settings.en
		build()
		M.refresh()
	end)
	State.on("tick", function()
		if State.data then
			goal()
			badges()
			ui.income.Text = "+" .. L.rp(State.income) .. L.t("/dtk", "/s")
		end
	end)
	local acc = 0
	RunService.PreRender:Connect(function(dt)
		if not State.data then
			return
		end
		-- angka uang bergulir halus
		local target = State.cash + State.income * math.min(1, os.clock() - (State.tickAt or 0))
		shown += (target - shown) * math.min(1, dt * 9)
		if math.abs(target - shown) < 1 then
			shown = target
		end
		ui.cash.Text = L.rp(math.max(0, math.floor(shown + 0.5)))
		acc += dt
		if acc < 0.15 then
			return
		end
		acc = 0
		-- tombol kelas
		local char = Players.LocalPlayer.Character
		local pos = if char and char.PrimaryPart then char.PrimaryPart.Position else Vector3.zero
		local near = 0
		for i, cf in W.Plots do
			local p = cf:PointToObjectSpace(pos)
			if math.abs(p.X) < W.PlotHalfX and p.Z > W.PlotBack and p.Z < W.PlotFront + 3 then
				near = i
			end
		end
		ui.nearPlot = near
		ui.joinPlot = nil
		local d = State.data
		local v = State.views[near]
		ui.like.Visible = v ~= nil and near ~= d.plot
		if v and near ~= d.plot then
			ui.like.Text = (if d.liked[tostring(v.owner)] then "❤️ " else "🤍 ") .. L.t("Suka ", "Like ") .. "(" .. v.likes .. ")"
		end
		local btn = ui.classBtn
		local buff = State.buffLeft - (os.clock() - State.buffAt)
		if near ~= d.plot and v and State.liveClass and State.liveClass[near] and State.liveClass[near] > workspace:GetServerTimeNow() + 8 then
			ui.joinPlot = near
			btn.Text = "🤝 " .. L.t("Jadi Dosen Tamu", "Guest-teach")
			btn.BackgroundColor3 = C.teal
		elseif near ~= d.plot then
			btn.Text = "🏫 " .. L.t("Kembali ke kampusmu", "Go back to campus")
			btn.BackgroundColor3 = C.gray
		else
			local cd = Class.CooldownUntil - os.clock()
			if cd > 0 then
				btn.Text = L.t("Istirahat ", "Break ") .. math.ceil(cd) .. (if buff > 0 then "  ·  🔥" .. math.ceil(buff) else "")
				btn.BackgroundColor3 = C.gray
			else
				btn.Text = "🔔 " .. L.t("MULAI KELAS", "START CLASS")
				btn.BackgroundColor3 = if math.floor(os.clock() * 1.5) % 2 == 0 then C.orange else Color3.fromHex("FF9F45")
			end
		end
		local text = Activity.guide()
		ui.job.Visible = text ~= nil
		ui.job.Text = text or ""
		-- festival
		local w = State.world
		if w.festivalNext then
			local now = workspace:GetServerTimeNow()
			if w.festivalEnd > now then
				ui.fest.Text = "🎉 " .. L.t("FESTIVAL PENDAFTARAN ", "ENROLLMENT FESTIVAL ") .. L.time(w.festivalEnd - now)
				ui.fest.TextColor3 = C.yellow
			else
				ui.fest.Text = (if w.rain then "🌧️ " elseif w.night then "🌙 " else "") .. "Festival " .. L.time(w.festivalNext - now)
				ui.fest.TextColor3 = C.white
			end
		end
	end)
	State.on("bought", function()
		U.pop(ui.income, 1.35)
	end)
end
return M
