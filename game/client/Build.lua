--!strict
-- Mode Tata: kamera atas, geser, putar, simpan ke gudang, urungkan 10 langkah.
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E = require(Shared.Config.Economy)
local Items = require(Shared.Config.Items)
local W = require(Shared.Config.World)
local Rules = require(Shared.BuildRules)
local F = require(Shared.Formulas)
local L = require(Shared.Lang)
local Net = require(Shared.Net)
local Props = require(Shared.Props)
local U = require(script.Parent.UI)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Campus = require(script.Parent.CampusView)
local M = {}
local sel: any = nil -- {id, x, z, rot, index, ghost, ok}
local undo: { () -> boolean } = {}
local focus = Vector3.new(0, 0, -4)
local zoom = 62
local ui: any = nil
local dragging, panning = false, false
local last = Vector2.zero
local tab = "gudang"
local refresh: () -> ()
local function plotCF(): CFrame
	return W.Plots[State.data.plot]
end
local function ground(screen: Vector2): Vector3?
	local ray = (workspace.CurrentCamera :: Camera):ViewportPointToRay(screen.X, screen.Y)
	if math.abs(ray.Direction.Y) < 1e-3 then
		return nil
	end
	local t = -ray.Origin.Y / ray.Direction.Y
	local hit: Vector3 = plotCF():PointToObjectSpace(ray.Origin + ray.Direction * t)
	return hit
end
local function clearSel()
	if sel then
		sel.ghost:Destroy()
		if sel.box then
			sel.box:Destroy()
		end
		if sel.original then
			for _, p in sel.original:GetDescendants() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = 0
				end
			end
		end
	end
	sel = nil
end
local function updateGhost()
	if not sel then
		return
	end
	local item = Items.ById[sel.id]
	sel.x, sel.z, sel.rot = Rules.snap(item, sel.x, sel.z, sel.rot)
	local ok, why = Rules.check(State.data.layout, sel.id, sel.x, sel.z, sel.rot, sel.index)
	sel.ok, sel.why = ok, why
	local p = Campus.Plots[State.data.plot]
	sel.ghost:PivotTo(Campus.itemCF(p, { itemId = sel.id, x = sel.x, z = sel.z, rot = sel.rot }) * CFrame.new(0, 0.15, 0))
	local r = Rules.rect(item, sel.x, sel.z, sel.rot)
	sel.box.Size = Vector3.new(r.x1 - r.x0, 0.2, r.z1 - r.z0)
	sel.box.CFrame = plotCF() * CFrame.new((r.x0 + r.x1) / 2, 0.35, (r.z0 + r.z1) / 2)
	sel.box.Color = if ok then U.C.green else U.C.red
	if ui then
		ui.why.Text = if ok then L.t("Boleh di sini", "Fits here") else (({ tumpuk = L.t("Menabrak benda lain", "Overlaps something"), jalur = L.t("Jalur kelas harus kosong", "Keep the class path clear"), luar = L.t("Tidak boleh di situ", "Not allowed there"), papan = L.t("Papan tulis harus terlihat", "Keep the board visible"), penuh = L.t("Sudah 150 benda", "150 item limit") } :: any)[why] or why)
		ui.why.TextColor3 = if ok then U.C.green else U.C.red
	end
end
local function select(id: string, x: number, z: number, rot: number, index: number?)
	clearSel()
	local g = Props.model(id, CFrame.new(), { shadow = false })
	g.WorldPivot = CFrame.new()
	for _, p in g:GetChildren() do
		if p:IsA("BasePart") then
			p.Transparency = math.max(p.Transparency, 0.25)
		end
	end
	g.Parent = workspace
	local box = Instance.new("Part")
	box.Anchored, box.CanCollide, box.CanQuery, box.CastShadow = true, false, false, false
	box.Material, box.Transparency = Enum.Material.Neon, 0.45
	box.Parent = workspace
	sel = { id = id, x = x, z = z, rot = rot, index = index, ghost = g, box = box, ok = false }
	if index then
		-- benda asli diredupkan selama dipindah
		local base = id .. "@" .. x .. "," .. z .. "," .. rot
		local n = 0
		for i = 1, index do
			local q = State.data.layout[i]
			if q.itemId == id and q.x == x and q.z == z and q.rot == rot then
				n += 1
			end
		end
		local it = Campus.Plots[State.data.plot].items[base .. "#" .. n]
		if it then
			sel.original = it.model
			for _, p in it.model:GetDescendants() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = 0.85
				end
			end
		end
	end
	Audio.play("kertas")
	updateGhost()
	refresh()
end
local function pushUndo(fn: () -> boolean)
	table.insert(undo, fn)
	if #undo > E.UndoSteps then
		table.remove(undo, 1)
	end
end
local function indexOf(id: string, x: number, z: number, rot: number): number?
	for i, p in State.data.layout do
		if p.itemId == id and p.x == x and p.z == z and p.rot == rot then
			return i
		end
	end
	return nil
end
local function commit()
	if not sel then
		return
	end
	if not sel.ok then
		Audio.play("salah")
		return
	end
	local s = sel
	local from = if s.index then table.clone(State.data.layout[s.index]) else nil
	local ok, why = Net.fn("PlaceItem"):InvokeServer(s.id, s.x, s.z, s.rot, s.index)
	if ok then
		Audio.play("dung")
		pushUndo(function()
			local i = indexOf(s.id, s.x, s.z, s.rot)
			if not i then
				return false
			end
			if from then
				return (Net.fn("PlaceItem"):InvokeServer(s.id, from.x, from.z, from.rot, i))
			end
			return (Net.fn("StoreItem"):InvokeServer(i))
		end)
		clearSel()
	else
		U.toast(if why == "level" then L.t("Butuh level kampus 5", "Needs campus level 5") else L.t("Belum bisa ditaruh", "Can't place that yet"), U.C.red)
	end
	refresh()
end
local function placed(id: string): number
	local n = 0
	for _, p in State.data.layout do
		if p.itemId == id then
			n += 1
		end
	end
	return n
end
local function decorPrice(minutes: number): number
	return F.minutesPrice(minutes, State.data.baseIncome, minutes * 60)
end
local function center(): (number, number)
	local g = ground(workspace.CurrentCamera.ViewportSize / 2)
	return if g then g.X else 0, if g then g.Z else 0
end
-- titik sah terdekat dari tengah layar, supaya benda baru langsung bisa ditaruh
local function spot(id: string): (number, number)
	local cx, cz = center()
	local bx, bz, best = cx, cz, math.huge
	for x = -34, 34, 2 do
		for z = -34, 34, 2 do
			local d = (x - cx) ^ 2 + (z - cz) ^ 2
			if d < best then
				local sx, sz, rot = Rules.snap(Items.ById[id], x, z, 0)
				if Rules.check(State.data.layout, id, sx, sz, rot) then
					bx, bz, best = sx, sz, d
				end
			end
		end
	end
	return bx, bz
end
local function card(parent: Instance, icon: string, name: string, sub: string, color: Color3, order: number, fn: () -> ())
	local b = U.button("", 14, U.C.paper, { Size = UDim2.fromOffset(112, 84), LayoutOrder = order, Parent = parent }, fn)
	U.frame({ Size = UDim2.new(1, -10, 0, 8), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = color, Parent = b }, { U.corner(4) })
	U.text(icon .. name, 15, { Size = UDim2.new(1, -8, 0, 40), Position = UDim2.fromOffset(4, 15), TextXAlignment = Enum.TextXAlignment.Center, Parent = b })
	U.text(sub, 14, { Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 58), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = U.C.mute, Parent = b })
end
refresh = function()
	if not ui then
		return
	end
	local d = State.data
	ui.count.Text = #d.layout .. "/" .. E.MaxPlacedItems
	ui.count.TextColor3 = if #d.layout >= E.MaxPlacedItems then U.C.red else U.C.ink
	ui.undo.Text = "↩ " .. #undo
	ui.tools.Visible = sel ~= nil
	ui.tray.Visible = sel == nil
	if sel then
		ui.name.Text = L.pick(Items.ById[sel.id].name)
		ui.store.Visible = sel.id ~= "seat"
		return
	end
	for _, c in ui.list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for k, b in ui.tabs do
		b.BackgroundColor3 = if k == tab then U.C.yellow else U.C.paper
	end
	local n = 0
	if tab == "gudang" then
		for _, item in Items.Decor do
			local left = (d.decorOwned[item.id] or 0) - placed(item.id)
			if left > 0 then
				n += 1
				card(ui.list, "", L.pick(item.name), "×" .. left, U.C.pink, n, function()
					local x, z = spot(item.id)
					select(item.id, x, z, 0)
				end)
			end
		end
		for _, item in Items.Walls do
			n += 1
			card(ui.list, "", L.pick(item.name), L.t("Gratis", "Free"), U.C.gray, n, function()
				local x, z = spot(item.id)
				select(item.id, x, z, 0)
			end)
		end
	elseif tab == "beli" then
		for _, item in Items.Decor do
			n += 1
			local price = decorPrice(item.minutes :: number)
			card(ui.list, "", L.pick(item.name), L.rp(price), if State.cash >= price then U.C.green else U.C.gray, item.minutes :: number * 100 + n, function()
				local ok, why = Net.fn("BuyDecor"):InvokeServer(item.id)
				if ok then
					Audio.play("dung")
					local x, z = spot(item.id)
					task.wait(0.35)
					select(item.id, x, z, 0)
				else
					Audio.play("salah")
					U.toast(if why == "uang" then L.t("Uang belum cukup", "Not enough cash") else L.t("Batas 20 per benda", "Limit is 20 each"), U.C.red)
				end
			end)
		end
	else
		for _, kind in { "floor", "wall", "roof" } do
			for _, s in Items.Styles[kind] do
				n += 1
				local own = d.stylesOwned[kind][s[1]] or d.passes.tema
				local on = d.styles[kind] == s[1]
				local label = ({ floor = L.t("Lantai ", "Floor "), wall = L.t("Cat ", "Paint "), roof = L.t("Atap ", "Roof ") } :: any)[kind]
				card(ui.list, "", label .. (if L.en then s[3] else s[2]), if on then "✔" elseif own then L.t("Punya", "Owned") else L.rp(decorPrice(s[6])), Props.color(s[4]), n, function()
					local ok = Net.fn("SetStyle"):InvokeServer(kind, s[1])
					Audio.play(if ok then "dung" else "salah")
					if not ok then
						U.toast(L.t("Uang belum cukup", "Not enough cash"), U.C.red)
					end
				end)
			end
		end
	end
	if n == 0 then
		U.text(L.t("Gudang kosong. Beli dekorasi!", "Storage is empty. Buy some decor!"), 18, { Size = UDim2.fromOffset(300, 60), Parent = ui.list })
	end
end
function M.exit()
	if not State.building then
		return
	end
	clearSel()
	State.building = false
	if ui then
		ui.root:Destroy()
		ui = nil
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	State.fire("hud")
end
function M.enter()
	if State.inClass or State.building or State.cutscene then
		return
	end
	if State.data.campusLevel < E.BuildModeLevel and State.data.acc == 0 then
		U.toast(L.t("Mode Tata terbuka setelah 5 bangunan", "Decorate mode unlocks after 5 builds"), U.C.orange)
		Audio.play("salah")
		return
	end
	U.close()
	State.building = true
	undo = {}
	State.fire("hud")
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	local r = U.frame({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = U.Gui })
	local top = U.frame({ Size = UDim2.fromOffset(372, 52), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0), Parent = r }, { U.corner(16), U.stroke(3) })
	U.text("🛋️ " .. L.t("Mode Tata", "Decorate"), 20, { Size = UDim2.fromOffset(150, 52), Position = UDim2.fromOffset(12, 0), Parent = top })
	local count = U.text("", 18, { Size = UDim2.fromOffset(74, 52), Position = UDim2.fromOffset(158, 0), Parent = top })
	local un = U.button("↩ 0", 18, U.C.paper2, { Size = UDim2.fromOffset(56, 40), Position = UDim2.fromOffset(234, 6), Parent = top }, function()
		local fn = table.remove(undo)
		if fn then
			clearSel()
			if fn() then
				Audio.play("wush")
			else
				U.toast(L.t("Tidak bisa diurungkan", "Can't undo that"), U.C.red)
			end
			refresh()
		end
	end)
	U.button("✔", 24, U.C.green, { Size = UDim2.fromOffset(66, 40), Position = UDim2.fromOffset(298, 6), Parent = top }, M.exit)
	local tray = U.frame({ Size = UDim2.new(1, -20, 0, 150), Position = UDim2.new(0, 10, 1, -8), AnchorPoint = Vector2.new(0, 1), Active = true, Parent = r }, { U.corner(18), U.stroke(4) })
	local tabs = {}
	for i, t in { { "gudang", L.t("Gudang", "Storage") }, { "beli", L.t("Beli dekorasi", "Buy decor") }, { "gaya", L.t("Gaya", "Styles") } } do
		tabs[t[1]] = U.button(t[2], 16, U.C.paper, { Size = UDim2.fromOffset(122, 36), Position = UDim2.fromOffset(10 + (i - 1) * 130, 8), Parent = tray }, function()
			tab = t[1]
			refresh()
		end)
	end
	local list = U.scroll({ Size = UDim2.new(1, -20, 0, 98), Position = UDim2.fromOffset(10, 48), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = tray }, { U.list(10, true), U.pad(3) })
	local tools = U.frame({ Size = UDim2.fromOffset(396, 108), Position = UDim2.new(0.5, 0, 1, -8), AnchorPoint = Vector2.new(0.5, 1), Active = true, Visible = false, Parent = r }, { U.corner(18), U.stroke(4) })
	local nm = U.text("", 19, { Size = UDim2.fromOffset(180, 30), Position = UDim2.fromOffset(12, 6), TextWrapped = false, Parent = tools })
	local why = U.text("", 15, { Size = UDim2.fromOffset(200, 30), Position = UDim2.fromOffset(186, 6), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, Parent = tools })
	U.button("🔄 " .. L.t("Putar", "Rotate"), 17, U.C.blue, { Size = UDim2.fromOffset(88, 54), Position = UDim2.fromOffset(10, 44), Parent = tools }, function()
		if sel then
			sel.rot = (sel.rot + 1) % 4
			updateGhost()
		end
	end)
	local storeB = U.button("📦 " .. L.t("Gudang", "Store"), 16, U.C.orange, { Size = UDim2.fromOffset(94, 54), Position = UDim2.fromOffset(104, 44), Parent = tools }, function()
		local s = sel
		if not s then
			return
		end
		if s.index then
			local from = table.clone(State.data.layout[s.index])
			if Net.fn("StoreItem"):InvokeServer(s.index) then
				Audio.play("kertas")
				pushUndo(function()
					return (Net.fn("PlaceItem"):InvokeServer(from.itemId, from.x, from.z, from.rot))
				end)
			end
		end
		clearSel()
		refresh()
	end)
	U.button("✖", 20, U.C.gray, { Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(204, 44), Parent = tools }, function()
		clearSel()
		refresh()
	end)
	U.button("✔ " .. L.t("Taruh", "Place"), 20, U.C.green, { Size = UDim2.fromOffset(122, 54), Position = UDim2.fromOffset(264, 44), Parent = tools }, commit)
	ui = { root = r, count = count, undo = un, tray = tray, tabs = tabs, list = list, tools = tools, name = nm, why = why, store = storeB }
	refresh()
end
local function pickAt(g: Vector3)
	-- lantai dan dinding diutamakan daripada karpet
	local best, bestRank = nil, 0
	for i, p in State.data.layout do
		local item = Items.ById[p.itemId]
		local r = Rules.rect(item, p.x, p.z, p.rot)
		if g.X >= r.x0 and g.X <= r.x1 and g.Z >= r.z0 and g.Z <= r.z1 then
			local rank = ({ floor = 4, wall = 3, rug = 2, ceil = 1 } :: any)[item.layer]
			if rank > bestRank then
				best, bestRank = i, rank
			end
		end
	end
	if best then
		local p = State.data.layout[best]
		select(p.itemId, p.x, p.z, p.rot, best)
	end
end
function M.init()
	State.on("data", function()
		if State.building then
			if sel and sel.index then
				local p = State.data.layout[sel.index]
				if not p or p.itemId ~= sel.id then
					clearSel()
				end
			end
			updateGhost()
			refresh()
		end
	end)
	local function point(i: InputObject): Vector2
		return Vector2.new(i.Position.X, i.Position.Y) + GuiService:GetGuiInset()
	end
	local downAt, moved = Vector2.zero, false
	UIS.InputBegan:Connect(function(i, processed)
		if not State.building or processed then
			return
		end
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			local p = point(i)
			downAt, last, moved = p, p, false
			local g = ground(p)
			if sel and g then
				local r = Rules.rect(Items.ById[sel.id], sel.x, sel.z, sel.rot)
				dragging = g.X > r.x0 - 4 and g.X < r.x1 + 4 and g.Z > r.z0 - 4 and g.Z < r.z1 + 4
			end
			panning = not dragging
		elseif i.KeyCode == Enum.KeyCode.R and sel then
			sel.rot = (sel.rot + 1) % 4
			updateGhost()
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if not State.building then
			return
		end
		if i.UserInputType == Enum.UserInputType.MouseWheel then
			zoom = math.clamp(zoom - i.Position.Z * 5, 28, 90)
		elseif i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
			local p = point(i)
			if (p - downAt).Magnitude > 9 then
				moved = true
			end
			if dragging and sel then
				local g = ground(p)
				if g then
					sel.x, sel.z = g.X, g.Z
					updateGhost()
				end
			elseif panning and moved then
				local a, b = ground(last), ground(p)
				if a and b then
					local f = focus + (a - b)
					focus = Vector3.new(math.clamp(f.X, -60, 60), 0, math.clamp(f.Z, -120, 34))
				end
			end
			last = p
		end
	end)
	UIS.TouchPinch:Connect(function(_: any, _scale: number, velocity: number)
		if State.building then
			zoom = math.clamp(zoom - velocity * 1.2, 28, 90)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			if State.building and panning and not moved then
				local g = ground(point(i))
				if g then
					if sel then
						sel.x, sel.z = g.X, g.Z
						updateGhost()
					else
						pickAt(g)
					end
				end
			end
			dragging, panning = false, false
		end
	end)
	RunService.PreRender:Connect(function()
		if State.building then
			local cam = workspace.CurrentCamera
			local want = plotCF() * CFrame.lookAt(focus + Vector3.new(0, zoom, zoom * 0.45 + zoom * 0.12), focus + Vector3.new(0, 0, zoom * 0.12))
			cam.CFrame = cam.CFrame:Lerp(want, 0.25)
			cam.FieldOfView = 60
		end
	end)
end
return M
