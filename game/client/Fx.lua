--!strict
-- VFX: koin terbang, confetti, debu, lemparan, stempel akreditasi, parade.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Props = require(Shared.Props)
local W = require(Shared.Config.World)
local S = require(Shared.Config.Students)
local L = require(Shared.Lang)
local U = require(script.Parent.UI)
local Audio = require(script.Parent.Audio)
local State = require(script.Parent.State)
local Rigs = require(script.Parent.Rigs)
local M = {}
local folder = Instance.new("Folder")
folder.Name = "DosenSimFx"
folder.Parent = workspace
M.Folder = folder
M.CashTarget = nil :: GuiObject?
local COLORS = { "F0483E", "FFD23F", "4CC45E", "2F7DEB", "8E5BEF", "FF7EB6" }
local function lite(): boolean
	return State.data ~= nil and State.data.settings.lite
end
-- Confetti 2D di layar
function M.confetti(n: number, origin: UDim2?)
	n = if lite() then n // 3 else n
	for _ = 1, n do
		local f = U.new("Frame", { Size = UDim2.fromOffset(math.random(7, 13), math.random(10, 18)), Position = origin or UDim2.fromScale(math.random(), -0.05), BackgroundColor3 = Props.color(COLORS[math.random(#COLORS)]), Rotation = math.random(0, 360), ZIndex = 60, Parent = U.Gui })
		local p = f.Position
		local t = 1.4 + math.random() * 1.4
		if origin then
			local a, d = math.random() * math.pi * 2, 80 + math.random() * 260
			U.tween(f, 0.5, { Position = p + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d - 60) })
			task.delay(0.5, function()
				U.tween(f, t, { Position = f.Position + UDim2.fromOffset(math.random(-60, 60), 500), Rotation = math.random(-700, 700), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
		else
			U.tween(f, t, { Position = p + UDim2.new(0, math.random(-80, 80), 1.2, 0), Rotation = math.random(-700, 700) }, Enum.EasingStyle.Linear)
		end
		Debris:AddItem(f, t + 0.6)
	end
end
-- Koin 2D terbang menuju penghitung uang
function M.coins(n: number, from: Vector2)
	local target = M.CashTarget
	if not target then
		return
	end
	local inset = U.Gui.AbsolutePosition
	for i = 1, if lite() then math.min(n, 5) else n do
		task.delay(i * 0.03, function()
			local c = U.new("TextLabel", { Text = "Rp", TextSize = 13, Font = U.Font, TextColor3 = Color3.fromHex("9A6400"), BackgroundColor3 = U.C.yellow, Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(from.X - inset.X, from.Y - inset.Y), ZIndex = 61, Parent = U.Gui }, { U.corner(14), U.stroke(2.5, Color3.fromHex("C98A00")) })
			U.tween(c, 0.28, { Position = c.Position + UDim2.fromOffset(math.random(-110, 110), math.random(-90, 60)) })
			task.wait(0.3)
			local to = target.AbsolutePosition - inset + target.AbsoluteSize / 2
			local tw = U.tween(c, 0.45, { Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(16, 16) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw.Completed:Wait()
			c:Destroy()
			if i % 3 == 1 then
				Audio.play("koin", math.min(i, 12), 0.6)
			end
			U.pop(target, 1.08)
		end)
	end
end
function M.screen(pos: Vector3): Vector2
	local v = workspace.CurrentCamera:WorldToScreenPoint(pos)
	return Vector2.new(v.X, v.Y) + U.Gui.AbsolutePosition * 0
end
local anchorPool: { Part } = {}
local function anchor(pos: Vector3): Part
	local p = table.remove(anchorPool) or Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = CFrame.new(pos)
	p.Parent = folder
	return p
end
function M.burst(pos: Vector3, hex: string, n: number, speed: number?, size: number?)
	if lite() then
		n = math.ceil(n / 3)
	end
	local a = anchor(pos)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Props.color(hex))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 0.8), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.4, 0.9)
	e.Speed = NumberRange.new((speed or 10) * 0.5, speed or 10)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.LightEmission = 0.5
	e.Rate = 0
	e.Parent = a
	e:Emit(n)
	task.delay(1.2, function()
		e:Destroy()
		a.Parent = nil
		table.insert(anchorPool, a)
	end)
end
function M.dust(pos: Vector3)
	if lite() then
		return
	end
	local a = anchor(pos)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromHex("E8D9BC"))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.4, 0.7)
	e.Speed = NumberRange.new(6, 10)
	e.SpreadAngle = Vector2.new(90, 5)
	e.EmissionDirection = Enum.NormalId.Front
	e.Rate = 0
	e.Parent = a
	e:Emit(12)
	task.delay(1, function()
		e:Destroy()
		a.Parent = nil
		table.insert(anchorPool, a)
	end)
end
-- Teks melayang di dunia
function M.float(pos: Vector3, text: string, color: Color3, size: number?)
	local t0 = os.clock()
	local bb = U.pin(Vector2.new(280, 60), function()
		return pos + Vector3.new(0, 1 + 3.5 * (1 - (1 - math.min(1, os.clock() - t0)) ^ 2), 0)
	end)
	local l = U.text(text, size or 30, { Size = UDim2.fromScale(1, 1), TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, Parent = bb })
	U.new("UIStroke", { Thickness = 3, Color = U.C.ink, Parent = l })
	U.pop(l, 0.4)
	task.delay(0.6, function()
		U.tween(l, 0.4, { TextTransparency = 1 })
	end)
	task.delay(1.1, function()
		bb:Destroy()
	end)
end
-- Lemparan melengkung dari dosen ke mahasiswa
function M.throw(id: string, from: Vector3, to: Vector3, done: () -> ())
	local m = Props.model(id, CFrame.new(from), {})
	m.WorldPivot = CFrame.new(from)
	m.Parent = folder
	Audio.play("lempar", math.random(-2, 2))
	local t0, dur = os.clock(), 0.24
	local con: RBXScriptConnection
	con = RunService.PreRender:Connect(function()
		local a = math.min(1, (os.clock() - t0) / dur)
		m:PivotTo(CFrame.new(from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * 3, 0)) * CFrame.Angles(a * 14, a * 8, 0))
		if a >= 1 then
			con:Disconnect()
			m:Destroy()
			done()
		end
	end)
end
function M.flash(color: Color3, t: number)
	local f = U.new("Frame", { Size = UDim2.new(1, 200, 1, 200), Position = UDim2.fromOffset(-100, -100), BackgroundColor3 = color, BackgroundTransparency = 0.25, ZIndex = 58, Parent = U.Gui })
	U.tween(f, t, { BackgroundTransparency = 1 })
	Debris:AddItem(f, t)
end
function M.shake(power: number, t: number)
	if lite() then
		return
	end
	local hum = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local t0 = os.clock()
	local con: RBXScriptConnection
	con = RunService.PreRender:Connect(function()
		local a = 1 - (os.clock() - t0) / t
		if a <= 0 then
			hum.CameraOffset = Vector3.zero
			con:Disconnect()
			return
		end
		hum.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * power * a
	end)
end
function M.zoomOut()
	local cam = workspace.CurrentCamera
	local base = 70
	U.tween(cam, 0.25, { FieldOfView = base + 16 })
	task.delay(0.6, function()
		U.tween(cam, 0.5, { FieldOfView = base }, Enum.EasingStyle.Back)
	end)
end
-- Spanduk besar di layar
function M.banner(title: string, sub: string, color: Color3, t: number?)
	local f = U.frame({ Size = UDim2.new(1, 200, 0, 104), Position = UDim2.new(-1.5, 0, 0.26, 0), BackgroundColor3 = color, ZIndex = 55, Parent = U.Gui }, { U.stroke(5) })
	local light = color ~= U.C.yellow
	U.text(title, 42, { Size = UDim2.new(1, -240, 0, 54), Position = UDim2.fromOffset(120, 8), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, TextColor3 = if light then U.C.white else U.C.ink, ZIndex = 56, Parent = f })
	U.text(sub, 20, { Size = UDim2.new(1, -240, 0, 28), Position = UDim2.fromOffset(120, 66), TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, TextColor3 = if light then U.C.paper2 else U.C.ink, ZIndex = 56, Parent = f })
	U.tween(f, 0.4, { Position = UDim2.new(0, -100, 0.26, 0) }, Enum.EasingStyle.Back)
	task.delay(t or 2.6, function()
		U.tween(f, 0.35, { Position = UDim2.new(1.5, 0, 0.26, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.36)
		f:Destroy()
	end)
end
-- Akreditasi: asesor datang, stempel jatuh, lahan baru terbuka (8 detik)
function M.accredit(plot: number, name: string, grade: string, stageName: string, mine: boolean)
	local cf = W.Plots[plot]
	local cam = workspace.CurrentCamera
	local assessors = {}
	for i = 1, 3 do
		local a = Rigs.new(({ "debat", "ketua", "profcilik" })[i], nil, cf * CFrame.new(-5 + i * 2.5, 2.1, 34 + i), folder, "jalan")
		table.insert(assessors, a)
	end
	local t0 = os.clock()
	local active = true
	local off = State.onPose(function(t)
		if not active then
			return
		end
		local a = math.min(1, (os.clock() - t0) / 2)
		for i, r in assessors do
			r.root = cf * CFrame.new(-5 + i * 2.5, 2.05, 36 - a * 16)
			if a >= 1 and r.anim == "jalan" then
				Rigs.anim(r, "berdiri")
			end
			Rigs.pose(r, t)
		end
	end)
	if mine then
		State.cutscene = true
		State.fire("hud")
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt((cf * CFrame.new(-30, 16, 62)).Position, (cf * CFrame.new(0, 10, 0)).Position)
		U.tween(cam, 7.5, { CFrame = CFrame.lookAt((cf * CFrame.new(60, 78, 84)).Position, (cf * CFrame.new(0, 0, -40)).Position) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		U.toast(L.t("Tim asesor datang...", "The assessors are here..."), U.C.purple)
	end
	task.wait(2.2)
	local stamp = Props.model("stempel", cf * CFrame.new(0, 90, -11), { scale = 3 })
	stamp.WorldPivot = cf * CFrame.new(0, 90, -11)
	stamp.Parent = folder
	Audio.play("wush")
	local v = Instance.new("NumberValue")
	v.Value = 90
	v.Changed:Connect(function(y)
		stamp:PivotTo(cf * CFrame.new(0, y, -11))
	end)
	local tw = TweenService:Create(v, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = 24 })
	tw:Play()
	tw.Completed:Wait()
	Audio.play("stempel")
	M.shake(2, 0.6)
	if mine then
		M.flash(U.C.white, 0.5)
		M.confetti(90)
	end
	for i = 1, 8 do
		M.burst((cf * CFrame.new(math.random(-24, 24), math.random(4, 20), math.random(-28, 6))).Position, COLORS[i % #COLORS + 1], 30, 40, 2.2)
	end
	task.wait(0.8)
	TweenService:Create(v, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = 120 }):Play()
	if mine then
		M.banner(L.t("AKREDITASI ", "ACCREDITED ") .. string.upper(grade) .. "!", L.t("Kampusmu kini ", "Your campus is now ") .. stageName .. L.t(" · Lahan baru terbuka!", " · New land unlocked!"), U.C.red, 3.4)
	else
		U.toast("🏅 " .. name .. L.t(" meraih akreditasi ", " earned accreditation ") .. grade .. "!", U.C.purple)
	end
	Audio.play("level")
	task.wait(4.2)
	active = false
	off()
	for _, a in assessors do
		Rigs.destroy(a)
	end
	stamp:Destroy()
	v:Destroy()
	if mine then
		State.cutscene = false
		cam.CameraType = Enum.CameraType.Custom
		State.fire("hud")
	end
end
-- Parade Wisuda di jalan tengah
function M.parade(lecturer: string, charId: string, mutation: string?)
	local c = S.ById[charId]
	M.banner(L.t("PARADE WISUDA!", "GRADUATION PARADE!"), L.pick(c.name) .. " · " .. lecturer, U.C.orange, 3.4)
	Audio.play("festival")
	local rigs = {}
	for i = 0, 6 do
		local pool = S.ByRarity.reguler
		local id = if i == 0 then charId else pool[i % #pool + 1].id
		table.insert(rigs, Rigs.new(id, if i == 0 then mutation else nil, CFrame.new(-150 - i * 5, 2.1, 0), folder, if i == 0 then "wisuda" else "sorak"))
	end
	local t0, dur, on = os.clock(), 20, true
	local off = State.onPose(function(t)
		if not on then
			return
		end
		local x = -150 + (os.clock() - t0) / dur * 300
		for i, r in rigs do
			local back = (i - 1) * 4
			r.root = CFrame.new(x - back, if i == 1 then 3.6 else 2.4, if i == 1 then 0 else (if i % 2 == 0 then -3 else 3)) * CFrame.Angles(0, -math.pi / 2, 0)
			Rigs.pose(r, t)
		end
	end)
	for _ = 1, 20 do
		if rigs[1].torso.Parent then
			M.burst(rigs[1].torso.Position + Vector3.new(0, 4, 0), COLORS[math.random(#COLORS)], 14, 22, 1.4)
		end
		task.wait(1)
	end
	on = false
	off()
	for _, r in rigs do
		Rigs.destroy(r)
	end
end
return M
