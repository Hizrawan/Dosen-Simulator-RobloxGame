--!strict
-- Kegiatan di dunia: antrean layanan, meja layanan, desa binaan, kurir, seminar, dan kuis.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PPS = game:GetService("ProximityPromptService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local A = require(Shared.Config.Academic)
local W = require(Shared.Config.World)
local L = require(Shared.Lang)
local Net = require(Shared.Net)
local Props = require(Shared.Props)
local U = require(script.Parent.UI)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Fx = require(script.Parent.Fx)
local Rigs = require(script.Parent.Rigs)
local Campus = require(script.Parent.CampusView)
local M = {}
local C = U.C
local me = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "DosenSimKegiatan"
folder.Parent = workspace
M.JobCd = {} :: { [string]: number }
M.VillageCd = 0
local function now(): number
	return workspace:GetServerTimeNow()
end
local function anchor(at: CFrame): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = true, false, false, false, 1, Vector3.one
	p.CFrame = at
	p.Parent = folder
	return p
end
local function prompt(at: CFrame, action: string, object: string, hold: number, fn: (Player) -> ()): (Part, ProximityPrompt)
	local p = anchor(at)
	local q = Instance.new("ProximityPrompt")
	q.ActionText, q.ObjectText, q.HoldDuration = action, object, hold
	q.MaxActivationDistance = 9
	q.RequiresLineOfSight = false
	q.KeyboardKeyCode = Enum.KeyCode.F
	q.Triggered:Connect(fn)
	q.Parent = p
	return p, q
end
function M.go(cf: CFrame)
	local char = me.Character
	if char then
		Audio.play("wush")
		char:PivotTo(cf)
	end
end
function M.home()
	M.go(W.Plots[State.data.plot] * CFrame.new(0, 4, 24))
end
function M.why(code: any)
	Audio.play("salah")
	U.toast(({ jeda = L.t("Istirahat dulu sebentar", "Take a short break first"), sibuk = L.t("Selesaikan kegiatan yang berjalan dulu", "Finish your current activity first"), jauh = L.t("Terlalu jauh", "Too far away"), jabatan = L.t("Jabatanmu belum cukup", "Your rank is too low"), slot = L.t("Slot riset penuh", "Research slots are full"), uang = L.t("Uang belum cukup", "Not enough cash"), syarat = L.t("Syarat belum lengkap", "Requirements not met"), salah = L.t("Barangnya salah!", "Wrong item!"), hilang = L.t("Mahasiswanya sudah pergi", "They already left"), level = L.t("Belum terbuka", "Not unlocked yet") } :: any)[code] or L.t("Belum bisa", "Not yet"), C.red)
end
-- KUIS --------------------------------------------------------------------------------------
function M.quiz(title: string, color: Color3, first: any, done: (any) -> ())
	local holder, body = U.modal(title, color, 520, 330)
	local over = false
	local function show(q: any)
		for _, c in body:GetChildren() do
			c:Destroy()
		end
		U.text(q.i .. "/" .. q.n, 16, { Size = UDim2.new(1, 0, 0, 20), TextColor3 = C.mute, TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
		U.text(L.pick(q.q), 25, { Size = UDim2.new(1, 0, 0, 84), Position = UDim2.fromOffset(0, 20), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
		local _, fill = U.bar({ Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 108), Parent = body }, C.orange)
		fill.Size = UDim2.fromScale(1, 1)
		U.tween(fill, q.seconds, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
		local answered = false
		local btns = {}
		local function answer(k: number)
			if answered or over then
				return
			end
			answered = true
			local good, r = Net.fn("Quiz"):InvokeServer(k)
			Audio.play(if good then "benar" else "salah", q.i)
			for i, b in btns do
				b.BackgroundColor3 = if i == k then (if good then C.green else C.red) else C.gray
			end
			task.wait(0.55)
			if over or not r then
				return
			end
			if r.next then
				show(r.next)
			else
				over = true
				U.close()
				done(r.result)
			end
		end
		for i, a in q.a do
			btns[i] = U.button(L.pick(a), if #L.pick(a) <= 4 then 44 else 21, if i == 1 then C.blue else C.purple, { Size = UDim2.new(0.5, -8, 1, -136), Position = UDim2.new(if i == 1 then 0 else 0.5, if i == 1 then 0 else 8, 0, 134), Parent = body }, function()
				answer(i)
			end)
		end
		task.delay(q.seconds, function()
			answer(0)
		end)
	end
	holder.Destroying:Connect(function()
		over = true
	end)
	show(first)
end
-- LAYANAN MAHASISWA ----------------------------------------------------------------------------
local queue: { [string]: any } = {}
local leaving: { any } = {}
M.Queue = queue
local function slotCF(plot: number, slot: number): CFrame
	return W.Plots[plot] * CFrame.new(W.Slots[slot] + Vector3.new(0, 2.1, 0))
end
local function drop(v: any)
	if v.bb then
		v.bb:Destroy()
	end
	if v.part then
		v.part:Destroy()
	end
end
local function addOrder(plot: number, o: any)
	local mine = State.data and State.data.plot == plot
	local def = A.Orders[o.k]
	local v: any = { o = o, plot = plot, mine = mine }
	v.rig = Rigs.new(o.c, nil, slotCF(plot, o.slot), folder, "jalan")
	local bb = U.new("BillboardGui", { Size = UDim2.fromScale(3.4, 3.8), StudsOffsetWorldSpace = Vector3.new(0, 3.3, 0), MaxDistance = 95, LightInfluence = 0, Adornee = v.rig.head, Parent = U.World })
	local f = U.frame({ Size = UDim2.fromScale(0.86, 0.78), Position = UDim2.fromScale(0.5, 0), AnchorPoint = Vector2.new(0.5, 0), Parent = bb }, { U.new("UICorner", { CornerRadius = UDim.new(0.3, 0) }), U.stroke(3) })
	U.text(def.icon, 30, { Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, Parent = f })
	local _, fill = U.bar({ Size = UDim2.fromScale(0.86, 0.13), Position = UDim2.fromScale(0.07, 0.85), Parent = bb }, C.green)
	v.bb, v.box, v.fill = bb, f, fill
	if mine then
		v.part, v.prompt = prompt(W.Plots[plot] * CFrame.new(W.Slots[o.slot] + Vector3.new(0, 3, 0)), L.t("Layani", "Serve"), L.pick(def.name), 0, function()
			local ok, why = Net.fn("Serve"):InvokeServer(o.id)
			if not ok and why ~= "cepat" then
				M.why(why)
			end
		end)
		Audio.play("rajin")
	end
	queue[o.id] = v
end
local function leave(v: any, happy: boolean)
	drop(v)
	queue[v.o.id] = nil
	v.t1 = now()
	Rigs.anim(v.rig, if happy then "lari" else "jalan")
	table.insert(leaving, v)
end
local function onQueue(plot: number, list: { any })
	local seen: { [string]: boolean } = {}
	local shown = Campus.Plots[plot] and Campus.Plots[plot].near
	for _, o in list do
		seen[o.id] = true
		if not queue[o.id] and shown then
			addOrder(plot, o)
		end
	end
	for id, v in queue do
		if v.plot == plot and not seen[id] then
			leave(v, v.served == true)
		end
	end
end
function M.served(plot: number, o: any, pay: number, userId: number, streak: number)
	local v = queue[o.id]
	if v then
		v.served = true
	end
	local at = slotCF(plot, o.slot).Position
	if State.data and plot == State.data.plot then
		if userId == me.UserId then
			Audio.play("uang", math.min(10, streak))
			Fx.coins(6, Fx.screen(at))
			Fx.float(at + Vector3.new(0, 4, 0), "+" .. L.rp(pay) .. (if streak >= 3 then "  🔥" .. streak else ""), C.green, 30)
			Fx.burst(at + Vector3.new(0, 2, 0), "FFD23F", 14, 14, 0.8)
		else
			Fx.float(at + Vector3.new(0, 4, 0), "+" .. L.rp(pay), C.teal, 20)
		end
	end
end
-- arah berikutnya dalam layanan: ambil barang untuk yang paling lama menunggu, lalu antarkan
function M.serveGuide(): Vector3?
	local d = State.data
	local best: any = nil
	for _, v in queue do
		if v.mine and (not d.carry or v.o.k == d.carry) and (not best or v.o.t0 < best.o.t0) then
			best = v
		end
	end
	if not best then
		return nil
	end
	return if d.carry then slotCF(d.plot, best.o.slot).Position else (W.Plots[d.plot] * CFrame.new(W.Stations[best.o.k])).Position
end
local stations: { [string]: Part } = {}
local function buildStations()
	local d = State.data
	local cf = W.Plots[d.plot]
	for _, k in A.OrderList do
		local o = A.Orders[k]
		if not stations[k] and d.campusLevel >= o.level then
			stations[k] = prompt(cf * CFrame.new(W.Stations[k] + Vector3.new(0, 3.5, 1.5)), L.t("Ambil", "Take"), o.icon .. " " .. L.pick(o.name), o.hold, function()
				local ok, why = Net.fn("Fetch"):InvokeServer(k)
				if ok then
					Audio.play("benar")
				else
					M.why(why)
				end
			end)
		end
	end
	if not stations.riset then
		stations.riset = prompt(cf * CFrame.new(W.Research + Vector3.new(0, 3.5, 1.5)), L.t("Buka", "Open"), L.t("🔬 Meja Riset", "🔬 Research Desk"), 0, function()
			State.fire("open", "riset")
		end)
		stations.kerja = prompt(cf * CFrame.new(W.JobBoard + Vector3.new(0, 3, 1)), L.t("Buka", "Open"), L.t("📌 Papan Lowongan", "📌 Job Board"), 0, function()
			State.fire("open", "kegiatan")
		end)
	end
end
-- PENGABDIAN -----------------------------------------------------------------------------------------
local village: any = nil
M.Community = 0
local function clearVillage()
	if village then
		for _, s in village.spots do
			s.part:Destroy()
			s.model:Destroy()
			s.pin:Destroy()
		end
		village = nil
	end
end
function M.startVillage()
	if os.clock() < M.VillageCd then
		M.why("jeda")
		return
	end
	U.close()
	M.go(W.Village * CFrame.new(-44, 4, 0) * CFrame.Angles(0, -math.pi / 2, 0))
	task.wait(0.5)
	local ok, r = Net.fn("Village"):InvokeServer("mulai")
	if not ok then
		M.why(r)
		return
	end
	clearVillage()
	village = { endAt = r.endAt, spots = {}, done = 0 }
	Audio.play("bel")
	Fx.banner(L.t("PENGABDIAN DIMULAI!", "COMMUNITY SERVICE!"), L.t("Selesaikan 8 tugas di Desa Binaan", "Finish 8 tasks around the village"), C.green, 2.4)
	for key in r.spots do
		local i = tonumber(key) :: number
		local sp = A.Village.spots[i]
		local kind = A.Village.kinds[sp[3]]
		local cf = W.Village * CFrame.new(sp[1], 0, sp[2])
		local s: any = {}
		s.model = Props.model(kind.model, cf, { scale = 1.25 })
		s.model.Parent = folder
		s.pos = cf.Position
		s.pin = U.pin(Vector2.new(46, 46), function()
			return cf.Position + Vector3.new(0, 7.5, 0)
		end)
		local f = U.frame({ Size = UDim2.fromScale(1, 1), Parent = s.pin }, { U.corner(23), U.stroke(3, C.green) })
		U.text(kind.icon, 26, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Parent = f })
		s.part = prompt(cf * CFrame.new(0, 2.5, 0), L.pick(kind.name), kind.icon, kind.hold, function()
			local good, res = Net.fn("Village"):InvokeServer("kerja", i)
			if good and village then
				village.done = res.done
				M.Community = res.community
				Audio.play("kombo", res.done)
				Fx.burst(cf.Position + Vector3.new(0, 3, 0), "4CC45E", 24, 18, 1.1)
				Fx.float(cf.Position + Vector3.new(0, 5, 0), res.done .. "/8", C.green, 34)
				if sp[3] == "tanam" then
					local tree = Props.model("pohon", cf, { scale = 0.6 })
					tree.Parent = folder
					task.delay(60, function()
						tree:Destroy()
					end)
				end
				s.part:Destroy()
				s.model:Destroy()
				s.pin:Destroy()
				village.spots[i] = nil
			elseif not good then
				M.why(res)
			end
		end)
		village.spots[i] = s
	end
end
function M.villageEnd(ok: boolean, cash: number)
	clearVillage()
	M.VillageCd = os.clock() + A.Village.cooldown
	if ok then
		Audio.play("wisuda")
		Fx.confetti(70)
		Fx.coins(14, workspace.CurrentCamera.ViewportSize / 2)
		Fx.banner(L.t("DESA BERTERIMA KASIH!", "THE VILLAGE THANKS YOU!"), "+" .. L.rp(cash), C.green, 2.8)
	else
		U.toast(L.t("Waktu habis. Coba lagi nanti!", "Time's up. Try again later!"), C.orange)
	end
end
-- KERJA SAMPINGAN -------------------------------------------------------------------------------------
local courier: any = nil
local function seminar(t0: number)
	local _, body = U.modal("🎤 " .. L.t("Narasumber Seminar", "Seminar Speaker"), C.blue, 500, 260)
	local bar = U.frame({ Size = UDim2.new(1, 0, 0, 54), Position = UDim2.fromOffset(0, 34), BackgroundColor3 = C.paper2, Parent = body }, { U.corner(14), U.stroke(3) })
	U.frame({ Size = UDim2.fromScale(A.Seminar.zone * 2, 1), Position = UDim2.fromScale(0.5, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.green, Parent = bar }, { U.corner(10) })
	local mark = U.frame({ Size = UDim2.new(0, 12, 1, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = C.red, Parent = bar }, { U.corner(6), U.stroke(2) })
	local info = U.text(L.t("Tekan saat penanda di area hijau", "Tap while the marker is in the green"), 17, { Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Center, Parent = body })
	local hits, busy = 0, false
	U.button("🎤 " .. L.t("BICARA!", "SPEAK!"), 28, C.orange, { Size = UDim2.new(1, 0, 0, 78), Position = UDim2.new(0, 0, 1, -82), Parent = body }, function()
		if busy or now() < t0 then
			return
		end
		busy = true
		local ok, r = Net.fn("Job"):InvokeServer("tekan", now())
		if ok then
			hits += if r.hit then 1 else 0
			Audio.play(if r.hit then "benar" else "salah", hits)
			info.Text = r.i .. "/" .. A.Seminar.taps .. "  ·  " .. string.rep("👏", hits)
			U.pop(bar, if r.hit then 1.06 else 0.95)
		end
		task.wait(0.27)
		busy = false
	end)
	local con: RBXScriptConnection
	con = RunService.RenderStepped:Connect(function()
		if not mark.Parent then
			con:Disconnect()
			return
		end
		mark.Position = UDim2.fromScale(math.abs((math.max(0, now() - t0) / A.Seminar.period) % 2 - 1), 0.5)
	end)
end
function M.startJob(id: string)
	if os.clock() < (M.JobCd[id] or 0) then
		M.why("jeda")
		return
	end
	local ok, r = Net.fn("Job"):InvokeServer("mulai", id)
	if not ok then
		M.why(r)
		return
	end
	U.close()
	if id == "privat" then
		M.quiz("✏️ " .. L.t("Les Privat", "Private Tutor"), C.blue, r.next, function() end)
	elseif id == "seminar" then
		seminar(r.t0)
	else
		courier = { list = r.list, i = 1, endAt = r.endAt, busy = false }
		Audio.play("bel")
		M.home()
		Fx.banner("🛵 " .. L.t("ANTAR 5 PAKET!", "DELIVER 5 PARCELS!"), L.t("Ikuti panah ke gerbang kampus", "Follow the arrow to each campus gate"), C.blue, 2.2)
	end
end
function M.jobEnd(id: string, units: number, cash: number)
	courier = nil
	for _, j in A.Jobs do
		if j.id == id then
			M.JobCd[id] = os.clock() + j.cooldown
			U.toast(j.icon .. " " .. (if units > 0 then L.t("Honor kerja: +", "Paid: +") .. L.rp(cash) else L.t("Belum berhasil, coba lagi nanti", "No luck, try again later")), if units > 0 then C.green else C.orange)
		end
	end
	if units > 0 then
		Audio.play("level")
		Fx.confetti(30)
		Fx.coins(10, workspace.CurrentCamera.ViewportSize / 2)
	end
	if id == "seminar" and U.Open then
		U.close()
	end
end
-- Petunjuk aktif untuk panah: teks dan titik tujuan
function M.guide(): (string?, Vector3?)
	local char = me.Character
	local root = char and char.PrimaryPart
	if courier then
		local left = math.max(0, courier.endAt - now())
		return "🛵 " .. courier.i .. "/5  ·  " .. L.time(left), (W.Plots[courier.list[courier.i]] * CFrame.new(W.Drop)).Position
	elseif village and root then
		local best, bd = nil :: Vector3?, 1e9
		for _, s in village.spots do
			local d = (s.pos - root.Position).Magnitude
			if d < bd then
				best, bd = s.pos, d
			end
		end
		return "🤲 " .. village.done .. "/8  ·  " .. L.time(math.max(0, village.endAt - now())), best
	end
	return nil, nil
end
function M.busy(): boolean
	return courier ~= nil or village ~= nil
end
function M.init()
	Net.ev("Layanan").OnClientEvent:Connect(function(plot: number, list: any)
		M.Raw = M.Raw or {}
		M.Raw[plot] = list
		onQueue(plot, list)
	end)
	State.on("data", buildStations)
	State.on("settings", function()
		for k, p in stations do
			p:Destroy()
			stations[k] = nil
		end
		if State.data then
			buildStations()
		end
	end)
	-- kampus tetangga yang baru didekati ikut menampilkan antreannya
	State.on("near", function(plot: number)
		onQueue(plot, if Campus.Plots[plot].near and M.Raw then M.Raw[plot] or {} else {})
	end)
	State.onPose(function(t)
		local n = now()
		for _, v in queue do
			local a = math.clamp((n - v.o.t0) / 2.4, 0, 1)
			local goal = slotCF(v.plot, v.o.slot)
			v.rig.root = goal * CFrame.new(0, 0, (1 - a) * 15)
			if a >= 1 and v.rig.anim == "jalan" then
				Rigs.anim(v.rig, "berdiri")
			end
			Rigs.pose(v.rig, t)
		end
		for i = #leaving, 1, -1 do
			local v = leaving[i]
			local a = (n - v.t1) / 2
			if a >= 1 then
				Rigs.destroy(v.rig)
				table.remove(leaving, i)
			else
				v.rig.root = slotCF(v.plot, v.o.slot) * CFrame.new(0, 0, a * 17) * CFrame.Angles(0, math.pi, 0)
				Rigs.pose(v.rig, t)
			end
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.12 then
			return
		end
		acc = 0
		local d = State.data
		if not d then
			return
		end
		local show = not (State.inClass or State.building or State.cutscene or State.photo or U.Open ~= nil)
		PPS.Enabled = show
		for _, v in queue do
			local left = math.clamp((v.o.exp - now()) / A.OrderPatience, 0, 1)
			v.fill.Size = UDim2.fromScale(left, 1)
			v.fill.BackgroundColor3 = if left > 0.5 then C.green elseif left > 0.25 then C.orange else C.red
			v.bb.Enabled = not (State.inClass or State.building)
			local match = v.mine and d.carry == v.o.k
			v.box.BackgroundColor3 = if match then C.yellow else C.paper
			if v.prompt then
				v.prompt.Enabled = d.carry ~= nil
			end
		end
		local char = me.Character
		local root = char and char.PrimaryPart
		if courier and root and not courier.busy then
			local at = (W.Plots[courier.list[courier.i]] * CFrame.new(W.Drop)).Position
			local q = root.Position - at
			if Vector3.new(q.X, 0, q.Z).Magnitude < 12 then
				local c = courier
				c.busy = true
				task.spawn(function()
					local ok, pay = Net.fn("Job"):InvokeServer("antar")
					if ok then
						c.i += 1
						Audio.play("kombo", c.i * 2)
						Fx.throw("paket", root.Position + Vector3.new(0, 2, 0), at, function() end)
						Fx.float(at + Vector3.new(0, 5, 0), "+" .. L.rp(pay), C.green, 32)
						if c.i > #c.list and courier == c then
							courier = nil
						end
					end
					task.wait(0.3)
					c.busy = false
				end)
			end
		end
	end)
end
M.Raw = nil :: any
return M
