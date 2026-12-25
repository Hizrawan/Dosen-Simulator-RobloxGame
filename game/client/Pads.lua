--!strict
-- Tombol bangun di lantai, loket uang, papan target, bangku tunggu, papan peringkat, dan siluet benda berikutnya.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local W = require(Shared.Config.World)
local Map = require(Shared.Config.Campus)
local Net = require(Shared.Net)
local F = require(Shared.Formulas)
local S = require(Shared.Config.Students)
local L = require(Shared.Lang)
local Props = require(Shared.Props)
local U = require(script.Parent.UI)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Fx = require(script.Parent.Fx)
local Panels = require(script.Parent.Panels)
local Campus = require(script.Parent.CampusView)
local M = {}
local C = U.C
local folder = Instance.new("Folder")
folder.Name = "DosenSimTombol"
folder.Parent = workspace
local pads: { [string]: any } = {}
local target: any = nil
local kasir: any = nil
local ghost: Model? = nil
local ghostKey = ""
local built = 0
local function pad(id: string, at: Vector3, color: Color3): any
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.4, 5.4, 5.4)
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	local base = W.Plots[State.data.plot] * CFrame.new(at + Vector3.new(0, 0.28, 0))
	p.CFrame = base * CFrame.Angles(0, 0, math.pi / 2)
	p.Parent = folder
	local rim = p:Clone()
	rim.Size = Vector3.new(0.3, 6.2, 6.2)
	rim.Color = C.white
	rim.Parent = folder
	-- jangkar tegak: offset billboard mengikuti rotasi part, sedangkan tombolnya silinder rebah
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.Transparency = true, false, false, false, 1
	anchor.Size = Vector3.one
	anchor.CFrame = base * CFrame.new(0, 3.2, 0)
	anchor.Parent = folder
	local bb = U.new("BillboardGui", { Size = UDim2.fromScale(7.6, 3.4), MaxDistance = 95, LightInfluence = 0, Adornee = anchor, Parent = U.World })
	local function line(y: number, h: number, col: Color3)
		local l = U.text("", 20, { Size = UDim2.fromScale(1, h), Position = UDim2.fromScale(0, y), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = col, Parent = bb })
		U.new("UIStroke", { Thickness = 2.5, Color = C.ink, Parent = l })
		return l
	end
	-- muncul dengan pantulan supaya tombol baru menarik perhatian
	p.Size = Vector3.new(0.4, 0.5, 0.5)
	U.tween(p, 0.45, { Size = Vector3.new(0.4, 5.4, 5.4) }, Enum.EasingStyle.Back)
	return { id = id, part = p, rim = rim, anchor = anchor, bb = bb, base = base, color = color, title = line(0, 0.36, C.white), price = line(0.36, 0.38, C.yellow), sub = line(0.75, 0.25, C.paper2), at = at, cost = 0, max = false }
end
local function drop(id: string)
	local p = pads[id]
	if p then
		for _, x in { p.part, p.rim, p.anchor, p.bb } do
			x:Destroy()
		end
		pads[id] = nil
	end
end
local function surface(part: BasePart): SurfaceGui
	return U.new("SurfaceGui", { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0, Parent = part })
end
local function setup()
	built = State.data.plot
	local cf = W.Plots[built]
	pads.kursi = pad("kursi", W.SeatPad, C.blue)
	pads.kasir = pad("kasir", W.KasirPad, C.yellow)
	kasir = { stacks = {} }
	for i = 1, 24 do
		local row = (i - 1) % 6
		local m = Props.model("uang_ikat", cf * CFrame.new(W.Kasir + Vector3.new(-2.4 + row * 0.95, 3.8 + (i - 1) // 6 * 0.5, 0.7)) * CFrame.Angles(0, math.pi / 2, 0) , { scale = 0.72 })
		kasir.stacks[i] = m
	end
	local t = Props.model("papan_target", cf * CFrame.new(W.Target) * CFrame.Angles(0, math.pi, 0), { collide = true })
	t.Parent = folder
	Props.model("bangku_tunggu", cf * CFrame.new(W.Bench), { collide = true }).Parent = folder
	local scr = t:FindFirstChild("screen") :: BasePart
	local sg = surface(scr)
	target = { title = U.text("", 26, { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 4), TextXAlignment = Enum.TextXAlignment.Center, Parent = sg }), lines = {} }
	for i = 1, 3 do
		target.lines[i] = U.text("", 24, { Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(14, 10 + i * 36), Parent = sg })
	end
	target.next = U.text("", 19, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 148), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.purple, Parent = sg })
end
local function money()
	local d = State.data
	if not d or not kasir or not pads.kasir then
		return
	end
	local p = pads.kasir
	local auto = d.staff.bendahara
	p.title.Text = L.t("Loket Pembayaran", "Cash Booth")
	p.price.Text = if auto then L.t("Otomatis", "Automatic") else L.rp(State.bank)
	p.sub.Text = if auto then "💰" else L.t("Injak untuk ambil", "Step to collect")
	-- tumpukan uang membesar sesuai menit pemasukan yang belum diambil
	local n = if auto or State.bank < 1 then 0 else math.clamp(math.ceil(State.bank / math.max(1, State.income) / 5), 1, 24)
	for i, m in kasir.stacks do
		m.Parent = if i <= n then folder else nil
	end
end
local function refresh()
	local d = State.data
	if built == 0 then
		setup()
	end
	local stage = F.stage(d.acc)
	local k = pads.kursi
	k.max = d.seats >= d.maxSeats
	k.cost = d.seatCost
	k.title.Text = L.t("Kursi baru", "New seat")
	k.price.Text = if k.max then "MAX" else L.rp(k.cost)
	k.sub.Text = d.seats .. "/" .. d.maxSeats
	local open: { [string]: boolean } = {}
	for _, n in Map.available(d.built, d.acc) do
		open[n.id] = true
		local p = pads[n.id]
		if not p then
			p = pad(n.id, n.pad, if n.kind == "gedung" then C.orange else C.green)
			pads[n.id] = p
			p.node = n
		end
		p.cost = Map.cost(n)
		p.title.Text = L.pick(n.name)
		p.price.Text = L.rp(p.cost)
		p.sub.Text = L.t("+9% pemasukan", "+9% income")
	end
	for id, p in pads do
		if p.node and not open[id] then
			drop(id)
		end
	end
	money()
	local need = stage.need
	if need then
		target.title.Text = L.t("AKREDITASI ", "ACCREDITATION ") .. string.upper(need.grade)
		target.next.Text = "→ " .. L.pick(require(Shared.Config.Economy).Stages[d.acc + 2].name)
		for i, q in { { State.cash >= need.cost, L.rp(State.cash) .. " / " .. L.rp(need.cost) }, { d.grads >= need.grads, L.t("Wisuda ", "Graduates ") .. d.grads .. " / " .. need.grads }, { d.campusLevel >= need.level, L.t("Bangunan ", "Built ") .. d.campusLevel .. " / " .. need.level } } do
			target.lines[i].Text = (if q[1] then "✅ " else "⬜ ") .. (q[2] :: string)
		end
	else
		target.title.Text = "👑 " .. L.t("KAMPUS INTERNASIONAL", "INTERNATIONAL CAMPUS")
		target.next.Text = ""
		target.lines[1].Text = "🏗️ " .. d.campusLevel .. " / " .. stage.maxLevel
		target.lines[2].Text, target.lines[3].Text = "", ""
	end
end
-- siluet bagian yang tombolnya paling dekat dengan pemain
local function preview(p: any)
	local key = if p and p.node and p.node.kind ~= "efek" then p.id else ""
	if key == ghostKey then
		return
	end
	ghostKey = key
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
	if key ~= "" then
		local m = Instance.new("Model")
		for _, a in p.node.at do
			Props.parts(p.node.model, W.Plots[built] * CFrame.new(a[1], (a[4] or 0) + 0.1, a[2]) * CFrame.Angles(0, (a[3] or 0) * math.pi / 2, 0), { override = "7FD8FF", material = Enum.Material.ForceField, shadow = false, scale = p.node.scale, parent = m })
		end
		m.Parent = folder
		ghost = m
	end
end
local statues: { [number]: Model } = {}
local function statuesUpdate()
	for i = 1, 8 do
		local v = State.views[i]
		local want = v ~= nil and v.rank >= 100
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
	local title = { wisuda = L.t("🎓 TOTAL WISUDA", "🎓 TOP GRADUATES"), level = L.t("⭐ LEVEL DOSEN", "⭐ CAREER LEVEL"), langka = L.t("❖ TERLANGKA MINGGU INI", "❖ RAREST THIS WEEK"), suka = L.t("❤️ KAMPUS TERSUKA", "❤️ MOST LIKED") }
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
-- Tombol yang sebaiknya dituju: yang termurah
function M.nextPad(): any
	local best: any = nil
	for _, p in pads do
		if p.node and (not best or p.cost < best.cost) then
			best = p
		end
	end
	return best
end
function M.padPosition(kind: string): Vector3
	if kind == "kasir" then
		return (W.Plots[State.data.plot] * CFrame.new(W.KasirPad)).Position
	end
	local p = M.nextPad()
	return if p then p.base.Position else (W.Plots[State.data.plot] * CFrame.new(W.SeatPad)).Position
end
local lastCollect = 0
local function collect()
	if os.clock() - lastCollect < 0.6 or State.bank < 1 or State.data.staff.bendahara then
		return
	end
	lastCollect = os.clock()
	local ok, n = Net.fn("Collect"):InvokeServer()
	if ok then
		State.bank = 0
		money()
		Audio.play("uang")
		Fx.coins(math.clamp(6 + math.floor(math.log10(n) * 2), 6, 20), workspace.CurrentCamera.ViewportSize / 2)
		Fx.float(pads.kasir.base.Position + Vector3.new(0, 4, 0), "+" .. L.rp(n), C.green, 34)
	end
end
function M.init()
	State.on("data", refresh)
	State.on("tick", money)
	State.on("views", statuesUpdate)
	State.on("world", boards)
	State.on("dropped", function(pos: Vector3)
		Fx.dust(pos)
		Fx.burst(pos + Vector3.new(0, 2, 0), "FFD23F", 16, 12, 0.7)
	end)
	State.on("bought", function(id: string, node: any, streak: number)
		local p = pads[id]
		local at = if node then (W.Plots[State.data.plot] * CFrame.new(node.pad)).Position else (W.Plots[State.data.plot] * CFrame.new(W.SeatPad)).Position
		if p then
			U.tween(p.part, 0.07, { CFrame = p.base * CFrame.new(0, -0.18, 0) * CFrame.Angles(0, 0, math.pi / 2) })
			task.delay(0.12, function()
				if p.part.Parent then
					U.tween(p.part, 0.2, { CFrame = p.base * CFrame.Angles(0, 0, math.pi / 2) }, Enum.EasingStyle.Back)
				end
			end)
		end
		-- uang terbang dari pemain ke tombol
		local char = Players.LocalPlayer.Character
		local from = if char and char.PrimaryPart then char.PrimaryPart.Position + Vector3.new(0, 2, 0) else at
		for i = 1, 4 do
			task.delay(i * 0.05, function()
				Fx.throw("koin", from, at, function() end)
			end)
		end
		Audio.play("dung", streak)
		Campus.cheer(State.data.plot, 0.9)
		if node and node.kind == "gedung" then
			Audio.play("level")
			Fx.confetti(60)
			task.delay(0.9, function()
				Fx.shake(0.5, 0.35)
			end)
			U.toast("🏗️ " .. L.pick(node.name) .. "!", C.orange)
		end
	end)
	local standing, since, wait_ = "", 0, 0.3
	local labels = true
	RunService.Heartbeat:Connect(function()
		local d = State.data
		if not d or built == 0 then
			return
		end
		local show = not (State.inClass or State.building or State.cutscene or State.photo)
		if show ~= labels then
			labels = show
			folder.Parent = if show then workspace else nil
			for _, p in pads do
				p.bb.Enabled = show
			end
		end
		if not show then
			preview(nil)
			return
		end
		local char = Players.LocalPlayer.Character
		local root = char and char.PrimaryPart
		local t = os.clock()
		local on: any, close: any, cd = nil, nil, 17
		for _, p in pads do
			local afford = p.id == "kasir" or (not p.max and State.cash >= p.cost)
			p.part.Color = if afford then p.color:Lerp(C.white, 0.12 + 0.12 * math.sin(t * 5)) else C.gray
			p.price.TextColor3 = if afford or p.max then C.yellow else Color3.fromHex("FF8A80")
			if root then
				local q = root.Position - p.base.Position
				local dist = Vector3.new(q.X, 0, q.Z).Magnitude
				if q.Y < 8 then
					if dist < 3.2 then
						on = p
					end
					if p.node and dist < cd then
						close, cd = p, dist
					end
				end
			end
		end
		preview(close)
		if on then
			if on.id == "kasir" then
				task.spawn(collect)
			elseif standing ~= on.id then
				standing, since, wait_ = on.id, t, 0.25
			elseif t - since > wait_ and not on.max and State.cash >= on.cost then
				since, wait_ = t, 0.4
				task.spawn(Panels.buy, on.id)
			end
		else
			standing = ""
		end
	end)
end
return M
