--!strict
-- Halaman kampus: papan target, patung Guru Besar, papan peringkat, dan efek saat membangun.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local W = require(Shared.Config.World)
local S = require(Shared.Config.Students)
local Map = require(Shared.Config.Campus)
local F = require(Shared.Formulas)
local L = require(Shared.Lang)
local Props = require(Shared.Props)
local U = require(script.Parent.UI)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Fx = require(script.Parent.Fx)
local Campus = require(script.Parent.CampusView)
local M = {}
local C = U.C
local folder = Instance.new("Folder")
folder.Name = "DosenSimHalaman"
folder.Parent = workspace
local target: any = nil
local function surface(part: BasePart): SurfaceGui
	return U.new("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0, Parent = part })
end
-- Papan akreditasi di halaman
local function board()
	local d = State.data
	if not target then
		local cf = W.Plots[d.plot]
		local t = Props.model("papan_target", cf * CFrame.new(W.Target) * CFrame.Angles(0, math.pi, 0), { collide = true })
		t.Parent = folder
		Props.model("bangku_tunggu", cf * CFrame.new(W.Bench), { collide = true }).Parent = folder
		local sg = surface(t:FindFirstChild("screen") :: BasePart)
		target = { title = U.text("", 24, { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 3), TextXAlignment = Enum.TextXAlignment.Center, Parent = sg }), lines = {} }
		for i = 1, 6 do
			target.lines[i] = U.text("", 19, { Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(14, 10 + i * 24), Parent = sg })
		end
	end
	local need = F.stage(d.acc).need
	target.title.Text = if need then L.t("AKREDITASI ", "ACCREDITATION ") .. string.upper(need.grade) else "👑 " .. L.t("KAMPUS INTERNASIONAL", "INTERNATIONAL CAMPUS")
	for i, l in target.lines do
		local q = if need then M.needs()[i] else nil
		l.Text = if q then (if q[3] >= q[4] then "✅ " else "⬜ ") .. q[2] .. "  " .. (if q[5] then L.rp(q[3]) .. " / " .. L.rp(q[4]) else q[3] .. " / " .. q[4]) else ""
	end
end
-- syarat akreditasi: {ikon, nama, punya, perlu, uang?}
function M.needs(): { any }
	local d = State.data
	local n = F.stage(d.acc).need
	return {
		{ "💰", L.t("Uang", "Cash"), State.cash, n.cost, true }, { "🎓", L.t("Wisuda", "Graduates"), d.grads, n.grads }, { "🏗️", L.t("Bangunan", "Buildings"), d.campusLevel, n.level },
		{ "📄", L.t("Publikasi", "Papers"), d.pubs, n.pub }, { "🤲", L.t("Pengabdian", "Community"), d.abdi, n.abdi }, { "🎖️", L.t("Jabatan dosen", "Academic rank"), d.jab, n.jab },
	}
end
local statues: { [number]: Model } = {}
local function statuesUpdate()
	for i = 1, #W.Plots do
		local v = State.views[i]
		local want = v ~= nil and v.rank >= 9
		if want and not statues[i] then
			local m = Props.model("patung_toga", W.Plots[i] * CFrame.new(-28, 0, 24), { collide = true, scale = 1.2 })
			m.Parent = folder
			statues[i] = m
		elseif not want and statues[i] then
			statues[i]:Destroy()
			statues[i] = nil :: any
		end
	end
end
local function boards()
	local root = workspace:FindFirstChild("DosenSimWorld")
	if not root then
		return
	end
	local title = { wisuda = L.t("🎓 TOTAL WISUDA", "🎓 TOP GRADUATES"), level = L.t("🎖️ ANGKA KREDIT", "🎖️ ACADEMIC CREDITS"), langka = L.t("❖ TERLANGKA MINGGU INI", "❖ RAREST THIS WEEK"), suka = L.t("❤️ KAMPUS TERSUKA", "❤️ MOST LIKED") }
	for id, list in State.world.boards or {} do
		local m = root:FindFirstChild("Papan_" .. id)
		local scr = m and m:FindFirstChild("screen") :: BasePart?
		if scr then
			local sg = scr:FindFirstChildOfClass("SurfaceGui") or surface(scr)
			for _, c in sg:GetChildren() do
				c:Destroy()
			end
			U.text(title[id], 32, { Size = UDim2.new(1, 0, 0, 44), TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, BackgroundColor3 = C.yellow, Parent = sg })
			for i = 1, math.min(8, #list) do
				local e = list[i]
				local v = tostring(e[2])
				if id == "langka" then
					local r = S.Order[math.clamp(e[2] % 100, 1, 6)]
					v = if e[2] > 0 then S.Rarity[r].shape .. " " .. L.pick(S.Rarity[r].name) else "-"
				end
				U.text(i .. ". " .. e[1], 25, { Size = UDim2.new(0.62, 0, 0, 32), Position = UDim2.fromOffset(12, 14 + i * 34), TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Parent = sg })
				U.text(v, 25, { Size = UDim2.new(0.36, -12, 0, 32), Position = UDim2.new(0.62, 0, 0, 14 + i * 34), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, TextColor3 = C.blue, Parent = sg })
			end
		end
	end
end
-- Kamera menyorot gedung baru selama perakitan
local function showcase(node: any)
	local z = Map.Zone[node.zone]
	local cf = W.Plots[State.data.plot]
	local tall = if node.zone == "utama" then 22 + node.stage * 9 else 20
	local look = (cf * CFrame.new(z.x, tall * 0.45, z.z)).Position
	local a = CFrame.lookAt((cf * CFrame.new(z.x + 26, tall + 14, z.z + z.hz + 44)).Position, look)
	local b = CFrame.lookAt((cf * CFrame.new(z.x - 20, tall + 6, z.z + z.hz + 38)).Position, look)
	local cam = workspace.CurrentCamera
	State.cutscene = true
	State.fire("hud")
	local t0 = os.clock()
	cam.CameraType = Enum.CameraType.Scriptable
	while os.clock() - t0 < 2.6 do
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = a:Lerp(b, (os.clock() - t0) / 2.6)
		RunService.RenderStepped:Wait()
	end
	cam.CameraType = Enum.CameraType.Custom
	State.cutscene = false
	State.fire("hud")
end
function M.init()
	State.on("data", board)
	State.on("tick", function()
		if State.data then
			board()
		end
	end)
	State.on("views", statuesUpdate)
	State.on("world", boards)
	State.on("dropped", function(pos: Vector3)
		Fx.dust(pos)
		Fx.burst(pos + Vector3.new(0, 2, 0), "FFD23F", 16, 12, 0.7)
	end)
	State.on("bought", function(_: string, node: any, streak: number)
		Audio.play("dung", streak)
		Campus.cheer(State.data.plot, 0.9)
		if node and node.kind == "gedung" then
			U.close()
			Audio.play("level")
			Fx.confetti(60)
			task.delay(0.9, function()
				Fx.shake(0.5, 0.35)
			end)
			U.toast("🏗️ " .. L.pick(node.name) .. "!", C.orange)
			showcase(node)
		elseif node then
			U.toast("🔨 " .. L.pick(node.name), C.green)
			local char = Players.LocalPlayer.Character
			if char and char.PrimaryPart then
				Fx.burst(char.PrimaryPart.Position + Vector3.new(0, 2, 0), "FFD23F", 10, 12, 0.7)
			end
		end
	end)
end
return M
