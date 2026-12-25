--!strict
-- Rig mahasiswa ringan: part ter-anchor yang digerakkan lewat BulkMoveTo dari kurva animasi Blender.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Anims = require(Shared.Anims) :: any
local S = require(Shared.Config.Students)
local Props = require(Shared.Props)
export type Rig = { parts: { BasePart }, bones: { number }, offs: { CFrame }, head: BasePart, torso: BasePart, eyes: { BasePart }, model: Model, root: CFrame, anim: string, base: string, untilT: number, phase: number, hidden: boolean, char: string, sparkle: any, [string]: any }
local M = {}
local BONES = { "Torso", "Head", "ArmL", "ArmR", "LegL", "LegR" }
local PIVOT = { CFrame.new(), CFrame.new(0, 0.75, 0), CFrame.new(-0.95, 0.6, 0), CFrame.new(0.95, 0.6, 0), CFrame.new(-0.4, -0.75, 0), CFrame.new(0.4, -0.75, 0) }
local baked: { [string]: { n: number, f: { { CFrame } } } } = {}
for name, a in Anims do
	local frames: { any } = {}
	for i = 1, a.n do
		local f: { CFrame } = {}
		for b, bn in BONES do
			local keys = a.b[bn]
			local k = keys[if #keys == 1 then 1 else i]
			f[b] = PIVOT[b] * CFrame.new(k[1], k[2], k[3], k[4], k[5], k[6], k[7])
		end
		frames[i] = f
	end
	baked[name] = { n = a.n, f = frames }
end
local function simple(shape: string, size: Vector3, color: string, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Size = size
	p.Color = Props.color(color)
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape == "S" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.Parent = parent
	return p
end
function M.new(charId: string, mutation: string?, root: CFrame, parent: Instance, anim: string): Rig
	local c = S.ById[charId]
	local model = Instance.new("Model")
	model.Name = "Mhs_" .. charId
	local r: Rig = { parts = {}, bones = {}, offs = {}, head = nil :: any, torso = nil :: any, eyes = {}, model = model, root = root, anim = anim, base = anim, untilT = 0, phase = math.random() * 5, hidden = false, char = charId, sparkle = nil }
	local gold = mutation == "emas"
	local ghost = charId == "hantu"
	local function put(p: BasePart, bone: number, off: CFrame)
		if gold then
			p.Color = Color3.fromHex("FFC83D"):Lerp(p.Color, 0.18)
			p.Material = Enum.Material.Metal
		elseif ghost and p.Transparency < 0.3 then
			p.Transparency = 0.35
		end
		table.insert(r.parts, p)
		table.insert(r.bones, bone)
		table.insert(r.offs, off)
	end
	r.torso = simple("B", Vector3.new(1.5, 1.5, 0.95), c.shirt, model)
	put(r.torso, 1, CFrame.new())
	r.head = simple("S", Vector3.new(1.95, 1.9, 1.85), c.skin, model)
	local H = CFrame.new(0, 0.85, 0)
	put(r.head, 2, H)
	for i, x in { -0.38, 0.38 } do
		local e = simple("S", Vector3.new(0.24, 0.4, 0.14), "23252E", model)
		r.eyes[i] = e
		put(e, 2, H * CFrame.new(x, 0.02, -0.88))
	end
	put(simple("B", Vector3.new(0.46, 0.12, 0.1), "B5443C", model), 2, H * CFrame.new(0, -0.42, -0.84))
	for b, x in { [3] = -1, [4] = 1 } do
		put(simple("B", Vector3.new(0.44, 1.3, 0.46), c.shirt, model), b, CFrame.new(0, -0.5, 0))
		put(simple("S", Vector3.new(0.5, 0.5, 0.5), c.skin, model), b, CFrame.new(0, -1.2, 0))
		put(simple("B", Vector3.new(0.6, 1.3, 0.64), c.pants, model), b + 2, CFrame.new(x * 0.02, -0.62, 0))
	end
	local function attach(id: string, tint: string?)
		local off = Props.offsets(id)
		for i, p in Props.parts(id, CFrame.new(), { tint = tint, parent = model, shadow = false }) do
			put(p, 2, H * off[i])
		end
	end
	attach(c.hair, c.hairColor)
	for _, a in c.acc do
		attach(a, nil)
	end
	if mutation and S.Mutations[mutation].model then
		attach(S.Mutations[mutation].model, nil)
	end
	if mutation or S.Rarity[c.rarity].i >= 5 then
		local em = Instance.new("ParticleEmitter")
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.Color = ColorSequence.new(Color3.fromHex(if mutation then S.Mutations[mutation].color else S.Rarity[c.rarity].color))
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		em.Rate = if gold then 9 else 5
		em.Lifetime = NumberRange.new(0.7, 1.3)
		em.Speed = NumberRange.new(0.6, 1.6)
		em.SpreadAngle = Vector2.new(180, 180)
		em.LightEmission = 0.6
		em.Parent = r.torso
		r.sparkle = em
	end
	model.Parent = parent
	return r
end
local bulkP: { BasePart }, bulkC: { CFrame } = {}, {}
local bn = 0
function M.begin()
	bn = 0
end
function M.pose(r: Rig, t: number)
	if r.untilT > 0 and t > r.untilT then
		r.anim, r.untilT = r.base, 0
	end
	local a = baked[r.anim] or baked.duduk
	local ft = ((t + r.phase) * 10) % a.n
	local i = math.floor(ft)
	local f0, f1, al = a.f[i + 1], a.f[(i + 1) % a.n + 1], ft - i
	local torso: CFrame = r.root * f0[1]:Lerp(f1[1], al)
	local w: { CFrame } = table.create(6)
	w[1] = torso
	for b = 2, 6 do
		w[b] = torso * f0[b]:Lerp(f1[b], al)
	end
	for k, p in r.parts do
		bn += 1
		bulkP[bn] = p
		bulkC[bn] = w[r.bones[k]] * r.offs[k]
	end
end
function M.flush()
	for i = #bulkP, bn + 1, -1 do
		bulkP[i] = nil
		bulkC[i] = nil
	end
	if bn > 0 then
		workspace:BulkMoveTo(bulkP, bulkC, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
function M.anim(r: Rig, name: string, dur: number?)
	r.anim = name
	r.untilT = if dur then os.clock() + dur else 0
	local shut = name == "tidur"
	for _, e in r.eyes do
		e.Size = if shut then Vector3.new(0.34, 0.07, 0.14) elseif name == "kaget" or name == "ide" then Vector3.new(0.32, 0.52, 0.14) else Vector3.new(0.24, 0.4, 0.14)
	end
end
function M.wake(r: Rig)
	M.anim(r, r.base)
end
function M.destroy(r: Rig)
	r.model:Destroy()
end
return M
