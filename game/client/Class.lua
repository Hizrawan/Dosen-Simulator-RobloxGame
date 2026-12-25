--!strict
-- Kelas: kamera, ikon kejadian, ketukan, kombo, dan hasil.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ev = require(Shared.Config.Events)
local E = require(Shared.Config.Economy)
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
local info: any = nil
local live: { [number]: any } = {}
local combo = 0
M.CooldownUntil = 0
local ui: any = nil
local savedCam: CFrame? = nil
local camGoal: CFrame? = nil
local camFov = 74
local camNow: CFrame? = nil
local function now(): number
	return workspace:GetServerTimeNow()
end
local function plotCF(): CFrame
	return W.Plots[info.plot]
end
local function setCamera()
	local cam = workspace.CurrentCamera
	local asp = cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y)
	-- kamera berdiri tepat di depan papan tulis, di atas kepala dosen; dikunci tiap frame
	camGoal = plotCF() * CFrame.lookAt(Vector3.new(0, if asp < 1 then 21 else 14.5, -29.2), Vector3.new(0, 0, if asp < 1 then -11 else -11.5))
	camFov = if asp < 1 then 96 elseif asp < 1.5 then 84 else 74
end
-- tag nama dosen disembunyikan selama kelas agar tidak menutupi mahasiswa
local function hideTags(all: boolean)
	for _, p in Players:GetPlayers() do
		local on = all or p == Players.LocalPlayer -- tag sendiri tidak pernah menutupi layar
		local h = p.Character and p.Character:FindFirstChild("Head")
		local t = h and h:FindFirstChild("DSTag") :: BillboardGui?
		if t then
			t.Enabled = not on
		end
	end
end
local function teacherPos(): Vector3
	local char = Players.LocalPlayer.Character
	local h = char and char:FindFirstChild("Head") :: BasePart?
	return if h then h.Position else (plotCF() * CFrame.new(0, 5, -26)).Position
end
local function targetPart(e: any, i: number): BasePart?
	if e.kind == "proyektor" then
		return e.anchor
	end
	local r = Campus.rig(info.plot, e.targets[i])
	return if r then r.head else nil
end
local tap: any
local function icon(e: any, i: number, delayShow: number?)
	local def = Ev.Types[e.kind]
	local part = targetPart(e, i)
	if not part then
		return
	end
	local lift = Vector3.new(0, if e.kind == "proyektor" then 0 else 2, 0)
	local bb = U.pin(Vector2.new(74, 74), function()
		return part.Position + lift
	end)
	bb:SetAttribute("Off", delayShow ~= nil)
	local b = U.new("TextButton", { Size = UDim2.fromOffset(62, 62), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = U.C.white, Text = def.icon, TextSize = 38, Font = U.Font, Parent = bb }, { U.corner(31) })
	local ring = U.stroke(6, Props.color(def.color))
	ring.Parent = b
	U.pop(b, 0.2)
	b.MouseButton1Down:Connect(function()
		tap(e, i)
	end)
	table.insert(e.guis, { bb = bb, ring = ring, button = b, i = i })
	if delayShow then
		task.delay(delayShow, function()
			if live[e.id] == e and bb.Parent then
				bb:SetAttribute("Off", nil)
				U.pop(b, 0.2)
			end
		end)
	end
end
local card: Frame? = nil
local function showQuestion(e: any)
	if card then
		return
	end
	local q = e.extra
	local c = U.frame({ Size = UDim2.fromOffset(360, 138), Position = UDim2.new(0.5, 0, 1, -72), AnchorPoint = Vector2.new(0.5, 1), ZIndex = 20, Parent = U.Gui }, { U.corner(18), U.stroke(4) })
	card = c
	e.card = c
	U.text("✋ " .. L.pick(q.q), 21, { Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 6), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = false, Parent = c })
	for k = 1, 2 do
		U.button(q.a[k], 50, U.C.paper2, { Size = UDim2.new(0.5, -18, 0, 82), Position = UDim2.new((k - 1) * 0.5, 12 - (k - 1) * 6, 0, 46), Parent = c }, function()
			if e.tapped then
				return
			end
			e.tapped = true
			Net.fn("ResolveEvent"):InvokeServer(e.id, k)
		end)
	end
	U.pop(c, 0.7)
end
local function nextQuestion()
	if card then
		return
	end
	local best: any = nil
	for _, e in live do
		if e.kind == "tanya" and (not best or e.at < best.at) then
			best = e
		end
	end
	if best then
		showQuestion(best)
	end
end
tap = function(e: any, i: number)
	if not live[e.id] or e.done then
		return
	end
	if e.kind == "tanya" then
		return
	end
	if e.hits[i] and e.kind == "ngobrol" then
		return
	end
	e.hits[i] = true
	e.count += 1
	Audio.play("klik", e.count)
	local part = targetPart(e, i)
	local pos = if part then part.Position else teacherPos()
	-- kirim langsung agar waktu ketukan akurat; efek menyusul
	task.spawn(function()
		Net.fn("ResolveEvent"):InvokeServer(e.id, i)
	end)
	if e.kind == "tidur" then
		Fx.throw("penghapus", teacherPos(), pos, function()
			Fx.dust(pos)
		end)
	elseif e.kind == "hp" then
		Fx.throw("hp", pos, teacherPos() + Vector3.new(3, -2, 0), function() end)
	else
		Fx.burst(pos, Ev.Types[e.kind].color, 10, 9, 0.6)
	end
	for _, g in e.guis do
		if g.i == i or e.kind == "proyektor" or e.kind == "robot" then
			U.pop(g.button, 0.75)
			if e.kind == "ngobrol" then
				g.button.BackgroundColor3 = U.C.green
				g.button.Text = "🤫"
			end
		end
	end
end
local function hideRig(r: any, on: boolean)
	for _, p in r.parts do
		p.LocalTransparencyModifier = if on then 1 else 0
	end
end
local function spawnEvent(e: any)
	e.guis, e.hits, e.count, e.props = {}, {}, 0, {}
	live[e.id] = e
	local def = Ev.Types[e.kind]
	if e.kind == "proyektor" then
		local a = Instance.new("Part")
		a.Anchored, a.CanCollide, a.CanQuery, a.Material = true, false, false, Enum.Material.Neon
		a.Color = Color3.fromHex("2F7DEB")
		a.Size = Vector3.new(2.6, 1.4, 2.2)
		a.CFrame = plotCF() * CFrame.new(0, 9.4, -14)
		a.Parent = Fx.Folder
		e.anchor = a
		table.insert(e.props, a)
		icon(e, 1)
	elseif e.kind == "titip" then
		local r = Campus.rig(info.plot, e.targets[1])
		if r then
			hideRig(r, true)
			e.rig = r
			local m = Props.model("boneka_kardus", r.home * CFrame.new(0, -0.8, 0), {})
			m.Parent = Fx.Folder
			table.insert(e.props, m)
		end
		icon(e, 1, e.extra.reveal)
	else
		for i, id in e.targets do
			local r = Campus.rig(info.plot, id)
			if r then
				r.stop = nil
				Rigs.anim(r, def.anim)
				if e.kind == "tabung" then
					local m = Props.model("tabung_kimia", r.root * CFrame.new(0, 0.2, -1.8), {})
					m.Parent = Fx.Folder
					table.insert(e.props, m)
				elseif e.kind == "robot" then
					local m = Props.model("robot_nakal", r.root * CFrame.new(1.9, -2.2, -0.4), {})
					m.Parent = Fx.Folder
					table.insert(e.props, m)
				elseif e.kind == "hp" then
					local m = Props.model("hp", r.root * CFrame.new(0, 0, -1.4) * CFrame.Angles(0.5, 0, 0), {})
					m.Parent = Fx.Folder
					table.insert(e.props, m)
				elseif e.kind == "ide" then
					local m = Props.model("lampu_ide", r.root * CFrame.new(0, 3.2, 0), {})
					m.Parent = Fx.Folder
					table.insert(e.props, m)
					Audio.play("kombo", 3)
				end
			end
			icon(e, i)
		end
		if e.kind == "tanya" then
			nextQuestion()
		end
	end
	if ui then
		ui.hint.Text = def.icon .. " " .. L.pick(def.hint)
	end
	State.fire("classSpawn", e)
end
local function cleanup(e: any)
	for _, g in e.guis do
		g.bb:Destroy()
	end
	for _, p in e.props do
		p:Destroy()
	end
	if e.card then
		e.card:Destroy()
		if card == e.card then
			card = nil
		end
	end
	if e.rig then
		hideRig(e.rig, false)
	end
	live[e.id] = nil
	nextQuestion()
end
local function setCombo(n: number)
	local up = n > combo
	combo = n
	if not ui then
		return
	end
	local mult = 1
	for _, k in Ev.Combo do
		if n >= k[1] then
			mult = k[2]
			break
		end
	end
	ui.combo.Text = if n > 1 then L.t("KOMBO ", "COMBO ") .. n .. (if mult > 1 then "  ×" .. (if L.en then tostring(mult) else (string.gsub(tostring(mult), "%.", ","))) else "") else ""
	ui.combo.TextColor3 = if mult >= 3 then U.C.pink elseif mult >= 2 then U.C.orange elseif mult > 1 then U.C.yellow else U.C.white
	if up then
		U.pop(ui.combo, 1 + math.min(0.6, n * 0.06))
		if n == 5 or n == 10 or n == 15 then
			Audio.play("kombo", n // 5 * 2)
			Fx.confetti(n * 2, UDim2.fromScale(0.5, 0.75))
		end
	end
end
local function resolve(id: number, ok: boolean, gained: number, c: number)
	local e = live[id]
	setCombo(c)
	if not e then
		return
	end
	e.done = true
	local part = targetPart(e, 1)
	local pos = if part then part.Position else teacherPos()
	for _, t in e.targets do
		local r = Campus.rig(info.plot, t)
		if r then
			r.stop = nil
			if ok then
				Rigs.anim(r, if e.kind == "tidur" or e.kind == "nyontek" then "kaget" else "sorak", 0.8)
			else
				Rigs.wake(r)
			end
		end
	end
	cleanup(e)
	if ok then
		Audio.play("benar", math.min(12, c))
		Fx.float(pos, "+" .. gained, if c >= 10 then U.C.pink elseif c >= 5 then U.C.orange else U.C.yellow, 28 + math.min(18, c))
		Fx.burst(pos, Ev.Types[e.kind].color, 14, 14, 0.8)
		if UIS.TouchEnabled then
			pcall(function()
				game:GetService("HapticService"):SetMotor(Enum.UserInputType.Gamepad1, Enum.VibrationMotor.Small, 0.3)
			end)
		end
	else
		Audio.play("salah")
		Fx.float(pos, if e.kind == "tabung" then "💥" else "✗", U.C.red, 34)
		if e.kind == "tabung" then
			for k = 1, 4 do
				Fx.burst(pos, ({ "FF4FA3", "FFD23F", "4CC45E", "2F7DEB" })[k], 12, 26, 1.4)
			end
		end
	end
end
local function finish(r: any)
	for _, e in live do
		cleanup(e)
	end
	if not info then
		return
	end
	local plot = info.plot
	if r.cooldown > 0 then
		M.CooldownUntil = os.clock() + r.cooldown
	end
	if State.classMoving then
		Campus.setMoving(plot, false)
		State.classMoving = false
	end
	Campus.cheer(plot, 2)
	if ui then
		ui.root:Destroy()
		ui = nil
	end
	local C = ({ U.C.blue, U.C.purple, U.C.orange })[r.star]
	local f = U.frame({ Size = UDim2.fromOffset(380, 226), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 40, Parent = U.Gui }, { U.corner(24), U.stroke(5) })
	U.frame({ Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = C, Parent = f }, { U.corner(20) })
	U.text(if r.star == 3 then L.t("KELAS HIDUP!", "CLASS ON FIRE!") elseif r.star == 2 then L.t("Kelas seru!", "Good class!") else L.t("Kelas selesai", "Class done"), 30, { Size = UDim2.new(1, 0, 0, 56), TextColor3 = U.C.white, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 41, Parent = f })
	U.pop(f, 0.4)
	for i = 1, 3 do
		local s = U.text(if i <= r.star then "⭐" else "☆", 58, { Size = UDim2.fromOffset(70, 70), Position = UDim2.new(0.5, (i - 2) * 82 - 35, 0, 62), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, Parent = f })
		task.delay(0.25 * i, function()
			s.TextTransparency = 0
			U.pop(s, 2)
			if i <= r.star then
				Audio.play("kombo", i * 4)
			end
		end)
	end
	local st = E.Stars[r.star]
	U.text(string.format("%d/%d  ·  %s %d  ·  +%d XP", r.success, r.total, L.t("kombo", "combo"), r.best, r.points + 20 * r.star), 18, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 136), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = U.C.mute, Parent = f })
	U.text(L.t("Pemasukan ×", "Income ×") .. (if L.en then tostring(st.income) else (string.gsub(tostring(st.income), "%.", ","))) .. L.t(" selama 75 detik!", " for 75 seconds!"), 22, { Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 162), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = U.C.green, Parent = f })
	U.text("+" .. L.rp(r.cash), 20, { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 192), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = U.C.orange, Parent = f })
	Audio.play(if r.star == 3 then "level" else "wisuda")
	if r.star == 3 then
		Fx.confetti(70)
	end
	local c = workspace.CurrentCamera.ViewportSize
	Fx.coins(6 + r.star * 5, Vector2.new(c.X / 2, c.Y * 0.5))
	task.wait(2.6)
	hideTags(false)
	local cam = workspace.CurrentCamera
	if savedCam then
		camGoal = nil
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
	end
	local home = plotCF()
	info = nil
	State.inClass = false
	State.classPlot = 0
	-- kamera kembali dari sisi mahasiswa supaya tidak terjepit papan tulis
	local ch = Players.LocalPlayer.Character
	local hd = ch and ch:FindFirstChild("Head") :: BasePart?
	if hd then
		local at = hd.Position
		workspace.CurrentCamera.CFrame = CFrame.lookAt(at + home:VectorToWorldSpace(Vector3.new(0, 6, 13)), at)
	end
	State.fire("class")
	U.tween(f, 0.25, { Position = UDim2.fromScale(0.5, -0.5) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.wait(0.3)
	f:Destroy()
	State.fire("classEnd", r)
end
local function start(i: any)
	U.close()
	info = i
	live = {}
	combo = 0
	card = nil
	State.inClass = true
	State.classPlot = i.plot
	savedCam = workspace.CurrentCamera.CFrame
	State.fire("class")
	setCamera()
	hideTags(true)
	Audio.play("bel")
	local sub: any = nil
	for _, s in Ev.Subjects do
		if s.id == i.subject then
			sub = s
		end
	end
	Fx.banner(sub.icon .. " " .. L.pick(sub.name), if i.mini then L.t("Ketuk mahasiswa yang bermasalah!", "Tap the troublemakers!") else L.pick(sub.rule), Props.color(sub.color), 1.5)
	if sub.moving then
		State.classMoving = true
		Campus.setMoving(i.plot, true)
	end
	local rootf = U.frame({ Size = UDim2.fromOffset(380, 92), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Parent = U.Gui })
	local bar, fill = U.bar({ Size = UDim2.new(1, -84, 0, 22), Position = UDim2.fromOffset(74, 12), Parent = rootf }, U.C.green)
	local time_ = U.text("", 28, { Size = UDim2.fromOffset(66, 46), BackgroundTransparency = 0, BackgroundColor3 = U.C.paper, TextXAlignment = Enum.TextXAlignment.Center, Parent = rootf })
	U.corner(14).Parent = time_
	U.stroke(3).Parent = time_
	local cb = U.text("", 32, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 46), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = U.C.white, Parent = rootf })
	U.new("UIStroke", { Thickness = 3, Color = U.C.ink, Parent = cb })
	local hint = U.text("", 18, { Size = UDim2.fromOffset(260, 34), Position = UDim2.new(0.5, 0, 1, -12), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 0.1, BackgroundColor3 = U.C.ink, TextColor3 = U.C.white, TextXAlignment = Enum.TextXAlignment.Center, Parent = rootf })
	hint.Parent = U.Gui
	U.corner(12).Parent = hint
	ui = { root = rootf, fill = fill, time = time_, combo = cb, hint = hint, bar = bar }
	rootf.Destroying:Connect(function()
		hint:Destroy()
	end)
end
-- Mencari kejadian/mahasiswa terdekat dari titik layar
local function tapScreen(pos: Vector2, onlyEvents: boolean)
	local cam = workspace.CurrentCamera
	local best, bestD, bi: any = nil, if onlyEvents then 1e9 else 62, 1
	for _, e in live do
		if e.kind ~= "tanya" then
			for i = 1, #e.targets do
				local part = targetPart(e, i)
				if part and not (e.kind == "ngobrol" and e.hits[i]) then
					local v, on = cam:WorldToViewportPoint(part.Position)
					local d = (Vector2.new(v.X, v.Y) - pos).Magnitude
					if on and d < bestD then
						best, bestD, bi = e, d, i
					end
				end
			end
		end
	end
	if best then
		tap(best, bi)
		return
	end
	if onlyEvents then
		return
	end
	for _, r in Campus.Plots[info.plot].rigs do
		local v, on = cam:WorldToViewportPoint(r.head.Position)
		if on and (Vector2.new(v.X, v.Y) - pos).Magnitude < 40 then
			for _, e in live do
				if e.kind == "tanya" and table.find(e.targets, (r :: any).id) then
					return
				end
			end
			if combo > 0 then
				Audio.play("salah")
				Fx.float(r.head.Position, L.t("Dia tidak salah!", "They did nothing!"), U.C.red, 22)
				Net.fn("ResolveEvent"):InvokeServer(0)
			end
			return
		end
	end
end
function M.request()
	local ok, why = Net.fn("StartClass"):InvokeServer()
	if not ok then
		local msg = ({ jeda = L.t("Istirahat dulu sebentar", "Take a short break first"), kosong = L.t("Rekrut mahasiswa dulu!", "Recruit a student first!"), jauh = L.t("Kembali ke kampusmu dulu", "Head back to your campus"), aktif = L.t("Kelas sedang berjalan", "A class is running"), sibuk = L.t("Selesaikan kegiatanmu dulu", "Finish your activity first") } :: any)[why]
		U.toast(msg or L.t("Belum bisa mulai", "Can't start yet"), U.C.red)
		Audio.play("salah")
	end
	return ok
end
function M.init()
	Net.ev("Class").OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any, e: any)
		if kind == "start" then
			start(a)
		elseif not info then
			return
		elseif kind == "spawn" then
			spawnEvent(a)
		elseif kind == "resolve" then
			resolve(a, b, c, d)
		elseif kind == "combo" then
			setCombo(a)
		elseif kind == "progress" then
			-- ketukan rekan dosen tamu ikut terlihat
			local ev = live[a]
			if ev and ev.kind == "ngobrol" and c then
				ev.hits[c] = true
				for _, g in ev.guis do
					if g.i == c then
						g.button.BackgroundColor3 = U.C.green
						g.button.Text = "🤫"
					end
				end
			end
		elseif kind == "end" then
			finish(a)
		end
	end)
	UIS.InputBegan:Connect(function(input, processed)
		if not info or not State.inClass then
			return
		end
		if input.KeyCode == Enum.KeyCode.E then
			tapScreen(UIS:GetMouseLocation(), true)
		elseif not processed and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			local inset = GuiService:GetGuiInset()
			tapScreen(Vector2.new(input.Position.X, input.Position.Y) + inset, false)
		end
	end)
	RunService:BindToRenderStep("DosenSimKelas", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		if camGoal then
			local cam = workspace.CurrentCamera
			cam.CameraType = Enum.CameraType.Scriptable
			hideTags(true)
			local a = 1 - math.exp(-7 * dt)
			camNow = (camNow or cam.CFrame):Lerp(camGoal, a)
			cam.CFrame = camNow :: CFrame
			cam.FieldOfView += (camFov - cam.FieldOfView) * a
		else
			camNow = nil
			hideTags(false)
		end
	end)
	RunService.PreRender:Connect(function()
		if not info or not ui then
			return
		end
		local t = now()
		local left = math.clamp(info.endAt - t, 0, info.endAt - info.startAt)
		ui.fill.Size = UDim2.fromScale(left / (info.endAt - info.startAt), 1)
		ui.fill.BackgroundColor3 = if left < 8 then U.C.red elseif left < 20 then U.C.orange else U.C.green
		ui.time.Text = tostring(math.ceil(left))
		for _, e in live do
			local a = math.clamp(1 - (t - e.at) / e.window, 0, 1)
			for _, g in e.guis do
				if e.kind == "nyontek" then
					local peek = (t - e.at) % Ev.PeekPeriod < Ev.PeekPeriod / 2
					g.button.Text = if peek then "👀" else "😇"
					g.ring.Color = if peek then U.C.red else U.C.gray
					g.ring.Thickness = if peek then 8 else 3
				else
					g.ring.Thickness = 2 + a * 6
					if a < 0.35 then
						g.ring.Color = if math.floor(t * 8) % 2 == 0 then U.C.red else U.C.white
					end
				end
			end
		end
	end)
end
return M
