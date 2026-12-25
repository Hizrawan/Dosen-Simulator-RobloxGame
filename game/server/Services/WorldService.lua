--!strict
-- Dunia statis: tanah, jalan, trotoar, gerbang, papan. Kampus digambar di client dari data.
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local W = require(Shared.Config.World)
local Props = require(Shared.Props)
local M = {}
function M.build()
	-- dunia versi GDD lama hanya dipindahkan saat game berjalan, file place tidak diubah
	local legacy = workspace:FindFirstChild("DosenWorld")
	if legacy then
		legacy.Parent = ServerStorage
	end
	for _, c in workspace:GetChildren() do
		if c:IsA("SpawnLocation") or (c.Name == "Baseplate") then
			c.Parent = ServerStorage
		end
	end
	local root = Instance.new("Folder")
	root.Name = "DosenSimWorld"
	local function box(name: string, pos: Vector3, size: Vector3, color: string, mat: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.Position = pos
		p.Color = Props.color(color)
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.Parent = root
		return p
	end
	box("Tanah", Vector3.new(0, -2.05, 0), Vector3.new(1060, 4, 520), "7CCB5A", Enum.Material.Grass)
	box("Jalan", Vector3.new(0, -1.95, 0), Vector3.new(790, 4, W.StreetWidth - 4), "5B6070", Enum.Material.Asphalt)
	for _, z in { -13, 13 } do
		box("Trotoar", Vector3.new(0, -1.85, z), Vector3.new(790, 4, 3), "E8DEC8", Enum.Material.Concrete)
	end
	for x = -384, 384, 12 do
		box("Marka", Vector3.new(x, 0.06, 0), Vector3.new(5, 0.05, 0.6), "FFE38A")
	end
	for i, cf in W.Plots do
		local pad = box("Petak" .. i, Vector3.zero, Vector3.new(124, 4, 160), "8FD46A", Enum.Material.Grass)
		pad.CFrame = cf * CFrame.new(0, -1.98, -46)
		local path = box("Setapak", Vector3.zero, Vector3.new(8, 4, 24), "F0DDB4", Enum.Material.Concrete)
		path.CFrame = cf * CFrame.new(0, -1.94, 22)
	end
	local rng = Random.new(7)
	local function tree(x: number, z: number, s: number)
		Props.model("pohon", CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), { scale = s }).Parent = root
	end
	-- deretan pohon membatasi petak tanpa menutupi pandangan ke kampus
	for x = -330, 330, 132 do
		for _, z in { 50, 86, 122, 158 } do
			tree(x, z, rng:NextNumber(0.9, 1.2))
			tree(x, -z, rng:NextNumber(0.9, 1.2))
		end
	end
	for x = -372, 372, 24 do
		for _, z in { -188, 188 } do
			tree(x + rng:NextNumber(-7, 7), z + rng:NextNumber(-5, 8), rng:NextNumber(1.3, 2.1))
		end
	end
	for x = -330, 330, 66 do
		Props.model("lampu_jalan", CFrame.new(x, 0, -14)).Parent = root
		Props.model("lampu_jalan", CFrame.new(x, 0, 14) * CFrame.Angles(0, math.pi, 0)).Parent = root
	end
	Props.model("gerbang_kota", CFrame.new(-348, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), { collide = true, scale = 1.3 }).Parent = root
	Props.model("gerbang_kota", CFrame.new(348, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), { collide = true, scale = 1.3 }).Parent = root
	Props.model("halte", CFrame.new(-362, 0, -22), { collide = true }).Parent = root
	Props.model("gerobak_siomay", CFrame.new(362, 0, 24) * CFrame.Angles(0, math.pi, 0), { collide = true }).Parent = root
	-- papan peringkat di ujung barat jalan
	for i, id in { "wisuda", "level", "langka", "suka" } do
		local x = -386
		local z = -30 + (i - 1) * 20
		local m = Props.model("papan_peringkat", CFrame.new(x, 0, z) * CFrame.Angles(0, math.pi / 2, 0), { collide = true })
		m.Name = "Papan_" .. id
		m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		m.Parent = root
	end
	-- Desa Binaan di ujung timur: tempat pengabdian kepada masyarakat
	local V = W.Village
	local soil = box("Desa", Vector3.new(446, -2, 0), Vector3.new(118, 4, 200), "A9D86E", Enum.Material.Grass)
	soil.CastShadow = false
	box("JalanDesa", Vector3.new(436, -1.94, 0), Vector3.new(96, 4, 9), "D9B27C", Enum.Material.Ground)
	box("JalanDesa", Vector3.new(446, -1.93, 0), Vector3.new(8, 4, 140), "D9B27C", Enum.Material.Ground)
	local function village(id: string, x: number, z: number, turn: number, s: number?)
		Props.model(id, V * CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(turn), 0), { collide = true, scale = s }).Parent = root
	end
	village("d_gapura", -52, 0, -90)
	village("d_pendopo", 24, 4, -90)
	for _, h in { { -34, -72, 0 }, { -6, -78, 0 }, { 24, -76, 0 }, { 50, -40, -90 }, { 50, 24, -90 }, { 44, 70, -135 }, { 10, 80, 180 }, { -28, 78, 180 } } do
		village("d_rumah", h[1], h[2], h[3])
	end
	for _, q in { { -38, -22 }, { -40, 40 }, { 42, -62 }, { 52, 48 }, { -46, 66 } } do
		village("pohon_kelapa", q[1], q[2], 0, 1.2)
	end
	for _, q in { { -30, -46 }, { -14, -46 }, { 2, -46 }, { 18, -46 } } do
		village("d_sawah", q[1], q[2], 0)
	end
	local spawnPart = Instance.new("SpawnLocation")
	spawnPart.Anchored = true
	spawnPart.Size = Vector3.new(6, 0.2, 6)
	spawnPart.Position = Vector3.new(0, 0.1, 0)
	spawnPart.Transparency = 1
	spawnPart.CanCollide = false
	spawnPart.Neutral = true
	spawnPart.Duration = 0
	spawnPart.Parent = root
	for _, z in { -240, 240 } do
		local wall = box("Batas", Vector3.new(0, 20, z), Vector3.new(1060, 60, 2), "FFFFFF")
		wall.Transparency = 1
	end
	for _, x in { -420, 512 } do
		local wall = box("Batas", Vector3.new(x, 20, 0), Vector3.new(2, 60, 520), "FFFFFF")
		wall.Transparency = 1
	end
	root.Parent = workspace
	if not Lighting:FindFirstChild("DSAtmosphere") then
		local a = Instance.new("Atmosphere")
		a.Name = "DSAtmosphere"
		a.Density = 0.22
		a.Color = Color3.fromRGB(215, 232, 255)
		a.Decay = Color3.fromRGB(255, 226, 190)
		a.Haze = 0.6
		a.Parent = Lighting
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "DSColor"
		cc.Saturation = 0.16
		cc.Contrast = 0.06
		cc.Parent = Lighting
	end
end
return M
