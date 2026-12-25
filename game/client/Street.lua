--!strict
-- Calon mahasiswa di jalan: digerakkan di client dari waktu mulai server.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local W = require(Shared.Config.World)
local E = require(Shared.Config.Economy)
local S = require(Shared.Config.Students)
local F = require(Shared.Formulas)
local L = require(Shared.Lang)
local Net = require(Shared.Net)
local Props = require(Shared.Props)
local U = require(script.Parent.UI)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Fx = require(script.Parent.Fx)
local Rigs = require(script.Parent.Rigs)
local M = {}
local folder = Instance.new("Folder")
folder.Name = "DosenSimJalan"
folder.Parent = workspace
local walkers: { [string]: any } = {}
M.Walkers = walkers
local me = Players.LocalPlayer
local function myPos(): Vector3?
	local c = me.Character
	return if c and c.PrimaryPart then c.PrimaryPart.Position else nil
end
local function info(w: any): any
	return S.Rarity[S.ById[w.char].rarity]
end
local function pos(w: any): CFrame
	if w.bench then
		return W.Plots[w.bench] * CFrame.new(W.Bench + Vector3.new(0, 2.45, 0.1)) * CFrame.Angles(0, math.pi, 0)
	end
	local p = W.walker(w.lane, w.dir, workspace:GetServerTimeNow() - w.t0, E.WalkSeconds, w.cx)
	return CFrame.new(p + Vector3.new(0, 2.1, 0)) * CFrame.Angles(0, if w.dir > 0 then -math.pi / 2 else math.pi / 2, 0)
end
local function tag(w: any)
	local c, r = S.ById[w.char], info(w)
	local bb = U.new("BillboardGui", { Size = UDim2.fromOffset(190, 62), StudsOffsetWorldSpace = Vector3.new(0, 3.1 + (if r.i >= 4 then 1.6 else 0), 0), MaxDistance = 40 + r.i * 28, Adornee = w.rig.head, LightInfluence = 0, Parent = U.World })
	local function line(t: string, y: number, h: number, col: Color3)
		local l = U.text(t, 18, { Size = UDim2.new(1, 0, 0, h), Position = UDim2.fromOffset(0, y), TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Center, TextScaled = true, TextWrapped = false, Parent = bb })
		U.new("UIStroke", { Thickness = 2.5, Color = U.C.ink, Parent = l })
		return l
	end
	line(r.shape .. " " .. L.pick(r.name) .. (if c.weekly then L.t(" · EDISI", " · LIMITED") else ""), 0, 19, Props.color(r.color))
	line(L.pick(c.name), 19, 20, U.C.white)
	w.price = line(L.rp(r.cost), 40, 20, U.C.yellow)
	w.tag = bb
end
local function remove(id: string, by: number?)
	local w = walkers[id]
	if not w then
		return
	end
	walkers[id] = nil
	if by and w.rig then
		Fx.burst(w.rig.torso.Position, info(w).color, 24, 18, 1.1)
		if by ~= me.UserId and M.Target == w then
			U.toast(L.t("Keduluan!", "Someone got there first!"), U.C.orange)
		end
	end
	if w.tag then
		w.tag:Destroy()
	end
	if w.rig then
		Rigs.destroy(w.rig)
	end
	if w.beam then
		w.beam:Destroy()
	end
end
local function add(w: any)
	remove(w.id)
	walkers[w.id] = w
	local r = info(w)
	local rar = S.ById[w.char].rarity
	w.rig = Rigs.new(w.char, nil, pos(w), folder, if w.bench then "duduk" else "jalan")
	tag(w)
	if r.i >= 4 then
		local b = Instance.new("Part")
		b.Anchored, b.CanCollide, b.CanQuery, b.CastShadow = true, false, false, false
		b.Material = Enum.Material.Neon
		b.Color = Props.color(r.color)
		b.Transparency = 0.72
		b.Shape = Enum.PartType.Cylinder
		b.Size = Vector3.new(70, 3 + r.i * 0.4, 3 + r.i * 0.4)
		b.Parent = folder
		w.beam = b
	end
	local p = myPos()
	if rar == "mitos" then
		Audio.play("mitos")
		Fx.banner(L.t("❖ MITOS MUNCUL ❖", "❖ MYTHIC SPOTTED ❖"), L.pick(S.ById[w.char].name) .. L.t(" di Jalan Pendaftaran!", " on Enrollment Street!"), Props.color(r.color), 3.5)
	elseif r.i >= 4 then
		Audio.play(rar)
		U.toast(r.shape .. " " .. L.pick(r.name) .. ": " .. L.pick(S.ById[w.char].name) .. L.t(" di jalan!", " is on the street!"), Props.color(r.color))
	elseif p and math.abs(p.Z) < 30 then
		Audio.play(rar)
	end
end
-- Kartu rekrut untuk calon terdekat ------------------------------------------------
M.Target = nil :: any
local prompt = U.frame({ Size = UDim2.fromOffset(310, 118), Position = UDim2.new(0.5, 0, 1, -96), AnchorPoint = Vector2.new(0.5, 1), Visible = false, ZIndex = 12, Parent = U.Gui }, { U.corner(18), U.stroke(4) })
local pName = U.text("", 20, { Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(12, 6), TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Parent = prompt })
local pInfo = U.text("", 15, { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(12, 30), TextColor3 = U.C.mute, TextWrapped = false, Parent = prompt })
local pBtn = U.new("TextButton", { Size = UDim2.new(1, -24, 0, 54), Position = UDim2.fromOffset(12, 54), BackgroundColor3 = U.C.green, Text = "", Font = U.Font, TextSize = 22, TextColor3 = U.C.white, AutoButtonColor = false, Parent = prompt }, { U.corner(14), U.stroke(3) })
local pFill = U.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = U.C.yellow, BackgroundTransparency = 0.4, ZIndex = 13, Parent = pBtn }, { U.corner(14) })
local holding = 0
local busy = false
local function choose(w: any)
	-- kelas penuh: pilih mahasiswa yang diganti
	local _, body = U.modal(L.t("Kelas penuh: ganti siapa?", "Class full: replace who?"), U.C.orange, 460, 420)
	local list = U.scroll({ Size = UDim2.fromScale(1, 1), Parent = body }, { U.list(8), U.pad(4) })
	local order = {}
	for i, st in State.data.students do
		if not st.favorite then
			table.insert(order, { i, st })
		end
	end
	table.sort(order, function(a, b)
		return F.base(a[2].characterId) * F.mutation(a[2].mutation) < F.base(b[2].characterId) * F.mutation(b[2].mutation)
	end)
	for k, o in order do
		local st = o[2]
		local c = S.ById[st.characterId]
		local r = S.Rarity[c.rarity]
		local g = State.gpaOf(o[1])
		U.button(string.format("%s %s  ·  IPK %.1f%s", r.shape, L.pick(c.name), g, if g >= 4 then "  🎓" else ""), 18, U.C.paper2, { Size = UDim2.new(1, -10, 0, 48), LayoutOrder = k, TextColor3 = Props.color(r.color):Lerp(U.C.ink, 0.35), Parent = list }, function()
			U.close()
			local ok, why = Net.fn("RecruitStudent"):InvokeServer(w.id, st.id)
			if not ok then
				U.toast(if why == "hilang" then L.t("Calonnya sudah pergi", "They already left") else L.t("Gagal merekrut", "Recruit failed"), U.C.red)
			end
		end)
	end
end
local function try()
	local w = M.Target
	if not w or busy or not State.data then
		return
	end
	local r = info(w)
	if State.cash < r.cost then
		Audio.play("salah")
		U.pop(pBtn, 0.94)
		return
	end
	if #State.data.students >= State.data.seats then
		choose(w)
		return
	end
	busy = true
	local ok, why = Net.fn("RecruitStudent"):InvokeServer(w.id)
	busy = false
	if not ok then
		Audio.play("salah")
		U.toast(({ hilang = L.t("Keduluan!", "Too late!"), jauh = L.t("Mendekat dulu", "Get closer"), khusus = L.t("Ini milik pemain lain", "Reserved for someone else"), tahan = L.t("Tahan tombolnya!", "Hold the button!") } :: any)[why] or L.t("Gagal merekrut", "Recruit failed"), U.C.red)
	end
end
local function down()
	local w = M.Target
	if not w then
		return
	end
	if info(w).i >= 4 and State.cash >= info(w).cost then
		holding = os.clock()
		task.spawn(function()
			Net.fn("HoldRecruit"):InvokeServer(w.id, true)
		end)
	else
		try()
	end
end
local function up()
	if holding > 0 then
		holding = 0
		pFill.Size = UDim2.fromScale(0, 1)
		task.spawn(function()
			Net.fn("HoldRecruit"):InvokeServer("", false)
		end)
	end
end
function M.init()
	Net.ev("Street").OnClientEvent:Connect(function(kind: string, a: any, b: any)
		if kind == "all" then
			for _, w in a do
				add(w)
			end
		elseif kind == "add" then
			add(a)
		elseif kind == "del" then
			remove(a, b)
		end
	end)
	pBtn.MouseButton1Down:Connect(down)
	pBtn.MouseButton1Up:Connect(up)
	pBtn.MouseLeave:Connect(up)
	UIS.InputBegan:Connect(function(i, processed)
		if not processed and i.KeyCode == Enum.KeyCode.E and prompt.Visible then
			down()
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.E then
			up()
		end
	end)
	State.onPose(function(t)
		local p = myPos() or Vector3.zero
		for _, w in walkers do
			local cf = pos(w)
			w.rig.root = cf
			if (cf.Position - p).Magnitude < 190 or info(w).i >= 4 then
				Rigs.pose(w.rig, t)
			end
			if w.beam then
				w.beam.CFrame = CFrame.new(cf.Position + Vector3.new(0, 34, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			end
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if holding > 0 then
			local a = (os.clock() - holding) / E.HoldSeconds
			pFill.Size = UDim2.fromScale(math.clamp(a, 0, 1), 1)
			if a >= 1.03 then
				holding = 0
				pFill.Size = UDim2.fromScale(0, 1)
				try()
			end
		end
		acc += dt
		if acc < 0.12 then
			return
		end
		acc = 0
		local p = myPos()
		local best, bd: any = nil, 15
		if p and not State.inClass and not State.building and State.data and not State.cutscene then
			for _, w in walkers do
				if not w.owner or w.owner == me.UserId then
					local r = info(w)
					-- yang langka diprioritaskan
					local d = (pos(w).Position - p).Magnitude - r.i * 1.2
					if d < bd then
						best, bd = w, d
					end
				end
			end
			for _, w in walkers do
				if w.price then
					w.price.TextColor3 = if State.cash >= info(w).cost then U.C.yellow else U.C.red
				end
			end
		end
		if holding > 0 and M.Target and best ~= M.Target and walkers[M.Target.id] then
			best = M.Target
		end
		if best ~= M.Target then
			M.Target = best
			up()
			if best then
				U.pop(prompt, 0.9)
			end
		end
		prompt.Visible = best ~= nil and U.Open == nil
		if best then
			local c, r = S.ById[best.char], info(best)
			pName.Text = r.shape .. " " .. L.pick(c.name)
			pName.TextColor3 = Props.color(r.color):Lerp(U.C.ink, 0.25)
			pInfo.Text = "“" .. L.pick(c.quote) .. "”  +" .. L.rp(r.income) .. L.t("/dtk", "/s")
			local short = r.cost - State.cash
			local keyHint = if UIS.KeyboardEnabled then "[E] " else ""
			if short > 0 then
				pBtn.Text = L.t("Kurang ", "Need ") .. L.rp(short)
				pBtn.BackgroundColor3 = U.C.gray
			else
				pBtn.Text = keyHint .. (if r.i >= 4 then L.t("TAHAN ", "HOLD ") else L.t("REKRUT ", "RECRUIT ")) .. L.rp(r.cost)
				pBtn.BackgroundColor3 = U.C.green
			end
		end
	end)
end
return M
