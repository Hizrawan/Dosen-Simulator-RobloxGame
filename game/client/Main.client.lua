--!strict
-- Pintu masuk client Dosen Simulator.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E = require(Shared.Config.Economy)
local S = require(Shared.Config.Students)
local Ev = require(Shared.Config.Events)
local Career = require(Shared.Config.Career)
local Shop = require(Shared.Config.Shop)
local W = require(Shared.Config.World)
local L = require(Shared.Lang)
local Net = require(Shared.Net)
local Props = require(Shared.Props)
local State = require(script.Parent.State)
local U = require(script.Parent.UI)
local Audio = require(script.Parent.Audio)
local Fx = require(script.Parent.Fx)
local Campus = require(script.Parent.CampusView)
local Class = require(script.Parent.Class)
local Street = require(script.Parent.Street)
local Panels = require(script.Parent.Panels)
local Build = require(script.Parent.Build)
local Hud = require(script.Parent.Hud)
local Pads = require(script.Parent.Pads)
local Tutorial = require(script.Parent.Tutorial)
local me = Players.LocalPlayer
State.liveClass = {}
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)
Class.init()
Street.init()
Panels.init()
Build.init()
Hud.init()
Pads.init()
Tutorial.init()

local first = true
Net.ev("Data").OnClientEvent:Connect(function(d: any)
	State.data = d
	State.cash, State.bank = d.cash, d.bank
	if first then
		first = false
		if d.tutorial == 0 and not d.settings.en and string.sub(me.LocaleId, 1, 2) ~= "id" and d.country ~= "ID" then
			-- pemain non-Indonesia langsung mendapat bahasa Inggris
			d.settings.en = true
			task.spawn(function()
				Net.fn("Setting"):InvokeServer("en", true)
			end)
		end
		L.en = d.settings.en
		State.fire("settings")
	end
	State.fire("data")
end)
Net.ev("Tick").OnClientEvent:Connect(function(cash: number, income: number, gpa: { number }, buff: number, star: number, bank: number)
	State.cash, State.income, State.gpa, State.buffLeft, State.buffStar, State.buffAt, State.tickAt = cash, income, gpa, buff, star, os.clock(), os.clock()
	State.bank = bank
	State.fire("tick")
end)
Net.ev("Campus").OnClientEvent:Connect(Campus.update)
Net.ev("World").OnClientEvent:Connect(function(w: any)
	State.world = w
	State.fire("world")
end)

local function plotCenter(i: number, y: number?): Vector3
	return (W.Plots[i] * CFrame.new(0, y or 6, -8)).Position
end
local function character(userId: number): Model?
	local p = Players:GetPlayerByUserId(userId)
	return if p then p.Character else nil
end
local H: { [string]: (...any) -> () } = {}
H.level = function(userId: any, level: any, ranked: any)
	local char = character(userId)
	local root = char and char.PrimaryPart
	if root then
		Fx.burst(root.Position, "FFD23F", 30, 18, 1.1)
		Fx.float(root.Position + Vector3.new(0, 3, 0), "LEVEL " .. level .. "!", U.C.yellow, 34)
	end
	local rank = Career.rank(level)
	if userId == me.UserId then
		Audio.play("level")
		if ranked then
			task.wait(if State.inClass then 4 else 0.4)
			Fx.banner(L.t("NAIK JABATAN!", "PROMOTED!"), (if L.en then rank[3] else rank[2]) .. "  ·  🎁 " .. (if L.en then rank[5] else rank[4]), Props.color(rank[6]), 3.4)
			Fx.confetti(70)
		end
	elseif ranked and level >= 100 then
		local p = Players:GetPlayerByUserId(userId)
		Fx.banner("👑 " .. L.t("REKTOR LEGENDA", "LEGENDARY RECTOR"), if p then p.DisplayName else "", U.C.red, 4)
	end
end
H.mutasi = function(plot: any, id: any, mutation: any)
	local m = S.Mutations[mutation]
	task.wait(0.35)
	local r = Campus.rig(plot, id)
	if r and Campus.Plots[plot].near then
		Fx.burst(r.head.Position, m.color, 40, 20, 1.4)
		Fx.float(r.head.Position + Vector3.new(0, 2, 0), m.icon .. " " .. L.pick(m.name) .. " ×" .. m.mult, Props.color(m.color), 26)
	end
	if State.data and plot == State.data.plot then
		Audio.play("legenda")
		U.toast(L.t("MUTASI! ", "MUTATION! ") .. m.icon .. " " .. L.pick(m.name) .. " ×" .. m.mult, Props.color(m.color))
	end
end
H.wisuda = function(plot: any, _: any, charId: any, mutation: any, reward: any, userId: any, isNew: any)
	local pos = plotCenter(plot, 4)
	local c = S.ById[charId]
	if userId == me.UserId then
		Audio.play("wisuda")
		Fx.confetti(26)
		Fx.coins(12, workspace.CurrentCamera.ViewportSize / 2)
		U.toast("🎓 " .. L.pick(c.name) .. (if mutation then " " .. S.Mutations[mutation].icon else "") .. "  +" .. L.rp(reward), U.C.orange)
		if isNew then
			task.wait(0.5)
			Audio.play("langka")
			U.toast("📒 " .. L.t("Baru di Buku Angkatan!", "New Yearbook entry!"), U.C.purple)
		end
	end
	for i = 1, 3 do
		Fx.burst(pos + Vector3.new(math.random(-8, 8), i, math.random(-8, 8)), ({ "FFD23F", "F0483E", "2F7DEB" })[i], 16, 24, 1.2)
	end
end
H.wisudaMassal = function(plot: any, n: any, total: any, userId: any)
	for i = 1, math.min(6, n) do
		Fx.burst(plotCenter(plot, 4 + i), ({ "FFD23F", "F0483E", "2F7DEB", "4CC45E", "8E5BEF", "FF7EB6" })[i], 24, 30, 1.5)
	end
	if userId == me.UserId then
		Audio.play("festival")
		Fx.confetti(100)
		Fx.coins(24, workspace.CurrentCamera.ViewportSize / 2)
		Fx.banner(L.t("WISUDA MASSAL!", "MASS GRADUATION!"), n .. L.t(" mahasiswa  ·  +", " students  ·  +") .. L.rp(total), U.C.orange, 3)
	end
end
H.parade = function(name: any, charId: any, mutation: any)
	Fx.parade(name, charId, mutation)
end
H.rekrut = function(plot: any, id: any, charId: any, userId: any)
	if userId == me.UserId then
		local c = S.ById[charId]
		Audio.play("rekrut", S.Rarity[c.rarity].i * 2 - 2)
		if S.Rarity[c.rarity].i >= 4 then
			Fx.confetti(80)
			Fx.banner(L.pick(c.name) .. "!", L.pick(S.Rarity[c.rarity].name) .. L.t(" bergabung di kampusmu", " joined your campus"), Props.color(S.Rarity[c.rarity].color), 3)
		else
			U.toast("+ " .. L.pick(c.name), Props.color(S.Rarity[c.rarity].color))
		end
	end
end
H.kelasMulai = function(plot: any, _: any, _: any, endAt: any)
	State.liveClass[plot] = endAt
end
H.kelasSelesai = function(plot: any, star: any)
	State.liveClass[plot] = nil
	if State.data and plot ~= State.data.plot and Campus.Plots[plot].near then
		Campus.cheer(plot, 1.5)
		Fx.float(plotCenter(plot, 12), string.rep("⭐", star), U.C.yellow, 36)
	end
end
H.akreditasi = function(plot: any, acc: any, name: any, grade: any)
	local mine = State.data and State.data.plot == plot
	if mine then
		U.close()
		Build.exit()
	end
	Fx.accredit(plot, name, grade, L.pick(E.Stages[acc + 1].name), mine == true)
end
H.cabang = function(_plot: any, branch: any, name: any, userId: any)
	if userId == me.UserId then
		U.close()
		Audio.play("festival")
		Fx.confetti(120)
		Fx.flash(U.C.yellow, 0.7)
		Fx.banner(L.t("CABANG BARU!", "NEW BRANCH!"), L.t("Pemasukan permanen +", "Permanent income +") .. branch * E.BranchBonus * 100 .. "%", U.C.purple, 4)
	else
		U.toast("🏙️ " .. name .. L.t(" membuka cabang ke-", " opened branch #") .. branch, U.C.purple)
	end
end
H.festival = function(paid: any)
	Audio.play("festival")
	Fx.banner(L.t("FESTIVAL PENDAFTARAN!", "ENROLLMENT FESTIVAL!"), L.t("Calon mahasiswa 5× lebih banyak. Ke jalan tengah!", "5× more applicants. Head to the street!"), U.C.pink, 4)
	Fx.confetti(60)
end
H.jaminan = function()
	task.wait(1)
	Fx.banner(L.t("◆ JENIUS KHUSUS UNTUKMU", "◆ A GENIUS JUST FOR YOU"), L.t("Hanya kamu yang bisa merekrutnya. Ia akan menunggu di bangkumu.", "Only you can recruit them. They'll wait on your bench."), U.C.purple, 4.5)
	Audio.play("jenius")
end
H.tamu = function(name: any)
	U.toast("🤝 " .. name .. L.t(" datang jadi dosen tamu!", " joined as guest lecturer!"), U.C.teal)
	Audio.play("rekrut")
end
H.misi = function()
	U.toast(L.t("Misi selesai! Ambil hadiahnya 📅", "Mission done! Claim it 📅"), U.C.green)
	Audio.play("kombo", 7)
end
H.offline = function(o: any)
	task.wait(1)
	Audio.play("festival")
	Panels.offline(o)
end
H.beli = function(key: any)
	local p = Shop.Passes[key] or Shop.Products[key]
	Audio.play("level")
	Fx.confetti(80)
	Fx.banner(L.t("Terima kasih!", "Thank you!"), p.icon .. " " .. L.pick(p.name), U.C.green, 3)
end
H.emote = function(userId: any, i: any)
	local char = character(userId)
	local head = char and char:FindFirstChild("Head") :: BasePart?
	local e = Ev.Emotes[i]
	if not head or not e then
		return
	end
	local bb = U.pin(Vector2.new(210, 62), function()
		return if head.Parent and (head.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 120 then head.Position + Vector3.new(0, 5, 0) else nil
	end)
	local f = U.frame({ Size = UDim2.fromScale(0.94, 0.86), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Parent = bb }, { U.corner(18), U.stroke(4) })
	U.text(e[1] .. " " .. (if L.en then e[3] else e[2]), 24, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Parent = f })
	U.pop(f, 0.2)
	Audio.play("benar", i)
	task.delay(3, function()
		bb:Destroy()
	end)
end
Net.ev("Fx").OnClientEvent:Connect(function(kind: string, ...: any)
	local fn = H[kind]
	if fn then
		fn(...)
	end
end)

-- Cuaca: hujan mengikuti kamera; Mode Hemat mematikan bayangan
local rainPart = Instance.new("Part")
rainPart.Anchored, rainPart.CanCollide, rainPart.CanQuery, rainPart.Transparency, rainPart.Size = true, false, false, 1, Vector3.new(90, 1, 90)
rainPart.Parent = Fx.Folder
local rain = Instance.new("ParticleEmitter")
rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
rain.Color = ColorSequence.new(Color3.fromHex("BFE4FF"))
rain.Size = NumberSequence.new(0.28)
rain.Squash = NumberSequence.new(2.6)
rain.Lifetime = NumberRange.new(0.9)
rain.Speed = NumberRange.new(62)
rain.EmissionDirection = Enum.NormalId.Bottom
rain.Transparency = NumberSequence.new(0.35)
rain.Rate = 260
rain.Enabled = false
rain.Parent = rainPart
RunService.Heartbeat:Connect(function()
	rainPart.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 34, 0))
end)
local function ambience()
	local lite = State.data and State.data.settings.lite
	rain.Enabled = State.world.rain == true and not lite
	Lighting.GlobalShadows = not lite
end
State.on("world", ambience)
State.on("settings", ambience)
Audio.init()
-- Minta data setelah semua pendengar siap
task.spawn(function()
	for _ = 1, 60 do
		if Net.fn("Ready"):InvokeServer() == true then
			return
		end
		task.wait(0.5)
	end
end)
