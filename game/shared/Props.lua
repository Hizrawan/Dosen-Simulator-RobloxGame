--!strict
-- Mengubah data model Blender menjadi Part. Dipakai client (kampus) dan server (kostum, dunia).
local Models = require(script.Parent.Models) :: { [string]: { { any } } }
local P = {}
local colors: { [string]: Color3 } = {}
function P.color(hex: string): Color3
	local c = colors[hex]
	if not c then
		c = Color3.fromHex(hex)
		colors[hex] = c
	end
	return c
end
local offsets: { [string]: { CFrame } } = {}
local AX = CFrame.Angles(0, 0, math.pi / 2)
local function prepare(id: string): { CFrame }
	local list = offsets[id]
	if list then
		return list
	end
	list = {}
	for i, p in Models[id] do
		local cf = CFrame.new(p[2], p[3], p[4]) * CFrame.Angles(math.rad(p[11] or 0), math.rad(p[12] or 0), math.rad(p[13] or 0))
		list[i] = if p[1] == "C" then cf * AX else cf
	end
	offsets[id] = list
	return list
end
function P.offsets(id: string): { CFrame }
	return prepare(id)
end
export type Opt = { tint: string?, anchored: boolean?, collide: boolean?, shadow: boolean?, scale: number?, parent: Instance?, override: string?, material: Enum.Material? }
-- Mengembalikan daftar part beserta offset lokalnya.
function P.parts(id: string, origin: CFrame, opt: Opt?): { BasePart }
	local o: Opt = opt or {}
	local out: { BasePart } = {}
	local data = Models[id]
	if not data then
		return out
	end
	local off = prepare(id)
	local k = o.scale or 1
	for i, p in data do
		local part: BasePart
		if p[1] == "W" then
			part = Instance.new("WedgePart")
		else
			part = Instance.new("Part")
			if p[1] == "C" then
				(part :: Part).Shape = Enum.PartType.Cylinder
			elseif p[1] == "S" then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = part
			end
		end
		part.Size = (if p[1] == "C" then Vector3.new(p[6], p[5], p[7]) else Vector3.new(p[5], p[6], p[7])) * k
		local cf = off[i]
		part.CFrame = origin * (if k == 1 then cf else cf.Rotation + cf.Position * k)
		part.Anchored = o.anchored ~= false
		part.CanCollide = o.collide == true
		part.CanTouch = false
		part.CanQuery = o.collide == true
		part.CastShadow = o.shadow ~= false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Color = P.color(o.override or (if p[8] == "@" then (o.tint or "6B4A2B") else p[8]))
		part.Material = o.material or (if p[9] ~= "" then (Enum.Material :: any)[p[9]] else Enum.Material.SmoothPlastic)
		if p[9] == "Glass" then
			part.Transparency = 0.45
			part.CastShadow = false
		end
		if p[10] ~= "" then
			part.Name = p[10]
		end
		if o.parent then
			part.Parent = o.parent
		end
		out[i] = part
	end
	return out
end
function P.model(id: string, origin: CFrame, opt: Opt?): Model
	local m = Instance.new("Model")
	m.Name = id
	for _, p in P.parts(id, origin, opt) do
		p.Parent = m
	end
	return m
end
-- Menempelkan model ke part yang bergerak (kostum dan kendaraan)
function P.weld(id: string, to: BasePart, offset: CFrame, opt: Opt?): Model
	local o: Opt = opt or {}
	o.anchored = false
	local m = P.model(id, to.CFrame * offset, o)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = to
			w.Part1 = p
			w.Parent = p
		end
	end
	return m
end
return P
