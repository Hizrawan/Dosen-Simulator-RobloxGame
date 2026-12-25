--!strict
-- Menggambar kampus tycoon: tiap bagian yang dibeli dirakit di zonanya, dengan detail rendah dari jauh.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local W = require(Shared.Config.World)
local Items = require(Shared.Config.Items)
local Map = require(Shared.Config.Campus)
local Work = require(Shared.Config.Academic)
local E = require(Shared.Config.Economy)
local S = require(Shared.Config.Students)
local F = require(Shared.Formulas)
local L = require(Shared.Lang)
local Props = require(Shared.Props)
local State = require(script.Parent.State)
local Rigs = require(script.Parent.Rigs)
local U = require(script.Parent.UI)
local M = {}
export type Plot = {
	i: number, cf: CFrame, view: any, folder: Folder, near: boolean, moving: boolean, key: string, items: { [string]: { model: Model, p: any } }, rigs: { [string]: any }, order: { string },
	spin: { any }, float: { any }, nodes: { [string]: { model: Model, node: any, parts: { BasePart }, signs: { TextLabel }, hidden: boolean? } }, ground: Folder?, groundKey: string, walkers: { any }, fades: { [string]: number },
}
local root = Instance.new("Folder")
root.Name = "DosenSimKampus"
root.Parent = workspace
M.Plots = {} :: { [number]: Plot }
for i, cf in W.Plots do
	local f = Instance.new("Folder")
	f.Name = "Kampus" .. i
	f.Parent = root
	M.Plots[i] = { i = i, cf = cf, view = nil, folder = f, near = false, moving = false, key = "", items = {}, rigs = {}, order = {}, spin = {}, float = {}, nodes = {}, ground = nil, groundKey = "", walkers = {}, fades = {} }
end
local ROT = math.pi / 2
function M.itemCF(p: Plot, it: any): CFrame
	local item = Items.ById[it.itemId]
	local cf = p.cf * CFrame.new(it.x, 0.1, it.z) * CFrame.Angles(0, it.rot * ROT, 0)
	if item and item.layer == "wall" then
		cf = cf * CFrame.new(0, 0, -item.d)
	elseif item and item.layer == "ceil" then
		cf = cf * CFrame.new(0, -0.3, 0)
	end
	return cf
end
local function style(kind: string, id: string): any
	for _, s in Items.Styles[kind] do
		if s[1] == id then
			return s
		end
	end
	return Items.Styles[kind][1]
end
local function track(p: Plot, m: Model)
	for _, part in m:GetChildren() do
		if part:IsA("BasePart") then
			if part.Name == "spin" then
				table.insert(p.spin, { part, part.CFrame, m.WorldPivot })
			elseif part.Name == "float" then
				table.insert(p.float, { part, part.CFrame, math.random() * 6 })
			end
		end
	end
end
-- Potongan bangunan beterbangan dari atas dan menyusun diri
local function assemble(parts: { BasePart }, done: () -> ())
	local gap = math.min(0.035, 1.1 / math.max(1, #parts))
	for i, part in parts do
		local goal, tr = part.CFrame, part.Transparency
		part.CFrame = goal * CFrame.Angles(0, 0.5, 0) + Vector3.new(0, 13, 0)
		part.Transparency = 1
		TweenService:Create(part, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, i * gap), { CFrame = goal, Transparency = tr }):Play()
	end
	task.delay(#parts * gap + 0.45, done)
end
local function dropIn(m: Model, target: CFrame)
	local parts = {}
	for _, x in m:GetChildren() do
		if x:IsA("BasePart") then
			table.insert(parts, x)
		end
	end
	assemble(parts, function()
		State.fire("dropped", target.Position)
	end)
end
local function makeItem(id: string, cf: CFrame): Model
	local item = Items.ById[id]
	local m = Props.model(id, cf, { collide = item ~= nil and item.layer == "floor" and item.kind ~= "seat", shadow = item == nil or item.layer ~= "ceil" })
	m.WorldPivot = cf
	return m
end
local function paint(p: Plot, part: BasePart)
	local v = p.view
	local st = nil
	if part.Name == "floor" then
		st = if v.built.lantai_keramik then style("floor", v.styles.floor) else { "", "", "", "B9B4AA", "Concrete" }
	elseif part.Name == "wall" then
		st = if v.built.cat_dinding then style("wall", v.styles.wall) else { "", "", "", "D9CDB8", "Concrete" }
	elseif part.Name == "roof" then
		st = style("roof", v.styles.roof)
	end
	if st then
		part.Color = Props.color(st[4])
		part.Material = (Enum.Material :: any)[st[5]]
	end
end
local function signText(p: Plot, node: any): string
	if node.zone == "utama" then
		return string.upper(L.pick(F.stage(p.view.acc).name)) .. "\n" .. p.view.name
	elseif node.id == "lapangan_dasar" then
		return ""
	end
	return string.upper(L.pick(Map.Zone[node.zone].name))
end
-- Gedung utama hanya memakai atap terakhir yang dibeli
local SHELLS = { "m_atap", "b_ruko", "b_sekolah", "b_institut", "b_universitas", "b_unggulan", "b_legenda" }
local ON_RUKO = { neon_atap = true, papan_nama = true, balkon = true }
local function wanted(p: Plot): { [string]: boolean }
	local v = p.view
	local out: { [string]: boolean } = {}
	local shell = ""
	for _, id in SHELLS do
		if v.built[id] then
			shell = id
		end
	end
	for id in v.built do
		local node = Map.ById[id]
		if node and node.kind ~= "efek" and (p.near or node.kind == "gedung") then
			out[id] = true
		end
	end
	for _, id in SHELLS do
		if id ~= shell then
			out[id] = nil :: any
		end
	end
	if shell ~= "b_ruko" then
		for id in ON_RUKO do
			out[id] = nil :: any
		end
	end
	return out
end
local function buildNode(p: Plot, id: string, animate: boolean)
	local node = Map.ById[id]
	local m = Instance.new("Model")
	m.Name = id
	local solid = not node.upper and not node.ceil and not node.wall
	local rec = { model = m, node = node, parts = {} :: { BasePart }, signs = {} :: { TextLabel } }
	for _, a in node.at do
		local ox, oz = a[1], a[2]
		local item = Items.ById[node.model]
		local soft = item ~= nil and item.layer == "rug"
		local cf = p.cf * CFrame.new(ox, (a[4] or 0) + (if node.kind == "gedung" then 0 else 0.12), oz) * CFrame.Angles(0, (a[3] or 0) * ROT, 0)
		local sub = Instance.new("Model")
		sub.WorldPivot = cf
		for _, part in Props.parts(node.model, cf, { collide = solid and not soft, shadow = not node.ceil, scale = node.scale, parent = sub }) do
			paint(p, part)
			table.insert(rec.parts, part)
			if part.Name == "sign" then
				local sg = U.new("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 24, LightInfluence = 0, Parent = part })
				table.insert(rec.signs, U.text(signText(p, node), 60, { Size = UDim2.fromScale(0.94, 0.86), Position = UDim2.fromScale(0.03, 0.07), TextScaled = true, TextColor3 = U.C.yellow, TextXAlignment = Enum.TextXAlignment.Center, Parent = sg }))
			end
		end
		sub.Parent = m
		track(p, sub)
	end
	m.Parent = p.folder
	p.nodes[id] = rec
	if animate then
		local z = Map.Zone[node.zone]
		assemble(rec.parts, function()
			State.fire("dropped", (p.cf * CFrame.new(if node.kind == "gedung" then Vector3.new(z.x, 1, z.z + z.hz) else Vector3.new(node.at[1][1], 1, node.at[1][2]))).Position)
		end)
	end
end
-- Tanah tiap zona: terkunci, siap dibangun, atau sudah berdiri + jalan setapak
local function buildGround(p: Plot)
	local v = p.view
	local desks = 0
	for _, k in Work.OrderList do
		desks += if v.level >= Work.Orders[k].level then 1 else 0
	end
	local bits = { tostring(v.acc), tostring(p.near), tostring(L.en), tostring(desks) }
	for _, z in Map.Zones do
		table.insert(bits, if v.built[z.id .. "_dasar"] then "1" else "0")
	end
	local key = table.concat(bits, "|")
	if key == p.groundKey then
		return
	end
	p.groundKey = key
	if p.ground then
		p.ground:Destroy()
	end
	local g = Instance.new("Folder")
	g.Name = "Lahan"
	local function slab(cf: CFrame, size: Vector3, color: string, mat: Enum.Material)
		local b = Instance.new("Part")
		b.Anchored, b.CanTouch, b.CanQuery, b.CastShadow = true, false, false, false
		b.CanCollide = false
		b.Size, b.CFrame, b.Color, b.Material = size, cf, Props.color(color), mat
		b.TopSurface = Enum.SurfaceType.Smooth
		b.Parent = g
	end
	-- lantai awal gedung utama selalu ada
	for _, part in Props.parts("m_lantai", p.cf, { collide = true, parent = g }) do
		paint(p, part)
	end
	local desk = Props.model("loket", p.cf * CFrame.new(W.Kasir), { collide = true })
	desk.Parent = g
	local function label(m: Model, text: string)
		local part = m:FindFirstChild("sign") :: BasePart?
		if part then
			local sg = U.new("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 30, LightInfluence = 0, Parent = part })
			U.text(text, 40, { Size = UDim2.fromScale(0.92, 0.84), Position = UDim2.fromScale(0.04, 0.08), TextScaled = true, TextColor3 = U.C.yellow, TextXAlignment = Enum.TextXAlignment.Center, Parent = sg })
		end
	end
	label(desk, L.t("LAYANAN MAHASISWA", "STUDENT SERVICES"))
	if p.near then
		for i, k in Work.OrderList do
			if i <= desks then
				Props.model("st_" .. k, p.cf * CFrame.new(W.Stations[k]), { collide = true }).Parent = g
			end
		end
		Props.model("meja_riset", p.cf * CFrame.new(W.Research), { collide = true }).Parent = g
		Props.model("papan_lowongan", p.cf * CFrame.new(W.JobBoard) * CFrame.Angles(0, math.pi, 0), { collide = true }).Parent = g
	end
	for _, e in Map.Paths do
		local a, b = Map.Walk[e[1]], Map.Walk[e[2]]
		if e[1] ~= 1 and v.acc >= math.max(a[3], b[3]) then
			local pa, pb = Vector3.new(a[1], 0, a[2]), Vector3.new(b[1], 0, b[2])
			slab(p.cf * CFrame.lookAt((pa + pb) / 2, pb) * CFrame.new(0, 0.03, 0), Vector3.new(5, 0.12, (pa - pb).Magnitude + 5), "EAD9B5", Enum.Material.Concrete)
		end
	end
	for _, z in Map.Zones do
		if z.id ~= "utama" and not v.built[z.id .. "_dasar"] then
			local open = v.acc >= z.stage
			local cf = p.cf * CFrame.new(z.x, 0, z.z)
			slab(cf * CFrame.new(0, 0.04, 0), Vector3.new(z.hx * 2, 0.14, z.hz * 2), if open then "C9A06A" else "6FAF50", if open then Enum.Material.Ground else Enum.Material.Grass)
			if p.near then
				local sign = Props.model("tanda_zona", cf * CFrame.new(0, 0, z.hz - 4), { scale = 1.5 })
				sign.Parent = g
				local scr = sign:FindFirstChild("screen") :: BasePart
				local sg = U.new("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 30, LightInfluence = 0, Parent = scr })
				local need = if z.stage > 0 then E.Stages[z.stage].need.grade else ""
				U.text(z.icon .. " " .. L.pick(z.name) .. "\n" .. (if open then L.t("Siap dibangun!", "Ready to build!") else "🔒 " .. L.t("Akreditasi ", "Accreditation ") .. need), 40, { Size = UDim2.fromScale(0.94, 0.9), Position = UDim2.fromScale(0.03, 0.05), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, Parent = sg })
				for _, x in { -1, 1 } do
					Props.model("pagar_proyek", cf * CFrame.new(x * (z.hx - 5), 0, z.hz - 1), {}).Parent = g
				end
			end
		end
	end
	g.Parent = p.folder
	p.ground = g
end
local function clearDetail(p: Plot)
	for _, it in p.items do
		it.model:Destroy()
	end
	for _, r in p.rigs do
		Rigs.destroy(r)
	end
	for _, w in p.walkers do
		Rigs.destroy(w.rig)
	end
	p.items, p.rigs, p.order, p.spin, p.float, p.walkers = {}, {}, {}, {}, {}, {}
	for id, rec in p.nodes do
		rec.model:Destroy()
	end
	p.nodes = {}
end
local function fits(p: Plot, l: Vector3, z: any, m: number): boolean
	return math.abs(l.X - z.x) < z.hx + m and math.abs(l.Z - z.z) < z.hz + m
end
-- Mahasiswa yang berkeliling kampus lewat jalan setapak
local function walkPoint(p: Plot, from: number, prev: number): number
	local options = {}
	for _, e in Map.Paths do
		local to = if e[1] == from then e[2] elseif e[2] == from then e[1] else nil
		if to and p.view.acc >= Map.Walk[to][3] then
			table.insert(options, to)
			if to ~= prev then
				table.insert(options, to)
				table.insert(options, to)
			end
		end
	end
	return if #options > 0 then options[math.random(#options)] else from
end
local function refreshWalkers(p: Plot)
	local lite = State.data and State.data.settings.lite
	local mine = State.data and State.data.plot == p.i
	local want = if not p.near or lite then 0 elseif mine then math.min(10, 2 + p.view.acc * 2) else 2
	while #p.walkers > want do
		Rigs.destroy(table.remove(p.walkers).rig)
	end
	while #p.walkers < want do
		local pool = if math.random() < 0.6 then S.ByRarity.reguler else S.ByRarity.rajin
		local from = if math.random() < 0.5 then 2 else 3
		local r = Rigs.new(pool[math.random(#pool)].id, nil, p.cf, p.folder, "jalan")
		table.insert(p.walkers, { rig = r, a = from, b = walkPoint(p, from, 0), k = math.random(), speed = 5 + math.random() * 2, side = math.random() * 3 - 1.5 })
	end
end
local function sync(p: Plot, animate: boolean)
	local v = p.view
	if not v or not v.owner then
		return
	end
	buildGround(p)
	-- ganti cat berlaku untuk bagian yang sudah berdiri
	local key = table.concat({ v.styles.floor, v.styles.wall, v.styles.roof, tostring(v.built.cat_dinding), tostring(v.built.lantai_keramik), v.acc, tostring(L.en) }, "|")
	if key ~= p.key then
		p.key = key
		for _, rec in p.nodes do
			for _, part in rec.parts do
				paint(p, part)
			end
			for _, t in rec.signs do
				t.Text = signText(p, rec.node)
			end
		end
		if p.ground then
			for _, part in p.ground:GetChildren() do
				if part:IsA("BasePart") then
					paint(p, part)
				end
			end
		end
	end
	local want = wanted(p)
	for id, rec in p.nodes do
		if not want[id] then
			rec.model:Destroy()
			p.nodes[id] = nil
		end
	end
	for id in want do
		if not p.nodes[id] then
			buildNode(p, id, animate)
		end
	end
	if not p.near then
		return
	end
	refreshWalkers(p)
	local seen = {}
	local count: { [string]: number } = {}
	local seatsCF = {}
	for _, it in v.layout do
		local base = it.itemId .. "@" .. it.x .. "," .. it.z .. "," .. it.rot
		count[base] = (count[base] or 0) + 1
		local key = base .. "#" .. count[base]
		seen[key] = true
		if it.itemId == "seat" then
			table.insert(seatsCF, M.itemCF(p, it))
		end
		if not p.items[key] then
			local cf = M.itemCF(p, it)
			local m = makeItem(it.itemId, cf)
			m.Parent = p.folder
			p.items[key] = { model = m, p = it }
			track(p, m)
			if animate and not State.building then
				dropIn(m, cf)
			end
		end
	end
	for key, it in p.items do
		if not seen[key] then
			it.model:Destroy()
			p.items[key] = nil
		end
	end
	for _, list in { p.spin, p.float } do
		for i = #list, 1, -1 do
			if not list[i][1].Parent or not list[i][1]:IsDescendantOf(workspace) then
				table.remove(list, i)
			end
		end
	end
	-- mahasiswa duduk sesuai urutan kursi
	local alive = {}
	p.order = {}
	for i, st in v.students do
		local seat = seatsCF[i]
		if seat then
			local cf = seat * CFrame.new(0, 2.35, 0.7)
			local key = st.id .. (st.m or "")
			alive[key] = true
			local r: any = p.rigs[key]
			if not r then
				r = Rigs.new(st.c, st.m, cf, p.folder, if i % 3 == 0 then "menulis" else "duduk")
				p.rigs[key] = r
				if animate then
					Rigs.anim(r, "sorak", 1.4)
				end
			end
			r.root = cf
			r.home = cf
			r.id = st.id
			r.index = i
			p.order[i] = key
			-- tanda siap wisuda
			if st.r and not r.ready then
				local topi = Props.parts("g_topi_toga", CFrame.new(), { parent = r.model })
				local off = Props.offsets("g_topi_toga")
				for k, part in topi do
					table.insert(r.parts, part)
					table.insert(r.bones, 2)
					table.insert(r.offs, CFrame.new(0, 1.35, 0) * off[k])
				end
				r.ready = true
			end
		end
	end
	for key, r in p.rigs do
		if not alive[key] then
			Rigs.destroy(r)
			p.rigs[key] = nil
		end
	end
end
function M.rig(plot: number, id: string): any
	local p = M.Plots[plot]
	for _, r in p.rigs do
		if (r :: any).id == id then
			return r
		end
	end
	return nil
end
function M.cheer(plot: number, dur: number?)
	for _, r in M.Plots[plot].rigs do
		Rigs.anim(r, "sorak", (dur or 1.2) + math.random() * 0.4)
	end
end
function M.update(view: any)
	local p = M.Plots[view.plot]
	local first = p.view == nil
	State.views[view.plot] = if view.owner then view else nil
	if not view.owner then
		clearDetail(p)
		if p.ground then
			p.ground:Destroy()
			p.ground = nil
		end
		p.groundKey, p.view, p.near = "", nil, false
		State.fire("views")
		return
	end
	p.view = view
	if first and State.data and State.data.plot == p.i then
		p.near = true
	end
	sync(p, not first and view.owner == Players.LocalPlayer.UserId)
	State.fire("views")
end
function M.mine(): Plot?
	return if State.data then M.Plots[State.data.plot] else nil
end
-- Siapa yang menghalangi pandangan: atap, lantai atas, dan lampu disembunyikan saat pemain di dalam gedungnya
local function setHidden(rec: any, on: boolean)
	if rec.hidden == on then
		return
	end
	rec.hidden = on
	for _, u in rec.parts do
		u.LocalTransparencyModifier = if on then 1 else 0
		local g = u:FindFirstChildOfClass("SurfaceGui")
		if g then
			g.Enabled = not on
		end
	end
end
local eraseT = 0
RunService.Heartbeat:Connect(function(dt)
	eraseT += dt
	if eraseT < 0.15 then
		return
	end
	eraseT = 0
	local cam = workspace.CurrentCamera
	local char = Players.LocalPlayer.Character
	local pos = if char and char.PrimaryPart then char.PrimaryPart.Position else cam.CFrame.Position
	local lite = State.data and State.data.settings.lite
	for _, p in M.Plots do
		if not p.view then
			continue
		end
		local lc = p.cf:PointToObjectSpace(pos)
		local lp = p.cf:PointToObjectSpace(cam.CFrame.Position)
		local dx = math.max(0, math.abs(lc.X) - W.PlotHalfX)
		local dz = math.max(0, W.PlotBack - lc.Z, lc.Z - W.PlotFront)
		local dist = math.sqrt(dx * dx + dz * dz)
		local mine = State.data and State.data.plot == p.i
		local near = mine or dist < (if p.near then 62 else 45) * (if lite then 0.5 else 1)
		if near ~= p.near then
			p.near = near
			if not near then
				clearDetail(p)
			end
			sync(p, false)
			State.fire("near", p.i)
		end
		if not near then
			continue
		end
		local building = mine and State.building
		local class = State.inClass and State.classPlot == p.i
		for _, rec in p.nodes do
			local node = rec.node
			if node.upper or node.ceil then
				local z = Map.Zone[node.zone]
				local inside = fits(p, lc, z, 0.5) and lc.Y < 14
				local peek = fits(p, lp, z, 1) and lp.Y < 40
				local hide = (node.zone == "utama" and (building or class)) or inside or (node.upper and peek)
				if node.ceil and not building and not class then
					-- lampu dan kipas tetap terlihat selama kamera berada di bawahnya
					hide = lp.Y > 8.5 and (inside or peek)
				end
				setHidden(rec, hide == true)
			end
		end
	end
end)
local poseAcc = 0
RunService.PreRender:Connect(function(dt)
	poseAcc += dt
	local lite = State.data and State.data.settings.lite
	if poseAcc < (if lite then 1 / 20 else 1 / 40) then
		return
	end
	poseAcc = 0
	local t = os.clock()
	Rigs.begin()
	local char = Players.LocalPlayer.Character
	local pos = if char and char.PrimaryPart then char.PrimaryPart.Position else Vector3.zero
	for _, p in M.Plots do
		if p.near then
			local mine = State.data and State.data.plot == p.i
			if mine or (not lite and true) or State.classPlot == p.i then
				for _, r in p.rigs do
					if p.moving and not r.hidden then
						-- Olahraga: berlari mengelilingi ruangan
						local a = t * 0.55 + (r :: any).index * 1.7
						local ring = 5 + ((r :: any).index * 3.7) % 13
						local cf = p.cf * CFrame.new(math.cos(a) * ring, 2.15, -8 + math.sin(a) * ring * 0.62)
						local nx = p.cf * CFrame.new(math.cos(a + 0.1) * ring, 2.15, -8 + math.sin(a + 0.1) * ring * 0.62)
						r.root = if r.anim == "lari" then CFrame.lookAt(cf.Position, nx.Position) else (r.stop or CFrame.lookAt(cf.Position, (p.cf * CFrame.new(0, 2.15, -30)).Position))
						if r.anim == "lari" then
							r.stop = nil
						elseif not r.stop then
							r.stop = CFrame.lookAt(cf.Position, (p.cf * CFrame.new(0, 2.15, -30)).Position)
						end
					end
					Rigs.pose(r, t)
				end
				for _, w in p.walkers do
					local a, b = Map.Walk[w.a], Map.Walk[w.b]
					local pa, pb = Vector3.new(a[1], 2.15, a[2]), Vector3.new(b[1], 2.15, b[2])
					local len = (pb - pa).Magnitude
					w.k += (t - (w.t or t)) * w.speed / math.max(len, 1)
					w.t = t
					if w.k >= 1 or len < 1 then
						local nx = walkPoint(p, w.b, w.a)
						w.a, w.b, w.k = w.b, nx, 0
					else
						w.rig.root = p.cf * CFrame.lookAt(pa, pb) * CFrame.new(w.side, 0, -len * w.k)
						Rigs.pose(w.rig, t)
					end
				end
				for _, s in p.spin do
					s[1].CFrame = s[3] * CFrame.Angles(0, t * 4, 0) * s[3]:ToObjectSpace(s[2])
				end
				for _, s in p.float do
					s[1].CFrame = s[2] + Vector3.new(0, math.sin(t * 1.6 + s[3]) * 0.35, 0)
				end
			end
		end
	end
	State.fire2(t)
	Rigs.flush()
end)
function M.setMoving(plot: number, on: boolean)
	local p = M.Plots[plot]
	p.moving = on
	for _, it in p.items do
		if it.p.itemId == "seat" then
			it.model.Parent = if on then nil else p.folder
		end
	end
	for _, r in p.rigs do
		r.base = if on then "lari" else (if (r :: any).index % 3 == 0 then "menulis" else "duduk")
		Rigs.anim(r, r.base)
		if not on then
			r.root = (r :: any).home
		end
	end
end
return M
