--!strict
-- Dosen Simulator: Kampus Nusantara
-- Builds the stylized campus (static world), personal plot bases and mini facilities.
-- Run in Studio Edit via: require(game.ServerScriptService.WorldBuilder).BuildStaticWorld()

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local WorldBuilder = {}
local rng = Random.new(20261222)

local C = {
	navy = Color3.fromRGB(19, 39, 68),
	navyDark = Color3.fromRGB(11, 24, 43),
	teal = Color3.fromRGB(32, 164, 160),
	tealDark = Color3.fromRGB(18, 111, 112),
	gold = Color3.fromRGB(246, 190, 72),
	goldDark = Color3.fromRGB(190, 133, 36),
	coral = Color3.fromRGB(232, 101, 86),
	cream = Color3.fromRGB(247, 240, 224),
	plaza = Color3.fromRGB(224, 218, 203),
	plazaLine = Color3.fromRGB(203, 194, 174),
	grass = Color3.fromRGB(104, 164, 92),
	grassDark = Color3.fromRGB(72, 132, 72),
	trunk = Color3.fromRGB(112, 76, 50),
	white = Color3.fromRGB(250, 250, 248),
	black = Color3.fromRGB(28, 32, 40),
	wood = Color3.fromRGB(170, 112, 68),
	woodDark = Color3.fromRGB(122, 78, 46),
	blue = Color3.fromRGB(48, 118, 190),
	sky = Color3.fromRGB(133, 203, 235),
	purple = Color3.fromRGB(118, 86, 186),
	orange = Color3.fromRGB(231, 133, 55),
	red = Color3.fromRGB(196, 66, 58),
	green = Color3.fromRGB(56, 160, 97),
	glass = Color3.fromRGB(151, 219, 235),
	stone = Color3.fromRGB(175, 168, 155),
}

-- ---------------------------------------------------------------------------
-- Primitive helpers
-- ---------------------------------------------------------------------------
local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, opts: any?): Part
	opts = opts or {}
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = if opts.CanCollide ~= nil then opts.CanCollide else true
	p.CanTouch = false
	p.CanQuery = if opts.CanQuery ~= nil then opts.CanQuery else true
	p.CastShadow = if opts.CastShadow ~= nil then opts.CastShadow else true
	p.Transparency = opts.Transparency or 0
	p.Reflectance = opts.Reflectance or 0
	if opts.Shape then
		p.Shape = opts.Shape
	end
	p.Parent = parent
	return p
end

local function box(parent: Instance, name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?, opts: any?): Part
	local cf = if opts and opts.Rotation then CFrame.new(pos) * opts.Rotation else CFrame.new(pos)
	return part(parent, name, size, cf, color, material, opts)
end

local function cyl(parent: Instance, name: string, height: number, diameter: number, pos: Vector3, color: Color3, material: Enum.Material?, opts: any?): Part
	local o = table.clone(opts or {})
	o.Shape = Enum.PartType.Cylinder
	local rot = (o.Rotation or CFrame.new()) * CFrame.Angles(0, 0, math.rad(90))
	o.Rotation = nil
	return part(parent, name, Vector3.new(height, diameter, diameter), CFrame.new(pos) * rot, color, material, o)
end

local function ball(parent: Instance, name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?, opts: any?): Part
	local o = table.clone(opts or {})
	o.Shape = Enum.PartType.Ball
	return part(parent, name, size, CFrame.new(pos), color, material, o)
end

local function addUiCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function addTextSign(parent: Instance, name: string, size: Vector3, cf: CFrame, title: string, subtitle: string?, opts: any?): Part
	opts = opts or {}
	local bg = opts.bg or C.navyDark
	local partObj = part(parent, name, size, cf, bg, Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false, CastShadow = false, Transparency = opts.Transparency or 0 })
	if opts.strokeColor then
		local trim = box(parent, name .. "_Trim", Vector3.new(size.X + 0.7, 0.45, size.Z + 0.25), cf.Position + cf.LookVector * 0.02, opts.strokeColor, Enum.Material.Neon, { CanCollide = false, CanQuery = false, CastShadow = false })
		trim.CFrame = cf * CFrame.new(0, 0, -0.05)
		trim.Size = Vector3.new(size.X + 0.7, 0.3, 0.25)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignSurface"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 32
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = partObj

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.TextColor3 = opts.titleColor or C.white
	titleLabel.TextScaled = true
	titleLabel.TextWrapped = false
	titleLabel.Text = title
	titleLabel.ZIndex = 2
	if subtitle and subtitle ~= "" then
		titleLabel.Size = UDim2.new(1, -24, 0.55, -4)
		titleLabel.Position = UDim2.new(0, 12, 0, 7)
	else
		titleLabel.Size = UDim2.new(1, -24, 1, -12)
		titleLabel.Position = UDim2.new(0, 12, 0, 6)
	end
	titleLabel.Parent = gui
	if opts.titleColor then
		titleLabel.TextColor3 = opts.titleColor
	end

	if subtitle and subtitle ~= "" then
		local subLabel = Instance.new("TextLabel")
		subLabel.Name = "Subtitle"
		subLabel.BackgroundTransparency = 1
		subLabel.Font = Enum.Font.GothamBold
		subLabel.TextColor3 = opts.subColor or C.gold
		subLabel.TextScaled = true
		subLabel.TextWrapped = false
		subLabel.Text = subtitle
		subLabel.Size = UDim2.new(1, -24, 0.34, 0)
		subLabel.Position = UDim2.new(0, 12, 0.58, 0)
		subLabel.ZIndex = 2
		subLabel.Parent = gui
	end
	return partObj
end

local function addBoard(parent: Instance, name: string, size: Vector3, cf: CFrame, lines: { string }, opts: any?): Part
	opts = opts or {}
	local board = part(parent, name, size, cf, opts.bg or C.white, Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 36
	gui.LightInfluence = 0
	gui.Parent = board
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 4)
	list.Parent = frame
	for i, text in ipairs(lines) do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, -24, 0, if i == 1 then opts.firstHeight or 38 else 24)
		label.Font = if i == 1 then Enum.Font.FredokaOne else Enum.Font.GothamMedium
		label.TextColor3 = if i == 1 then (opts.fg or C.navy) else (opts.fg2 or Color3.fromRGB(78, 96, 120))
		label.TextScaled = true
		label.Text = text
		label.Parent = frame
	end
	return board
end

local function addBillboard(parent: Instance, adornee: BasePart, text: string, opts: any?): BillboardGui
	opts = opts or {}
	local bb = Instance.new("BillboardGui")
	bb.Name = opts.name or "Label"
	bb.Adornee = adornee
	bb.AlwaysOnTop = opts.alwaysOnTop == true
	bb.LightInfluence = 0
	bb.MaxDistance = opts.maxDistance or 90
	bb.Size = opts.size or UDim2.fromOffset(190, 46)
	bb.StudsOffset = opts.offset or Vector3.new(0, 3, 0)
	bb.Parent = parent
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = opts.font or Enum.Font.GothamBold
	label.TextColor3 = opts.color or C.white
	label.TextStrokeTransparency = 0.25
	label.TextStrokeColor3 = Color3.fromRGB(10, 20, 36)
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	label.Parent = bb
	return bb
end

local function addPrompt(parent: Instance, action: string, actionText: string, objectText: string, offset: Vector3?, distance: number?): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt_" .. action
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = distance or Config.PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Enabled = true
	prompt:SetAttribute("Action", action)
	if offset then
		prompt:SetAttribute("OffsetX", offset.X)
		prompt:SetAttribute("OffsetY", offset.Y)
		prompt:SetAttribute("OffsetZ", offset.Z)
	end
	prompt.Parent = parent
	return prompt
end

local function fmtMoney(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	return "Rp" .. formatted
end

-- ---------------------------------------------------------------------------
-- Decor helpers
-- ---------------------------------------------------------------------------
local function tree(parent: Instance, pos: Vector3, scale: number?)
	local s = scale or 1
	local h = 9 * s
	local trunk = cyl(parent, "TreeTrunk", h, 1.8 * s, pos + Vector3.new(0, h / 2, 0), C.trunk, Enum.Material.Wood, { CanCollide = true })
	ball(parent, "TreeLeavesA", Vector3.new(9 * s, 8 * s, 9 * s), pos + Vector3.new(0, h + 2.4 * s, 0), C.green, Enum.Material.LeafyGrass, { CanCollide = false })
	ball(parent, "TreeLeavesB", Vector3.new(7 * s, 6.5 * s, 7 * s), pos + Vector3.new(-2.6 * s, h + 0.8 * s, 1.3 * s), C.grassDark, Enum.Material.LeafyGrass, { CanCollide = false })
	ball(parent, "TreeLeavesC", Vector3.new(6.4 * s, 6 * s, 6.4 * s), pos + Vector3.new(2.8 * s, h + 1.2 * s, -1.2 * s), C.green, Enum.Material.LeafyGrass, { CanCollide = false })
	return trunk
end

local function lamp(parent: Instance, pos: Vector3)
	cyl(parent, "LampPole", 11, 0.7, pos + Vector3.new(0, 5.5, 0), C.navyDark, Enum.Material.Metal)
	box(parent, "LampArm", Vector3.new(2.4, 0.5, 0.5), pos + Vector3.new(1.0, 11, 0), C.navyDark, Enum.Material.Metal)
	ball(parent, "LampBulb", Vector3.new(1.6, 1.6, 1.6), pos + Vector3.new(2.0, 10.7, 0), Color3.fromRGB(255, 236, 170), Enum.Material.Neon, { CanCollide = false })
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 228, 165)
	light.Brightness = 1.2
	light.Range = 22
	light.Parent = parent:FindFirstChild("LampBulb") or parent
end

local function bench(parent: Instance, pos: Vector3, yaw: number)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0)
	part(parent, "BenchSeat", Vector3.new(8, 0.5, 2.4), cf * CFrame.new(0, 2.1, 0), C.wood, Enum.Material.Wood)
	part(parent, "BenchBack", Vector3.new(8, 2.2, 0.5), cf * CFrame.new(0, 3.5, 1.05), C.wood, Enum.Material.Wood)
	part(parent, "BenchLegL", Vector3.new(0.6, 2.1, 2.2), cf * CFrame.new(-3.1, 1.05, 0), C.navyDark, Enum.Material.Metal)
	part(parent, "BenchLegR", Vector3.new(0.6, 2.1, 2.2), cf * CFrame.new(3.1, 1.05, 0), C.navyDark, Enum.Material.Metal)
end

local function planter(parent: Instance, pos: Vector3)
	box(parent, "Planter", Vector3.new(5, 2, 5), pos + Vector3.new(0, 1, 0), C.stone, Enum.Material.Concrete)
	box(parent, "PlanterSoil", Vector3.new(4.2, 0.25, 4.2), pos + Vector3.new(0, 2.05, 0), C.woodDark, Enum.Material.Ground)
	ball(parent, "PlanterBush", Vector3.new(4.4, 3.2, 4.4), pos + Vector3.new(0, 3.4, 0), C.green, Enum.Material.LeafyGrass, { CanCollide = false })
	ball(parent, "PlanterFlowerA", Vector3.new(1.1, 1.1, 1.1), pos + Vector3.new(1.1, 4.1, 1.2), C.coral, Enum.Material.SmoothPlastic, { CanCollide = false })
	ball(parent, "PlanterFlowerB", Vector3.new(1, 1, 1), pos + Vector3.new(-1.1, 4.0, 0.4), C.gold, Enum.Material.SmoothPlastic, { CanCollide = false })
end

local function blockNpc(parent: Instance, name: string, pos: Vector3, yaw: number, colors: any, label: string?, opts: any?): Model
	opts = opts or {}
	local model = Instance.new("Model")
	model.Name = name
	local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	local shirt = colors.shirt or C.teal
	local pants = colors.pants or C.navy
	local skin = colors.skin or Color3.fromRGB(238, 196, 158)
	local hair = colors.hair or C.black
	part(model, "LegL", Vector3.new(1.5, 2.4, 1.5), cf * CFrame.new(-0.85, 1.2, 0), pants, Enum.Material.SmoothPlastic)
	part(model, "LegR", Vector3.new(1.5, 2.4, 1.5), cf * CFrame.new(0.85, 1.2, 0), pants, Enum.Material.SmoothPlastic)
	part(model, "Torso", Vector3.new(4, 3, 2), cf * CFrame.new(0, 3.9, 0), shirt, Enum.Material.SmoothPlastic)
	part(model, "ArmL", Vector3.new(1.2, 3.1, 1.4), cf * CFrame.new(-2.6, 3.85, 0), shirt, Enum.Material.SmoothPlastic)
	part(model, "ArmR", Vector3.new(1.2, 3.1, 1.4), cf * CFrame.new(2.6, 3.85, 0), shirt, Enum.Material.SmoothPlastic)
	local head = part(model, "Head", Vector3.new(2.3, 2.3, 2.3), cf * CFrame.new(0, 6.35, 0), skin, Enum.Material.SmoothPlastic)
	part(model, "Hair", Vector3.new(2.5, 0.8, 2.55), cf * CFrame.new(0, 7.35, -0.05), hair, Enum.Material.SmoothPlastic)
	part(model, "EyeL", Vector3.new(0.28, 0.36, 0.1), cf * CFrame.new(-0.5, 6.5, 1.16), C.black, Enum.Material.SmoothPlastic, { CanCollide = false })
	part(model, "EyeR", Vector3.new(0.28, 0.36, 0.1), cf * CFrame.new(0.5, 6.5, 1.16), C.black, Enum.Material.SmoothPlastic, { CanCollide = false })
	part(model, "Smile", Vector3.new(0.8, 0.18, 0.1), cf * CFrame.new(0, 5.95, 1.16), Color3.fromRGB(170, 77, 77), Enum.Material.SmoothPlastic, { CanCollide = false })
	if opts.badge then
		part(model, "Badge", Vector3.new(0.7, 0.9, 0.15), cf * CFrame.new(1.3, 4.35, 1.04), opts.badge, Enum.Material.Neon, { CanCollide = false })
	end
	model.PrimaryPart = head
	if label then
		addBillboard(head, head, label, { offset = Vector3.new(0, 1.9, 0), size = UDim2.fromOffset(220, 42), color = C.white, maxDistance = 80 })
	end
	model.Parent = parent
	return model
end

local function seatedStudent(parent: Instance, rootPos: Vector3, name: string, emoji: string, archetype: string, colors: any)
	-- rootPos is the floor point beneath the chair. Students face -Z (whiteboard).
	local shirt = colors.shirt or C.teal
	local skin = colors.skin or Color3.fromRGB(238, 196, 158)
	local hair = colors.hair or C.black
	local model = Instance.new("Model")
	model.Name = "Student_" .. name
	local p = rootPos
	local function b(n: string, size: Vector3, off: Vector3, col: Color3, mat: Enum.Material?)
		return box(model, n, size, p + off, col, mat or Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	-- chair
	b("ChairSeat", Vector3.new(3.6, 0.35, 3.4), Vector3.new(0, 1.95, 0.2), C.navyDark, Enum.Material.Metal)
	b("ChairBack", Vector3.new(3.6, 3.2, 0.35), Vector3.new(0, 3.5, 1.85), C.navyDark, Enum.Material.Metal)
	b("ChairLegL", Vector3.new(0.35, 1.95, 3), Vector3.new(-1.45, 0.975, 0.2), C.navyDark, Enum.Material.Metal)
	b("ChairLegR", Vector3.new(0.35, 1.95, 3), Vector3.new(1.45, 0.975, 0.2), C.navyDark, Enum.Material.Metal)
	-- body
	b("Torso", Vector3.new(3.1, 3.1, 1.8), Vector3.new(0, 4.25, 0.25), shirt)
	b("ThighL", Vector3.new(1.35, 1.15, 3.2), Vector3.new(-0.8, 2.85, -1.25), C.navy)
	b("ThighR", Vector3.new(1.35, 1.15, 3.2), Vector3.new(0.8, 2.85, -1.25), C.navy)
	b("ShinL", Vector3.new(1.35, 2.5, 1.15), Vector3.new(-0.8, 1.45, -2.65), C.navy)
	b("ShinR", Vector3.new(1.35, 2.5, 1.15), Vector3.new(0.8, 1.45, -2.65), C.navy)
	b("ArmL", Vector3.new(1.15, 2.9, 1.4), Vector3.new(-2.15, 4.25, 0.15), shirt)
	b("ArmR", Vector3.new(1.15, 2.9, 1.4), Vector3.new(2.15, 4.25, 0.15), shirt)
	local head = b("Head", Vector3.new(2.15, 2.15, 2.15), Vector3.new(0, 6.3, 0.15), skin)
	b("Hair", Vector3.new(2.35, 0.75, 2.35), Vector3.new(0, 7.2, 0.05), hair)
	b("EyeL", Vector3.new(0.25, 0.32, 0.1), Vector3.new(-0.45, 6.4, -0.95), C.black)
	b("EyeR", Vector3.new(0.25, 0.32, 0.1), Vector3.new(0.45, 6.4, -0.95), C.black)
	model.PrimaryPart = head
	addBillboard(head, head, emoji .. " " .. name .. "\n" .. archetype, {
		offset = Vector3.new(0, 1.7, 0),
		size = UDim2.fromOffset(190, 48),
		color = C.white,
		maxDistance = 70,
	})
	model.Parent = parent
	return model
end

local function addDesk(parent: Instance, pos: Vector3)
	box(parent, "DeskTop", Vector3.new(9, 0.35, 3.4), pos + Vector3.new(0, 2.75, 0), C.wood, Enum.Material.Wood)
	box(parent, "DeskLegL", Vector3.new(0.4, 2.75, 2.6), pos + Vector3.new(-4, 1.375, 0), C.navyDark, Enum.Material.Metal)
	box(parent, "DeskLegR", Vector3.new(0.4, 2.75, 2.6), pos + Vector3.new(4, 1.375, 0), C.navyDark, Enum.Material.Metal)
	box(parent, "BookA", Vector3.new(1.8, 0.22, 1.3), pos + Vector3.new(2.2, 3.05, 0.2), C.coral)
	box(parent, "BookB", Vector3.new(1.5, 0.2, 1.1), pos + Vector3.new(2.25, 3.27, 0.15), C.gold)
end

local function shell(parent: Instance, name: string, cx: number, cz: number, w: number, d: number, wallH: number, floorColor: Color3, wallColor: Color3, roofColor: Color3, opts: any?)
	opts = opts or {}
	local model = Instance.new("Model")
	model.Name = name
	local baseY = 0.3
	local zFront = cz + d / 2
	local zBack = cz - d / 2
	box(model, "Floor", Vector3.new(w, 0.3, d), Vector3.new(cx, 0.15, cz), floorColor, opts.floorMat or Enum.Material.Concrete)
	box(model, "BackWall", Vector3.new(w, wallH, 1), Vector3.new(cx, baseY + wallH / 2, zBack + 0.5), wallColor, Enum.Material.SmoothPlastic)
	box(model, "LeftWall", Vector3.new(1, wallH, d), Vector3.new(cx - w / 2 + 0.5, baseY + wallH / 2, cz), wallColor, Enum.Material.SmoothPlastic)
	box(model, "RightWall", Vector3.new(1, wallH, d), Vector3.new(cx + w / 2 - 0.5, baseY + wallH / 2, cz), wallColor, Enum.Material.SmoothPlastic)
	box(model, "Roof", Vector3.new(w + 3.5, 1.1, d + 3.5), Vector3.new(cx, baseY + wallH + 0.55, cz), roofColor, Enum.Material.SmoothPlastic, { CanCollide = false })
	box(model, "RoofFascia", Vector3.new(w + 4.2, 0.7, 0.7), Vector3.new(cx, baseY + wallH + 0.2, zFront + 1.8), C.gold, Enum.Material.SmoothPlastic, { CanCollide = false })
	-- front accent columns
	box(model, "PillarL", Vector3.new(1.2, wallH, 1.2), Vector3.new(cx - w / 2 + 0.6, baseY + wallH / 2, zFront - 0.6), roofColor, Enum.Material.SmoothPlastic)
	box(model, "PillarR", Vector3.new(1.2, wallH, 1.2), Vector3.new(cx + w / 2 - 0.6, baseY + wallH / 2, zFront - 0.6), roofColor, Enum.Material.SmoothPlastic)
	-- ceiling light bars
	box(model, "CeilLightA", Vector3.new(w * 0.28, 0.18, 1.1), Vector3.new(cx - w * 0.22, baseY + wallH - 0.15, cz), Color3.fromRGB(255, 246, 214), Enum.Material.Neon, { CanCollide = false })
	box(model, "CeilLightB", Vector3.new(w * 0.28, 0.18, 1.1), Vector3.new(cx + w * 0.22, baseY + wallH - 0.15, cz), Color3.fromRGB(255, 246, 214), Enum.Material.Neon, { CanCollide = false })
	return model, baseY
end

-- ---------------------------------------------------------------------------
-- Static campus
-- ---------------------------------------------------------------------------
local function buildClassroom(main: Instance)
	local model, base = shell(main, "RuangKelasA", -68, -72, 52, 38, 15, Color3.fromRGB(250, 240, 218), C.cream, C.blue)
	-- floor accent
	box(model, "FloorAccent", Vector3.new(14, 0.05, 37), Vector3.new(-68, 0.33, -72), Color3.fromRGB(229, 211, 177), Enum.Material.Concrete, { CanCollide = false })
	addBoard(model, "Whiteboard", Vector3.new(26, 9, 0.3), CFrame.lookAt(Vector3.new(-68, base + 8.2, -89.7), Vector3.new(-68, base + 8.2, -85)), {
		"PERTEMUAN 7",
		"Etika Akademik & Metode Diskusi",
		"Tujuan: mahasiswa mampu memberi argumen yang santun",
	}, { fg = C.navy, fg2 = C.blue, firstHeight = 46 })
	-- podium
	local podium = box(model, "Podium", Vector3.new(10, 3.2, 3.4), Vector3.new(-68, base + 1.6, -84), C.wood, Enum.Material.Wood)
	box(model, "PodiumTop", Vector3.new(10.8, 0.35, 4.2), Vector3.new(-68, base + 3.35, -84), C.woodDark, Enum.Material.Wood)
	box(model, "PodiumBadge", Vector3.new(4.6, 1.1, 0.15), Vector3.new(-68, base + 1.9, -82.25), C.gold, Enum.Material.Neon, { CanCollide = false })
	addPrompt(podium, "teach", "Mulai Mengajar", "Ruang Kelas A", Vector3.new(0, 1.6, 2.4))
	-- desks & students
	local students = {
		{ x = -77, z = -77, name = "Budi", emoji = "😴", arch = "The Sleepy", shirt = Color3.fromRGB(72, 142, 198), skin = Color3.fromRGB(231, 186, 145), hair = C.black },
		{ x = -59, z = -77, name = "Rizky", emoji = "🎮", arch = "The Gamer", shirt = Color3.fromRGB(234, 108, 86), skin = Color3.fromRGB(239, 200, 164), hair = Color3.fromRGB(52, 44, 40) },
		{ x = -77, z = -69, name = "Sari", emoji = "🙋‍♀️", arch = "The Questioner", shirt = Color3.fromRGB(240, 186, 70), skin = Color3.fromRGB(245, 212, 180), hair = Color3.fromRGB(48, 35, 30) },
		{ x = -59, z = -69, name = "Dimas", emoji = "⏰", arch = "Deadline Fighter", shirt = Color3.fromRGB(108, 178, 128), skin = Color3.fromRGB(224, 178, 136), hair = C.black },
		{ x = -77, z = -61, name = "Nadia", emoji = "🗣️", arch = "Group Leader", shirt = Color3.fromRGB(154, 120, 208), skin = Color3.fromRGB(241, 202, 168), hair = Color3.fromRGB(66, 42, 32) },
		{ x = -59, z = -61, name = "Yoga", emoji = "👻", arch = "The Ghost", shirt = Color3.fromRGB(146, 162, 182), skin = Color3.fromRGB(235, 197, 162), hair = C.black },
	}
	for _, s in ipairs(students) do
		box(model, "DeskTop_" .. s.name, Vector3.new(9, 0.35, 3.4), Vector3.new(s.x, base + 2.75, s.z - 1.5), C.wood, Enum.Material.Wood)
		box(model, "DeskSideL_" .. s.name, Vector3.new(0.4, 2.75, 2.8), Vector3.new(s.x - 4.0, base + 1.375, s.z - 1.5), C.navyDark, Enum.Material.Metal)
		box(model, "DeskSideR_" .. s.name, Vector3.new(0.4, 2.75, 2.8), Vector3.new(s.x + 4.0, base + 1.375, s.z - 1.5), C.navyDark, Enum.Material.Metal)
		local notebookColor = C.white
		if s.name == "Nadia" then
			notebookColor = C.coral
		end
		box(model, "Notebook_" .. s.name, Vector3.new(1.8, 0.16, 1.3), Vector3.new(s.x + 1.6, base + 3.02, s.z - 1.3), notebookColor)
		seatedStudent(model, Vector3.new(s.x, base, s.z), s.name, s.emoji, s.arch, { shirt = s.shirt, skin = s.skin, hair = s.hair })
	end
	-- pennant string
	for i = 0, 5 do
		local x = -93 + i * 8.5
		box(model, "Pennant" .. i, Vector3.new(2.2, 2.2, 0.12), Vector3.new(x, base + 12.3, -53.9), (if i % 2 == 0 then C.coral else C.gold), Enum.Material.SmoothPlastic, { CanCollide = false, Rotation = CFrame.Angles(0, 0, math.rad(45)) })
	end
	addTextSign(model, "BuildingSign", Vector3.new(28, 4.4, 0.5), CFrame.lookAt(Vector3.new(-68, base + 15.9, -51.55), Vector3.new(-68, base + 15.9, -47)), "RUANG KELAS A", "6 Mahasiswa • Teaching Lab", { strokeColor = C.gold })
	model.Parent = main
	return model
end

local function buildOffice(main: Instance)
	local model, base = shell(main, "KantorDosen", -12, -72, 32, 34, 13, Color3.fromRGB(238, 228, 208), Color3.fromRGB(232, 216, 190), C.tealDark)
	box(model, "Rug", Vector3.new(12, 0.06, 9), Vector3.new(-12, 0.34, -66), C.coral, Enum.Material.Fabric, { CanCollide = false })
	-- back wall certificates
	local certs = { { x = -22, c = C.gold }, { x = -16.5, c = C.white }, { x = -7.5, c = C.white }, { x = -2, c = C.gold } }
	for i, cert in ipairs(certs) do
		box(model, "Cert" .. i, Vector3.new(3.6, 4.6, 0.25), Vector3.new(cert.x, base + 8.2, -88.7), cert.c, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "CertInner" .. i, Vector3.new(2.8, 3.8, 0.1), Vector3.new(cert.x, base + 8.2, -88.54), Color3.fromRGB(250, 246, 234), Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	-- desk
	local desk = box(model, "Desk", Vector3.new(13, 0.4, 4.4), Vector3.new(-12, base + 3.05, -70), C.woodDark, Enum.Material.Wood)
	box(model, "DeskFront", Vector3.new(12.4, 2.9, 0.4), Vector3.new(-12, base + 1.6, -68.2), C.wood, Enum.Material.Wood)
	box(model, "MonitorStand", Vector3.new(1.2, 0.8, 1), Vector3.new(-15.5, base + 3.65, -71.2), C.navyDark, Enum.Material.Metal)
	box(model, "Monitor", Vector3.new(4.2, 2.7, 0.35), Vector3.new(-15.5, base + 5.2, -71.3), C.navyDark, Enum.Material.SmoothPlastic)
	box(model, "MonitorScreen", Vector3.new(3.6, 2.1, 0.1), Vector3.new(-15.5, base + 5.2, -71.05), C.teal, Enum.Material.Neon, { CanCollide = false })
	box(model, "Mug", Vector3.new(0.9, 1.1, 0.9), Vector3.new(-9.3, base + 3.8, -69.2), C.white, Enum.Material.SmoothPlastic)
	box(model, "PaperStack", Vector3.new(2.6, 0.5, 2), Vector3.new(-11.8, base + 3.5, -69.1), C.white, Enum.Material.SmoothPlastic)
	blockNpc(model, "DosenKursi", Vector3.new(-12, base, -74.4), 0, { shirt = C.tealDark, pants = C.navy, skin = Color3.fromRGB(236, 194, 154), hair = Color3.fromRGB(42, 34, 30) }, nil)
	-- chair is implied; add a simple back rest
	box(model, "DeskChairBack", Vector3.new(4, 4, 0.5), Vector3.new(-12, base + 4.6, -75.4), C.tealDark, Enum.Material.SmoothPlastic)
	-- file cabinet
	box(model, "Cabinet", Vector3.new(4.5, 8, 3.6), Vector3.new(2.2, base + 4, -86.5), Color3.fromRGB(118, 151, 166), Enum.Material.Metal)
	for i = 1, 3 do
		box(model, "Drawer" .. i, Vector3.new(3.8, 0.2, 0.1), Vector3.new(2.2, base + 1.6 + i * 2, -84.65), C.navyDark, Enum.Material.Metal, { CanCollide = false })
	end
	local prompt = addPrompt(desk, "consult_station", "Konsultasi Mahasiswa", "Kantor Dosen", Vector3.new(0, 0.8, 2.7))
	prompt.MaxActivationDistance = 14
	planter(model, Vector3.new(-26.2, base, -56.5))
	planter(model, Vector3.new(2.2, base, -56.5))
	addTextSign(model, "BuildingSign", Vector3.new(25, 4.2, 0.5), CFrame.lookAt(Vector3.new(-12, base + 13.9, -55.35), Vector3.new(-12, base + 13.9, -51)), "KANTOR DOSEN", "Konsultasi • Administrasi", { strokeColor = C.teal })
	model.Parent = main
	return model
end

local function buildResearchLab(main: Instance)
	local model, base = shell(main, "LabRiset", 46, -72, 42, 34, 14, Color3.fromRGB(224, 236, 242), Color3.fromRGB(214, 228, 238), C.purple)
	-- floor chequer strips
	box(model, "LabStripeA", Vector3.new(40, 0.05, 1.2), Vector3.new(46, 0.33, -84), C.teal, Enum.Material.SmoothPlastic, { CanCollide = false })
	box(model, "LabStripeB", Vector3.new(40, 0.05, 1.2), Vector3.new(46, 0.33, -64), C.teal, Enum.Material.SmoothPlastic, { CanCollide = false })
	-- back shelves with flasks
	box(model, "Shelf", Vector3.new(24, 0.5, 3), Vector3.new(46, base + 7.2, -88.2), C.woodDark, Enum.Material.Wood)
	for i = 0, 5 do
		local x = 36 + i * 4
		local col = if i % 3 == 0 then C.teal elseif i % 3 == 1 then C.gold else C.coral
		cyl(model, "Flask" .. i, 2.3, 1.6, Vector3.new(x, base + 8.6, -88.2), col, Enum.Material.Neon, { CanCollide = false })
		cyl(model, "FlaskNeck" .. i, 1.3, 0.7, Vector3.new(x, base + 10.2, -88.2), C.glass, Enum.Material.Glass, { CanCollide = false })
	end
	addBoard(model, "ResearchBoard", Vector3.new(20, 6.5, 0.3), CFrame.lookAt(Vector3.new(46, base + 9.3, -89.72), Vector3.new(46, base + 9.3, -85)), {
		"LAB RISET",
		"Data → Analisis → Publikasi",
	}, { fg = C.white, fg2 = Color3.fromRGB(204, 188, 242), bg = C.purple, firstHeight = 44 })
	-- benches
	box(model, "BenchL", Vector3.new(13, 0.4, 4.6), Vector3.new(35.5, base + 3.1, -72), C.navyDark, Enum.Material.Metal)
	box(model, "BenchR", Vector3.new(13, 0.4, 4.6), Vector3.new(56.5, base + 3.1, -72), C.navyDark, Enum.Material.Metal)
	for i = 0, 1 do
		local x = 42 + i * 8
		box(model, "TerminalBase" .. i, Vector3.new(4.4, 0.8, 2.6), Vector3.new(x, base + 3.7, -73), C.navyDark, Enum.Material.Metal)
		box(model, "Terminal" .. i, Vector3.new(3.8, 2.6, 0.3), Vector3.new(x, base + 5.4, -73.5), C.navyDark, Enum.Material.SmoothPlastic)
		box(model, "TerminalScreen" .. i, Vector3.new(3.2, 2, 0.1), Vector3.new(x, base + 5.4, -73.25), C.teal, Enum.Material.Neon, { CanCollide = false })
	end
	-- central research terminal
	local terminal = box(model, "ResearchTerminal", Vector3.new(8, 3.4, 3.2), Vector3.new(46, base + 1.7, -68.5), C.purple, Enum.Material.SmoothPlastic)
	box(model, "TerminalTop", Vector3.new(8.8, 0.35, 4), Vector3.new(46, base + 3.55, -68.5), C.navyDark, Enum.Material.Metal)
	box(model, "TerminalGlow", Vector3.new(5.5, 0.25, 2.2), Vector3.new(46, base + 3.8, -68.5), C.teal, Enum.Material.Neon, { CanCollide = false })
	addPrompt(terminal, "research_station", "Buka Penelitian", "Lab Riset", Vector3.new(0, 1.5, 2.3))
	addTextSign(model, "BuildingSign", Vector3.new(27, 4.2, 0.5), CFrame.lookAt(Vector3.new(46, base + 14.9, -53.55), Vector3.new(46, base + 14.9, -49)), "LAB RISET", "Research & Publication", { strokeColor = C.gold })
	model.Parent = main
	return model
end

local function buildLibrary(main: Instance)
	local model, base = shell(main, "Perpustakaan", 88, -34, 38, 40, 17, Color3.fromRGB(244, 232, 209), Color3.fromRGB(241, 222, 193), Color3.fromRGB(122, 62, 54))
	-- bookshelves at the back and sides
	local shelfPositions = {
		{ x = 74, z = -51.2, w = 9 }, { x = 86, z = -51.2, w = 9 }, { x = 98, z = -51.2, w = 9 },
		{ x = 70.2, z = -34, w = 9, side = true }, { x = 105.8, z = -34, w = 9, side = true },
	}
	for i, s in ipairs(shelfPositions) do
		if s.side then
			box(model, "Shelf" .. i, Vector3.new(2.6, 10, 12), Vector3.new(s.x, base + 5, s.z), C.woodDark, Enum.Material.Wood)
			for j = 0, 3 do
				box(model, "ShelfBook" .. i .. "_" .. j, Vector3.new(0.2, 1.6, 9.5), Vector3.new(s.x + (if s.x < 88 then 1.4 else -1.4), base + 2 + j * 2.1, s.z), (if j % 2 == 0 then C.coral else C.gold), Enum.Material.SmoothPlastic, { CanCollide = false })
			end
		else
			box(model, "Shelf" .. i, Vector3.new(s.w, 10, 2.8), Vector3.new(s.x, base + 5, s.z), C.woodDark, Enum.Material.Wood)
			for j = 0, 3 do
				box(model, "ShelfBook" .. i .. "_" .. j, Vector3.new(s.w - 1.4, 1.6, 0.2), Vector3.new(s.x, base + 2 + j * 2.1, s.z + 1.45), (if (i + j) % 2 == 0 then C.teal else C.gold), Enum.Material.SmoothPlastic, { CanCollide = false })
			end
		end
	end
	-- reading table
	box(model, "ReadingTable", Vector3.new(14, 0.5, 6), Vector3.new(88, base + 2.8, -30), C.wood, Enum.Material.Wood)
	box(model, "TableLegA", Vector3.new(0.6, 2.8, 4.4), Vector3.new(82.8, base + 1.4, -30), C.navyDark, Enum.Material.Metal)
	box(model, "TableLegB", Vector3.new(0.6, 2.8, 4.4), Vector3.new(93.2, base + 1.4, -30), C.navyDark, Enum.Material.Metal)
	box(model, "LampShade", Vector3.new(3, 1.2, 3), Vector3.new(88, base + 5.2, -30), C.gold, Enum.Material.Neon, { CanCollide = false })
	-- rug
	box(model, "Rug", Vector3.new(20, 0.06, 14), Vector3.new(88, 0.33, -22), C.tealDark, Enum.Material.Fabric, { CanCollide = false })
	-- front book stand
	local stand = box(model, "BookStand", Vector3.new(6.5, 3.1, 3.2), Vector3.new(76.5, base + 1.55, -18.5), C.woodDark, Enum.Material.Wood)
	box(model, "StandBookA", Vector3.new(3.2, 1.9, 0.5), Vector3.new(75.4, base + 3.7, -18.3), C.coral, Enum.Material.SmoothPlastic, { Rotation = CFrame.Angles(math.rad(-14), 0, 0) })
	box(model, "StandBookB", Vector3.new(2.8, 1.7, 0.5), Vector3.new(78, base + 3.65, -18.3), C.gold, Enum.Material.SmoothPlastic, { Rotation = CFrame.Angles(math.rad(-14), 0, 0) })
	addPrompt(stand, "library", "Baca Referensi", "Perpustakaan", Vector3.new(0, 1.6, 2.3))
	addTextSign(model, "BuildingSign", Vector3.new(25, 4.2, 0.5), CFrame.lookAt(Vector3.new(88, base + 18.1, -13.35), Vector3.new(88, base + 18.1, -9)), "PERPUSTAKAAN", "Baca • Riset • Tenang", { strokeColor = C.gold })
	model.Parent = main
	return model
end

local function buildCanteen(main: Instance)
	local model = Instance.new("Model")
	model.Name = "KantinNusantara"
	local cx, cz = -78, 36
	local base = 0.3
	box(model, "Floor", Vector3.new(42, 0.3, 30), Vector3.new(cx, 0.15, cz), Color3.fromRGB(244, 222, 185), Enum.Material.Concrete)
	for _, dx in ipairs({ -19.5, 19.5 }) do
		for _, dz in ipairs({ -13.5, 13.5 }) do
			box(model, "Pillar", Vector3.new(1.4, 12, 1.4), Vector3.new(cx + dx, base + 6, cz + dz), C.tealDark, Enum.Material.SmoothPlastic)
		end
	end
	box(model, "Roof", Vector3.new(45, 0.9, 33), Vector3.new(cx, base + 12.3, cz), C.red, Enum.Material.SmoothPlastic, { CanCollide = false })
	for i = 0, 6 do
		box(model, "AwningStripe" .. i, Vector3.new(2.6, 0.25, 33.4), Vector3.new(cx - 18 + i * 6, base + 12.85, cz), C.cream, Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	-- back counter
	local counter = box(model, "Counter", Vector3.new(28, 3.4, 4.2), Vector3.new(cx, base + 1.7, cz - 10), C.wood, Enum.Material.Wood)
	box(model, "CounterTop", Vector3.new(29, 0.4, 5), Vector3.new(cx, base + 3.6, cz - 10), C.cream, Enum.Material.SmoothPlastic)
	-- menu board
	addBoard(model, "MenuBoard", Vector3.new(23, 6.4, 0.4), CFrame.lookAt(Vector3.new(cx, base + 8.3, cz - 13.6), Vector3.new(cx, base + 8.3, cz - 9)), {
		"KANTIN NUSANTARA",
		"Kopi Dosen • Gorengan • Nasi Padang",
	}, { bg = C.navyDark, fg = C.gold, fg2 = C.white, firstHeight = 44 })
	-- food props
	for i = 0, 3 do
		cyl(model, "FoodBowl" .. i, 0.8, 2.2, Vector3.new(cx - 9 + i * 6, base + 4.2, cz - 10), (if i % 2 == 0 then C.orange else C.gold), Enum.Material.SmoothPlastic, { CanCollide = false })
		ball(model, "FoodItem" .. i, Vector3.new(1.5, 1.1, 1.5), Vector3.new(cx - 9 + i * 6, base + 4.8, cz - 10), (if i % 2 == 0 then C.coral else C.green), Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	-- bar stools
	for i = 0, 3 do
		cyl(model, "StoolSeat" .. i, 0.5, 2.1, Vector3.new(cx - 10 + i * 6.6, base + 2.0, cz - 4.6), C.coral, Enum.Material.SmoothPlastic)
		cyl(model, "StoolLeg" .. i, 2.0, 0.5, Vector3.new(cx - 10 + i * 6.6, base + 1.0, cz - 4.6), C.navyDark, Enum.Material.Metal)
	end
	-- tables
	for i, dx in ipairs({ -11, 6, 15 }) do
		local tz = cz + 6
		cyl(model, "TableTop" .. i, 0.4, 6, Vector3.new(cx + dx, base + 2.7, tz), C.cream, Enum.Material.SmoothPlastic)
		cyl(model, "TableLeg" .. i, 2.7, 0.7, Vector3.new(cx + dx, base + 1.35, tz), C.navyDark, Enum.Material.Metal)
		for j = -1, 1, 2 do
			cyl(model, "TableStool" .. i .. "_" .. j, 1.6, 1.8, Vector3.new(cx + dx + j * 4.2, base + 0.8, tz), C.teal, Enum.Material.SmoothPlastic)
		end
	end
	addPrompt(counter, "shop", "Beli Makanan & Minuman", "Kantin Nusantara", Vector3.new(0, 1.3, 3.0))
	addTextSign(model, "BuildingSign", Vector3.new(29, 4.2, 0.5), CFrame.lookAt(Vector3.new(cx, base + 13.7, cz + 16.6), Vector3.new(cx, base + 13.7, cz + 21)), "KANTIN NUSANTARA", "Kopi • Gorengan • Nasi Padang", { bg = Color3.fromRGB(122, 46, 38), strokeColor = C.gold })
	model.Parent = main
	return model
end

local function buildMeetingRoom(main: Instance)
	local model, base = shell(main, "RuangRapat", 80, 38, 38, 32, 14, Color3.fromRGB(228, 235, 244), Color3.fromRGB(221, 229, 240), C.navy)
	-- table
	local table = box(model, "MeetingTable", Vector3.new(22, 0.45, 8), Vector3.new(80, base + 3.15, 38), C.woodDark, Enum.Material.Wood)
	box(model, "MeetingTableBase", Vector3.new(16, 3, 4), Vector3.new(80, base + 1.5, 38), C.navyDark, Enum.Material.Metal)
	-- chairs
	for i = 0, 3 do
		local x = 72.5 + i * 5
		for _, dz in ipairs({ -5.6, 5.6 }) do
			box(model, "ChairSeat", Vector3.new(3.3, 0.45, 3.2), Vector3.new(x, base + 2.2, 38 + dz), C.teal, Enum.Material.SmoothPlastic)
			box(model, "ChairBack", Vector3.new(3.3, 3.3, 0.4), Vector3.new(x, base + 3.9, 38 + dz + (if dz > 0 then 1.5 else -1.5)), C.navyDark, Enum.Material.SmoothPlastic)
			box(model, "ChairLeg", Vector3.new(2.4, 2.2, 2.4), Vector3.new(x, base + 1.1, 38 + dz), C.navyDark, Enum.Material.Metal)
		end
	end
	-- screen
	addBoard(model, "MeetingScreen", Vector3.new(18, 8, 0.35), CFrame.lookAt(Vector3.new(80, base + 8.6, 53.6), Vector3.new(80, base + 8.6, 50)), {
		"RAPAT KOORDINASI",
		"Agenda: Jadwal Ujian & Akreditasi",
		"Ikut rapat untuk mendapat pengalaman administrasi",
	}, { bg = C.navyDark, fg = C.gold, fg2 = C.white, firstHeight = 46 })
	addPrompt(table, "meeting", "Ikuti Rapat Koordinasi", "Ruang Rapat", Vector3.new(0, 1.2, 5.3))
	planter(model, Vector3.new(62.5, base, 54.2))
	planter(model, Vector3.new(97.5, base, 54.2))
	addTextSign(model, "BuildingSign", Vector3.new(25, 4.2, 0.5), CFrame.lookAt(Vector3.new(80, base + 14.9, 55.35), Vector3.new(80, base + 14.9, 59)), "RUANG RAPAT", "Dekan • Prodi • Koordinasi", { strokeColor = C.gold })
	-- note: sign faces +Z toward south using lookAt +Z
	model.Parent = main
	return model
end

local function buildPortal(main: Instance)
	local model = Instance.new("Model")
	model.Name = "PortalKampus"
	local cx, cz = -40, 52
	-- pillars
	box(model, "PillarL", Vector3.new(2.4, 13, 2.4), Vector3.new(cx - 8, 6.5, cz), C.navy, Enum.Material.SmoothPlastic)
	box(model, "PillarR", Vector3.new(2.4, 13, 2.4), Vector3.new(cx + 8, 6.5, cz), C.navy, Enum.Material.SmoothPlastic)
	box(model, "TopBeam", Vector3.new(20, 2.2, 3.2), Vector3.new(cx, 13.2, cz), C.tealDark, Enum.Material.SmoothPlastic, { CanCollide = false })
	addTextSign(model, "PortalSign", Vector3.new(19, 2.5, 0.4), CFrame.lookAt(Vector3.new(cx, 13.2, cz + 1.75), Vector3.new(cx, 13.2, cz + 5)), "PORTAL KAMPUS", "Menuju Lahan Kampusmu", { bg = C.navyDark, strokeColor = C.gold })
	-- glowing pad
	local pad = box(model, "PortalPad", Vector3.new(11, 0.3, 11), Vector3.new(cx, 0.35, cz), C.teal, Enum.Material.Neon, { Transparency = 0.15 })
	box(model, "PadInner", Vector3.new(7.5, 0.08, 7.5), Vector3.new(cx, 0.54, cz), Color3.fromRGB(164, 255, 230), Enum.Material.Neon, { CanCollide = false })
	cyl(model, "PadRing", 0.12, 14, Vector3.new(cx, 0.5, cz), C.gold, Enum.Material.Neon, { CanCollide = false })
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(96, 255, 224)
	light.Brightness = 2.2
	light.Range = 18
	light.Parent = pad
	addPrompt(pad, "campus_teleport", "Menuju Kampus Saya", "Portal Kampus", Vector3.new(0, 2.2, 0), 10)
	for i = 0, 3 do
		box(model, "PadCorner" .. i, Vector3.new(1.4, 1.4, 1.4), Vector3.new(cx + (if i % 2 == 0 then -6.2 else 6.2), 1.0, cz + (if i < 2 then -6.2 else 6.2)), C.gold, Enum.Material.Neon, { CanCollide = false, Rotation = CFrame.Angles(0, math.rad(45), 0) })
	end
	model.Parent = main
	return model
end

local function buildLeaderboard(main: Instance)
	local model = Instance.new("Model")
	model.Name = "PapanPeringkat"
	local cx, cz = 36, 44
	box(model, "PostL", Vector3.new(1.2, 12, 1.2), Vector3.new(cx - 8.5, 6, cz), C.navyDark, Enum.Material.Metal)
	box(model, "PostR", Vector3.new(1.2, 12, 1.2), Vector3.new(cx + 8.5, 6, cz), C.navyDark, Enum.Material.Metal)
	local board = box(model, "Board", Vector3.new(21, 13, 0.8), Vector3.new(cx, 10.3, cz), C.navyDark, Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false })
	board.CFrame = CFrame.lookAt(Vector3.new(cx, 10.3, cz), Vector3.new(cx, 10.3, cz + 10))
	local gui = Instance.new("SurfaceGui")
	gui.Name = "LeaderboardSurface"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 36
	gui.LightInfluence = 0
	gui.Parent = board
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -30, 0, 70)
	title.Position = UDim2.new(0, 15, 0, 8)
	title.Font = Enum.Font.FredokaOne
	title.TextColor3 = C.gold
	title.TextScaled = true
	title.Text = "DOSEN TERBAIK"
	title.Parent = gui
	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.BackgroundTransparency = 1
	sub.Size = UDim2.new(1, -30, 0, 34)
	sub.Position = UDim2.new(0, 15, 0, 76)
	sub.Font = Enum.Font.GothamBold
	sub.TextColor3 = Color3.fromRGB(160, 196, 224)
	sub.TextScaled = true
	sub.Text = "Peringkat Kampus Global"
	sub.Parent = gui
	for i = 1, 5 do
		local row = Instance.new("TextLabel")
		row.Name = "Row" .. i
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -40, 0, 46)
		row.Position = UDim2.new(0, 20, 0, 126 + (i - 1) * 56)
		row.Font = Enum.Font.GothamBold
		row.TextColor3 = if i == 1 then C.gold else C.white
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextScaled = true
		row.Text = i .. ".  —"
		row.Parent = gui
	end
	model.Parent = main
	return model
end

local function buildCenterpiece(main: Instance)
	local model = Instance.new("Model")
	model.Name = "TuguIlmu"
	local cx, cz = 0, 4
	-- circular mosaic
	cyl(model, "MosaicOuter", 0.08, 46, Vector3.new(cx, 0.24, cz), Color3.fromRGB(210, 198, 174), Enum.Material.Concrete, { CanCollide = false })
	cyl(model, "MosaicInner", 0.1, 34, Vector3.new(cx, 0.25, cz), Color3.fromRGB(245, 232, 202), Enum.Material.Concrete, { CanCollide = false })
	cyl(model, "MosaicTealRing", 0.12, 37, Vector3.new(cx, 0.255, cz), C.teal, Enum.Material.SmoothPlastic, { CanCollide = false })
	-- fountain / planter base
	cyl(model, "Base", 1.6, 23, Vector3.new(cx, 1.0, cz), C.stone, Enum.Material.Concrete)
	cyl(model, "Water", 0.35, 20.5, Vector3.new(cx, 1.92, cz), Color3.fromRGB(95, 196, 224), Enum.Material.Neon, { CanCollide = false, Transparency = 0.12 })
	cyl(model, "PoolRim", 0.5, 24, Vector3.new(cx, 1.75, cz), C.gold, Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = 0.1 })
	-- pedestal + column
	cyl(model, "Pedestal", 1.2, 7.5, Vector3.new(cx, 2.6, cz), C.navy, Enum.Material.SmoothPlastic)
	box(model, "Column", Vector3.new(3.2, 7.2, 3.2), Vector3.new(cx, 6.6, cz), C.cream, Enum.Material.SmoothPlastic)
	box(model, "ColumnBand", Vector3.new(3.6, 0.6, 3.6), Vector3.new(cx, 8.8, cz), C.gold, Enum.Material.SmoothPlastic)
	-- graduation cap
	local capCF = CFrame.new(cx, 10.5, cz) * CFrame.Angles(0, math.rad(45), 0)
	part(model, "CapBoard", Vector3.new(12.5, 0.7, 12.5), capCF, C.navy, Enum.Material.SmoothPlastic, { CanCollide = false })
	box(model, "CapCrown", Vector3.new(4.4, 2.0, 4.4), Vector3.new(cx, 9.55, cz), C.navy, Enum.Material.SmoothPlastic, { CanCollide = false })
	cyl(model, "CapButton", 0.3, 1.2, Vector3.new(cx, 10.95, cz), C.gold, Enum.Material.Neon, { CanCollide = false })
	-- tassel
	part(model, "TasselCord", Vector3.new(0.18, 0.18, 6.4), CFrame.new(cx + 0.0, 10.92, cz) * CFrame.Angles(0, math.rad(-45), 0) * CFrame.new(0, 0, 3.2), C.gold, Enum.Material.Neon, { CanCollide = false })
	ball(model, "TasselEnd", Vector3.new(1.1, 1.1, 1.1), Vector3.new(cx + 4.8, 10.7, cz + 4.8), C.gold, Enum.Material.Neon, { CanCollide = false })
	model.Parent = main
	return model
end

local function buildEntrance(main: Instance)
	local model = Instance.new("Model")
	model.Name = "GerbangKampus"
	box(model, "GatePillarL", Vector3.new(3, 15, 3), Vector3.new(-15, 7.5, 90), C.navy, Enum.Material.SmoothPlastic)
	box(model, "GatePillarR", Vector3.new(3, 15, 3), Vector3.new(15, 7.5, 90), C.navy, Enum.Material.SmoothPlastic)
	box(model, "GateBeam", Vector3.new(33, 2.4, 3.2), Vector3.new(0, 15, 90), C.tealDark, Enum.Material.SmoothPlastic, { CanCollide = false })
	addTextSign(model, "GateSign", Vector3.new(31, 4.6, 0.5), CFrame.lookAt(Vector3.new(0, 18.2, 90), Vector3.new(0, 18.2, 94)), "KAMPUS NUSANTARA", "DOSEN SIMULATOR", { bg = C.navyDark, strokeColor = C.gold })
	-- welcome mat path
	box(model, "Path", Vector3.new(16, 0.2, 26), Vector3.new(0, 0.02, 91), Color3.fromRGB(232, 222, 200), Enum.Material.Concrete)
	model.Parent = main
	return model
end

function WorldBuilder.BuildStaticWorld()
	local existing = workspace:FindFirstChild("DosenWorld")
	if existing then
		existing:Destroy()
	end

	-- Clean default baseplate / spawn
	for _, child in ipairs(workspace:GetChildren()) do
		if child.Name == "Baseplate" or child.ClassName == "SpawnLocation" then
			child:Destroy()
		end
	end

	local world = Instance.new("Folder")
	world.Name = "DosenWorld"
	local main = Instance.new("Folder")
	main.Name = "MainCampus"
	main.Parent = world

	-- Ground
	box(world, "Ground", Vector3.new(960, 1, 1200), Vector3.new(0, -0.5, 390), C.grass, Enum.Material.Grass, { CanCollide = true })
	-- Plaza
	box(main, "Plaza", Vector3.new(232, 0.3, 142), Vector3.new(0, 0.05, 9), C.plaza, Enum.Material.Concrete)
	-- Walkway stripes
	box(main, "WalkwayMain", Vector3.new(18, 0.06, 52), Vector3.new(0, 0.22, 39), Color3.fromRGB(238, 231, 215), Enum.Material.Concrete, { CanCollide = false })
	box(main, "WalkwayNorth", Vector3.new(18, 0.06, 46), Vector3.new(0, 0.22, -36), Color3.fromRGB(238, 231, 215), Enum.Material.Concrete, { CanCollide = false })
	box(main, "StripeTeal", Vector3.new(19, 0.07, 1.2), Vector3.new(0, 0.23, 60), C.teal, Enum.Material.SmoothPlastic, { CanCollide = false })
	box(main, "StripeGold", Vector3.new(19, 0.07, 0.8), Vector3.new(0, 0.23, 61.6), C.gold, Enum.Material.SmoothPlastic, { CanCollide = false })
	-- grass islands
	for _, x in ipairs({ -118, 118 }) do
		for _, z in ipairs({ -10, 30, 62 }) do
			box(main, "GrassBed", Vector3.new(10, 0.22, 26), Vector3.new(x, 0.14, z), C.grassDark, Enum.Material.Grass, { CanCollide = false })
		end
	end

	-- Buildings
	buildClassroom(main)
	buildOffice(main)
	buildResearchLab(main)
	buildLibrary(main)
	buildCanteen(main)
	buildMeetingRoom(main)
	buildPortal(main)
	buildLeaderboard(main)
	buildCenterpiece(main)
	buildEntrance(main)

	-- Guide NPC
	local guide = blockNpc(main, "BuRina", Vector3.new(22, 0.2, 39), math.rad(200), {
		shirt = C.tealDark,
		pants = C.navyDark,
		skin = Color3.fromRGB(238, 199, 162),
		hair = Color3.fromRGB(48, 32, 28),
	}, "Bu Rina\nDosen Senior • Panduan", { badge = C.gold })
	local guidePrompt = Instance.new("ProximityPrompt")
	guidePrompt.Name = "Prompt_guide"
	guidePrompt.ActionText = "Tanya Panduan"
	guidePrompt.ObjectText = "Bu Rina"
	guidePrompt.KeyboardKeyCode = Enum.KeyCode.E
	guidePrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	guidePrompt.HoldDuration = 0
	guidePrompt.MaxActivationDistance = 12
	guidePrompt.RequiresLineOfSight = false
	guidePrompt:SetAttribute("Action", "guide")
	guidePrompt.Parent = guide:FindFirstChild("Torso") or guide.PrimaryPart

	-- Trees
	local treePositions = {
		{ -128, -46, 1.15 }, { -130, -8, 1.0 }, { -128, 28, 1.2 }, { -126, 62, 0.95 },
		{ 128, -46, 1.1 }, { 130, -8, 1.0 }, { 128, 28, 1.15 }, { 126, 62, 0.95 },
		{ -34, -108, 1.35 }, { -6, -110, 1.1 }, { 24, -107, 1.25 }, { 52, -109, 1.05 }, { 82, -106, 1.3 },
		{ -26, 84, 1.1 }, { 28, 86, 1.15 }, { -58, 84, 0.95 }, { 60, 86, 1.0 },
	}
	for _, t in ipairs(treePositions) do
		tree(main, Vector3.new(t[1], 0, t[2]), t[3])
	end
	-- Lamps
	for _, pos in ipairs({
		Vector3.new(-106, 0.2, 62), Vector3.new(106, 0.2, 62), Vector3.new(-106, 0.2, 12), Vector3.new(106, 0.2, 12),
		Vector3.new(-106, 0.2, -40), Vector3.new(106, 0.2, -40), Vector3.new(-22, 0.2, 74), Vector3.new(22, 0.2, 74),
	}) do
		lamp(main, pos)
	end
	-- Benches around centerpiece
	bench(main, Vector3.new(-26, 0.2, 4), 90)
	bench(main, Vector3.new(26, 0.2, 4), -90)
	bench(main, Vector3.new(0, 0.2, -31), 0)
	bench(main, Vector3.new(0, 0.2, 33), 180)
	-- Planters
	planter(main, Vector3.new(-108, 0.2, -46))
	planter(main, Vector3.new(108, 0.2, -46))
	planter(main, Vector3.new(-108, 0.2, 68))
	planter(main, Vector3.new(108, 0.2, 68))

	-- Spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnKampus"
	spawn.Anchored = true
	spawn.Size = Vector3.new(11, 0.4, 11)
	spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.35, 52), Vector3.new(0, 0.35, 40))
	spawn.Color = C.teal
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.BottomSurface = Enum.SurfaceType.Smooth
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 0.15
	spawn.Parent = world
	box(world, "SpawnInner", Vector3.new(7.6, 0.06, 7.6), Vector3.new(0, 0.58, 52), Color3.fromRGB(208, 248, 236), Enum.Material.Neon, { CanCollide = false })
	addBillboard(spawn, spawn, "AREA MULAI", { offset = Vector3.new(0, 2.4, 0), size = UDim2.fromOffset(170, 36), color = C.gold, maxDistance = 45 })

	world.Parent = workspace

	-- Lighting: warm midday sun, no heavy post-processing (bloom/atmosphere washed the scene out).
	local Lighting = game:GetService("Lighting")
	for _, c in ipairs(Lighting:GetChildren()) do
		if c.ClassName == "Atmosphere" or c.ClassName == "BloomEffect" or c.ClassName == "SunRaysEffect" or c.ClassName == "ColorCorrectionEffect" or c.ClassName == "DepthOfFieldEffect" then
			c:Destroy()
		end
	end
	Lighting.ClockTime = 14
	Lighting.Brightness = 1
	Lighting.ExposureCompensation = 0
	Lighting.Ambient = Color3.fromRGB(70, 70, 70)
	Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = 0
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.2
	Lighting.FogEnd = 100000
	Lighting.FogStart = 100000

	-- Make sure a sane default camera-free environment exists.
	pcall(function()
		game:GetService("StarterGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
	end)
	return world
end

-- ---------------------------------------------------------------------------
-- Personal plot visuals
-- ---------------------------------------------------------------------------
function WorldBuilder.BuildPlotBase(ownerName: string, owned: boolean, origin: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "Plot"
	local padBase = Color3.fromRGB(222, 214, 196)
	local borderColor = if owned then C.teal else Color3.fromRGB(168, 170, 170)
	box(model, "Slab", Vector3.new(104, 0.4, 92), origin + Vector3.new(0, 0.2, 0), padBase, Enum.Material.Concrete)
	box(model, "BorderN", Vector3.new(104, 0.25, 1.2), origin + Vector3.new(0, 0.54, -45.4), borderColor, Enum.Material.Neon, { CanCollide = false })
	box(model, "BorderS", Vector3.new(104, 0.25, 1.2), origin + Vector3.new(0, 0.54, 45.4), borderColor, Enum.Material.Neon, { CanCollide = false })
	box(model, "BorderW", Vector3.new(1.2, 0.25, 92), origin + Vector3.new(-51.4, 0.54, 0), borderColor, Enum.Material.Neon, { CanCollide = false })
	box(model, "BorderE", Vector3.new(1.2, 0.25, 92), origin + Vector3.new(51.4, 0.54, 0), borderColor, Enum.Material.Neon, { CanCollide = false })
	-- path to sign
	box(model, "EntryPath", Vector3.new(8, 0.08, 24), origin + Vector3.new(0, 0.45, 29), Color3.fromRGB(240, 230, 207), Enum.Material.Concrete, { CanCollide = false })

	-- pads
	for i = 1, Config.PLOT.pads do
		local pos = Config.plotPadPosition(1, i) - Config.plotOrigin(1) + origin
		local pad = box(model, "Pad" .. i, Config.PLOT.padSize, pos + Vector3.new(0, 0.24, 0), Color3.fromRGB(238, 232, 218), Enum.Material.Concrete, { CanCollide = false })
		pad:SetAttribute("PadIndex", i)
		-- corner posts
		for j = 0, 3 do
			local dx = if j % 2 == 0 then -9.2 else 9.2
			local dz = if j < 2 then -10.2 else 10.2
			box(model, "PadPost" .. i .. "_" .. j, Vector3.new(1.2, 0.3, 1.2), pos + Vector3.new(dx, 0.5, dz), borderColor, Enum.Material.Neon, { CanCollide = false })
		end
		local bb = Instance.new("BillboardGui")
		bb.Name = "PadLabel"
		bb.Adornee = pad
		bb.Size = UDim2.fromOffset(150, 34)
		bb.StudsOffset = Vector3.new(0, 1.2, 0)
		bb.MaxDistance = 110
		bb.LightInfluence = 0
		bb.Parent = pad
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextColor3 = C.navy
		label.TextStrokeTransparency = 0.4
		label.TextStrokeColor3 = C.white
		label.TextScaled = true
		label.Text = "LAHAN " .. i .. " • KOSONG"
		label.Parent = bb
	end

	-- sign
	box(model, "SignPostL", Vector3.new(1.2, 10, 1.2), origin + Vector3.new(-10, 5.2, 36), C.navyDark, Enum.Material.Metal)
	box(model, "SignPostR", Vector3.new(1.2, 10, 1.2), origin + Vector3.new(10, 5.2, 36), C.navyDark, Enum.Material.Metal)
	local sign = Instance.new("Part")
	sign.Name = "PlotSign"
	sign.Anchored = true
	sign.Size = Vector3.new(26, 8, 0.6)
	sign.CFrame = CFrame.lookAt(origin + Vector3.new(0, 9.2, 36), origin + Vector3.new(0, 9.2, 46))
	sign.Color = C.navyDark
	sign.Material = Enum.Material.SmoothPlastic
	sign.CanCollide = false
	sign.CanQuery = false
	sign.Parent = model

	local gui = Instance.new("SurfaceGui")
	gui.Name = "PlotSignGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 32
	gui.LightInfluence = 0
	gui.Parent = sign
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -24, 0, 66)
	title.Position = UDim2.new(0, 12, 0, 10)
	title.Font = Enum.Font.FredokaOne
	title.TextColor3 = C.gold
	title.TextScaled = true
	title.Text = "LAHAN KAMPUS"
	title.Parent = gui
	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "Subtitle"
	subtitle.BackgroundTransparency = 1
	subtitle.Size = UDim2.new(1, -24, 0, 52)
	subtitle.Position = UDim2.new(0, 12, 0, 84)
	subtitle.Font = Enum.Font.GothamBold
	subtitle.TextColor3 = C.white
	subtitle.TextScaled = true
	subtitle.Text = ownerName
	subtitle.Parent = gui
	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.BackgroundTransparency = 1
	status.Size = UDim2.new(1, -24, 0, 56)
	status.Position = UDim2.new(0, 12, 0, 152)
	status.Font = Enum.Font.GothamBold
	status.TextColor3 = if owned then Color3.fromRGB(110, 240, 190) else Color3.fromRGB(255, 164, 146)
	status.TextScaled = true
	status.Text = if owned then "SIAP DIKELOLA" else "BELUM DIMILIKI • " .. string.upper(fmtMoney(Config.PLOT.landCost))
	status.Parent = gui

	local prompt = addPrompt(sign, "plot_manage", if owned then "Kelola Kampus" else "Beli Lahan Kampus", "Lahan Kampus", Vector3.new(0, 0, 2.4), 18)
	prompt.Enabled = true
	if owned then
		-- return portal
		local pad = box(model, "ReturnPad", Vector3.new(8, 0.25, 8), origin + Vector3.new(40, 0.55, 38), C.teal, Enum.Material.Neon, { Transparency = 0.15 })
		box(model, "ReturnPadInner", Vector3.new(5, 0.08, 5), origin + Vector3.new(40, 0.7, 38), Color3.fromRGB(205, 255, 242), Enum.Material.Neon, { CanCollide = false })
		addPrompt(pad, "plot_return", "Kembali ke Kampus Utama", "Portal Pulang", Vector3.new(0, 2, 0), 10)
	else
		box(model, "GateBarrier", Vector3.new(44, 1.2, 1.2), origin + Vector3.new(0, 1.2, 25), Color3.fromRGB(196, 76, 66), Enum.Material.Neon, { Transparency = 0.15 })
		for i = -3, 3 do
			box(model, "BarrierStripe" .. i, Vector3.new(2.4, 1.25, 1.26), origin + Vector3.new(i * 6.4, 1.2, 25), C.white, Enum.Material.SmoothPlastic, { CanCollide = false })
		end
	end
	return model
end

function WorldBuilder.UpdatePlotSign(plotModel: Instance, ownerName: string, owned: boolean, statusText: string)
	local sign = plotModel:FindFirstChild("PlotSign", true)
	if not sign then
		return
	end
	local gui = sign:FindFirstChild("PlotSignGui")
	if not gui then
		return
	end
	local subtitle = gui:FindFirstChild("Subtitle")
	local status = gui:FindFirstChild("Status")
	if subtitle then
		subtitle.Text = ownerName
	end
	if status then
		status.Text = statusText
		status.TextColor3 = if owned then Color3.fromRGB(110, 240, 190) else Color3.fromRGB(255, 164, 146)
	end
	local prompt = sign:FindFirstChild("Prompt_plot_manage")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ActionText = if owned then "Kelola Kampus" else "Beli Lahan Kampus"
	end
end

-- ---------------------------------------------------------------------------
-- Mini facilities for personal plots
-- ---------------------------------------------------------------------------
local function facilitySign(model: Instance, baseY: number, width: number, text: string, sub: string, bg: Color3, yOff: number?, zOff: number?)
	addTextSign(model, "FacilitySign", Vector3.new(width, 2.6, 0.35), CFrame.lookAt(Vector3.new(0, baseY + (yOff or 11.4), zOff or 6.7), Vector3.new(0, baseY + (yOff or 11.4), (zOff or 6.7) + 4)), text, sub, { bg = bg, strokeColor = C.gold })
end

local function miniWindows(model: Instance, count: number, y: number, z: number, color: Color3, w: number?, h: number?, totalW: number?)
	local tw = totalW or 12
	local ww = w or 2.0
	local wh = h or 2.0
	for i = 0, count - 1 do
		local x = if count == 1 then 0 else -tw / 2 + (tw / (count - 1)) * i + (if count > 1 then (tw / (count - 1)) / 2 else 0)
		if count > 1 then
			x = -tw / 2 + tw * (i / (count - 1))
		end
		box(model, "Window" .. i, Vector3.new(ww, wh, 0.22), Vector3.new(x, y, z), color, Enum.Material.Neon, { CanCollide = false })
	end
end

local function miniDoor(model: Instance, y: number, z: number, color: Color3, w: number?, h: number?)
	box(model, "Door", Vector3.new(w or 2.8, h or 4.4, 0.25), Vector3.new(0, y, z), color, Enum.Material.SmoothPlastic, { CanCollide = false })
	box(model, "DoorKnob", Vector3.new(0.3, 0.3, 0.3), Vector3.new((w or 2.8) / 2 - 0.45, y, z + 0.2), C.gold, Enum.Material.Neon, { CanCollide = false })
end

function WorldBuilder.BuildFacility(typeId: string, level: number, padPos: Vector3): Model
	local cfg = Config.BUILDINGS[typeId]
	local stats = Config.buildingStats(typeId, level)
	local model = Instance.new("Model")
	model.Name = "Facility_" .. typeId
	model:SetAttribute("FacilityType", typeId)
	model:SetAttribute("Level", level)
	local baseY = 0.45
	local col = cfg and cfg.color or C.blue
	local label = (cfg and cfg.icon or "🏫") .. " " .. (cfg and cfg.name or typeId)
	local sub = "Level " .. level .. " / " .. Config.CAMPUS.maxLevel

	if typeId == "classroom" then
		box(model, "Foundation", Vector3.new(18, 0.7, 15), padPos + Vector3.new(0, baseY + 0.35, 0), C.cream, Enum.Material.Concrete)
		box(model, "Body", Vector3.new(17, 8.2, 13), padPos + Vector3.new(0, baseY + 4.7, 0), C.cream, Enum.Material.SmoothPlastic)
		miniWindows(model, 4, baseY + 5.0, padPos.Z + 6.6, C.glass, 2.6, 2.4, 14)
		miniDoor(model, baseY + 2.6, padPos.Z + 6.6, C.navy)
		box(model, "Roof", Vector3.new(19, 1.1, 15.2), padPos + Vector3.new(0, baseY + 9.35, 0), C.blue, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "RoofTrim", Vector3.new(19.4, 0.35, 15.6), padPos + Vector3.new(0, baseY + 8.85, 0), C.gold, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "FlagPole", Vector3.new(0.3, 4.5, 0.3), padPos + Vector3.new(6.5, baseY + 12, -3), C.navyDark, Enum.Material.Metal, { CanCollide = false })
		box(model, "FlagRed", Vector3.new(2.4, 1.2, 0.12), padPos + Vector3.new(7.8, baseY + 13.6, -3), C.red, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "FlagWhite", Vector3.new(2.4, 1.2, 0.12), padPos + Vector3.new(7.8, baseY + 12.4, -3), C.white, Enum.Material.SmoothPlastic, { CanCollide = false })
		facilitySign(model, baseY, 14, label, sub, C.navyDark, 10.9, 6.7)
	elseif typeId == "library" then
		box(model, "Foundation", Vector3.new(18, 0.7, 15), padPos + Vector3.new(0, baseY + 0.35, 0), Color3.fromRGB(236, 218, 190), Enum.Material.Concrete)
		box(model, "Body", Vector3.new(17, 10, 13), padPos + Vector3.new(0, baseY + 5.6, 0), Color3.fromRGB(240, 220, 188), Enum.Material.SmoothPlastic)
		miniWindows(model, 3, baseY + 5.8, padPos.Z + 6.6, Color3.fromRGB(255, 216, 136), 2.8, 4.2, 12)
		miniDoor(model, baseY + 2.6, padPos.Z + 6.6, C.woodDark, 2.6, 4.4)
		box(model, "Roof", Vector3.new(19, 1.2, 15.2), padPos + Vector3.new(0, baseY + 11.3, 0), Color3.fromRGB(122, 62, 54), Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "RoofTrim", Vector3.new(19.4, 0.35, 15.6), padPos + Vector3.new(0, baseY + 10.65, 0), C.gold, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "ColumnL", Vector3.new(1.3, 9, 1.3), padPos + Vector3.new(-7.4, baseY + 5, 7.2), C.cream, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "ColumnR", Vector3.new(1.3, 9, 1.3), padPos + Vector3.new(7.4, baseY + 5, 7.2), C.cream, Enum.Material.SmoothPlastic, { CanCollide = false })
		facilitySign(model, baseY, 14, label, sub, Color3.fromRGB(92, 44, 38), 12.8, 6.7)
	elseif typeId == "complab" then
		box(model, "Foundation", Vector3.new(18, 0.7, 15), padPos + Vector3.new(0, baseY + 0.35, 0), Color3.fromRGB(216, 235, 242), Enum.Material.Concrete)
		box(model, "Body", Vector3.new(17, 8.6, 13), padPos + Vector3.new(0, baseY + 4.9, 0), Color3.fromRGB(208, 231, 242), Enum.Material.SmoothPlastic)
		miniWindows(model, 4, baseY + 5.3, padPos.Z + 6.6, C.teal, 2.8, 2.2, 14)
		miniDoor(model, baseY + 2.6, padPos.Z + 6.6, C.tealDark)
		box(model, "Roof", Vector3.new(19, 1.0, 15.2), padPos + Vector3.new(0, baseY + 9.7, 0), C.tealDark, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "Antenna", Vector3.new(0.35, 4, 0.35), padPos + Vector3.new(-6, baseY + 12, -3.5), C.navyDark, Enum.Material.Metal, { CanCollide = false })
		ball(model, "AntennaTip", Vector3.new(1, 1, 1), padPos + Vector3.new(-6, baseY + 14.1, -3.5), C.coral, Enum.Material.Neon, { CanCollide = false })
		facilitySign(model, baseY, 14, label, sub, C.navyDark, 11.2, 6.7)
	elseif typeId == "reallab" then
		box(model, "Foundation", Vector3.new(18, 0.7, 15), padPos + Vector3.new(0, baseY + 0.35, 0), Color3.fromRGB(226, 220, 244), Enum.Material.Concrete)
		box(model, "Body", Vector3.new(17, 9, 13), padPos + Vector3.new(0, baseY + 5.1, 0), Color3.fromRGB(224, 216, 246), Enum.Material.SmoothPlastic)
		miniWindows(model, 3, baseY + 5.4, padPos.Z + 6.6, Color3.fromRGB(194, 164, 255), 3, 2.6, 12)
		miniDoor(model, baseY + 2.6, padPos.Z + 6.6, C.purple)
		ball(model, "Dome", Vector3.new(8.5, 8.5, 8.5), padPos + Vector3.new(0, baseY + 11.1, -1), Color3.fromRGB(204, 236, 248), Enum.Material.Glass, { CanCollide = false, Transparency = 0.15 })
		box(model, "DomeBase", Vector3.new(11, 0.7, 11), padPos + Vector3.new(0, baseY + 9.4, -1), C.purple, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "Antenna", Vector3.new(0.3, 3.2, 0.3), padPos + Vector3.new(0, baseY + 16, -1), C.navyDark, Enum.Material.Metal, { CanCollide = false })
		facilitySign(model, baseY, 14, label, sub, Color3.fromRGB(74, 52, 132), 12.2, 6.7)
	elseif typeId == "canteen" then
		box(model, "Foundation", Vector3.new(18, 0.5, 15), padPos + Vector3.new(0, baseY + 0.25, 0), Color3.fromRGB(246, 220, 178), Enum.Material.Concrete)
		for i = 0, 3 do
			local px = if i % 2 == 0 then -7.2 else 7.2
			local pz = if i < 2 then -5.2 else 5.2
			box(model, "Pillar" .. i, Vector3.new(0.9, 8.2, 0.9), padPos + Vector3.new(px, baseY + 4.3, pz), C.tealDark, Enum.Material.SmoothPlastic)
		end
		box(model, "Roof", Vector3.new(18.6, 0.8, 15.4), padPos + Vector3.new(0, baseY + 8.7, 0), C.red, Enum.Material.SmoothPlastic, { CanCollide = false })
		for i = 0, 4 do
			box(model, "Stripe" .. i, Vector3.new(1.9, 0.22, 15.7), padPos + Vector3.new(-7.2 + i * 3.6, baseY + 9.2, 0), C.cream, Enum.Material.SmoothPlastic, { CanCollide = false })
		end
		box(model, "Counter", Vector3.new(13, 2.7, 2.8), padPos + Vector3.new(0, baseY + 1.55, -4.6), C.wood, Enum.Material.Wood)
		box(model, "CounterTop", Vector3.new(13.8, 0.3, 3.4), padPos + Vector3.new(0, baseY + 3.0, -4.6), C.cream, Enum.Material.SmoothPlastic)
		for i = 0, 1 do
			cyl(model, "Table" .. i, 0.3, 4.2, padPos + Vector3.new(-3.6 + i * 7.2, baseY + 2.4, 2.4), C.cream, Enum.Material.SmoothPlastic)
			cyl(model, "TableLeg" .. i, 2.2, 0.5, padPos + Vector3.new(-3.6 + i * 7.2, baseY + 1.4, 2.4), C.navyDark, Enum.Material.Metal)
		end
		facilitySign(model, baseY, 14, label, sub, Color3.fromRGB(122, 46, 38), 10.1, 5.8)
	elseif typeId == "auditorium" then
		box(model, "Foundation", Vector3.new(18, 0.9, 15), padPos + Vector3.new(0, baseY + 0.45, 0), Color3.fromRGB(244, 234, 214), Enum.Material.Concrete)
		box(model, "Step1", Vector3.new(13, 0.45, 2.2), padPos + Vector3.new(0, baseY + 0.4, 8.2), C.cream, Enum.Material.Concrete, { CanCollide = false })
		box(model, "Step2", Vector3.new(10, 0.45, 1.4), padPos + Vector3.new(0, baseY + 0.75, 7.0), C.cream, Enum.Material.Concrete, { CanCollide = false })
		box(model, "Body", Vector3.new(17, 11.5, 12), padPos + Vector3.new(0, baseY + 6.6, -1.5), Color3.fromRGB(248, 237, 216), Enum.Material.SmoothPlastic)
		for i = 0, 3 do
			box(model, "Column" .. i, Vector3.new(1.2, 11, 1.2), padPos + Vector3.new(-6.9 + i * 4.6, baseY + 6.4, 4.9), C.gold, Enum.Material.SmoothPlastic, { CanCollide = false })
		end
		miniDoor(model, baseY + 2.7, padPos.Z + 4.6, C.red, 3.2, 4.8)
		box(model, "Roof", Vector3.new(19, 1.2, 15.2), padPos + Vector3.new(0, baseY + 12.9, -0.6), C.gold, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "Pediment", Vector3.new(12, 2.2, 2.2), padPos + Vector3.new(0, baseY + 14.4, 5.4), C.goldDark, Enum.Material.SmoothPlastic, { CanCollide = false, Rotation = CFrame.Angles(0, 0, math.rad(0)) })
		facilitySign(model, baseY, 14, label, sub, Color3.fromRGB(112, 40, 34), 14.6, 6.6)
	elseif typeId == "dorm" then
		box(model, "Foundation", Vector3.new(18, 0.7, 15), padPos + Vector3.new(0, baseY + 0.35, 0), Color3.fromRGB(246, 224, 198), Enum.Material.Concrete)
		box(model, "Body", Vector3.new(17, 16, 13), padPos + Vector3.new(0, baseY + 8.5, 0), Color3.fromRGB(246, 218, 188), Enum.Material.SmoothPlastic)
		miniWindows(model, 4, baseY + 5.2, padPos.Z + 6.6, Color3.fromRGB(255, 220, 146), 2.2, 2.2, 14)
		miniWindows(model, 4, baseY + 10.2, padPos.Z + 6.6, Color3.fromRGB(255, 220, 146), 2.2, 2.2, 14)
		miniDoor(model, baseY + 2.6, padPos.Z + 6.6, C.orange, 2.6, 4.2)
		box(model, "Roof", Vector3.new(19, 1.2, 15.2), padPos + Vector3.new(0, baseY + 17.2, 0), C.orange, Enum.Material.SmoothPlastic, { CanCollide = false })
		facilitySign(model, baseY, 14, label, sub, Color3.fromRGB(112, 62, 34), 18.8, 6.7)
	elseif typeId == "sport" then
		box(model, "Court", Vector3.new(18, 0.5, 15), padPos + Vector3.new(0, baseY + 0.25, 0), Color3.fromRGB(62, 156, 102), Enum.Material.SmoothPlastic)
		box(model, "CourtLinesA", Vector3.new(16, 0.06, 0.35), padPos + Vector3.new(0, baseY + 0.54, 0), C.white, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "CourtLinesB", Vector3.new(0.35, 0.06, 13), padPos + Vector3.new(0, baseY + 0.54, 0), C.white, Enum.Material.SmoothPlastic, { CanCollide = false })
		cyl(model, "CenterCircle", 0.07, 4.6, padPos + Vector3.new(0, baseY + 0.55, 0), C.white, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "HoopPole", Vector3.new(0.5, 8.5, 0.5), padPos + Vector3.new(0, baseY + 4.4, -6.2), C.navyDark, Enum.Material.Metal)
		box(model, "Backboard", Vector3.new(4.8, 3.2, 0.3), padPos + Vector3.new(0, baseY + 8.1, -5.9), C.white, Enum.Material.SmoothPlastic, { CanCollide = false })
		box(model, "Rim", Vector3.new(2.4, 0.25, 2.4), padPos + Vector3.new(0, baseY + 7.3, -4.7), C.orange, Enum.Material.SmoothPlastic, { CanCollide = false, Rotation = CFrame.Angles(0, math.rad(45), 0) })
		bench(model, padPos + Vector3.new(-7, baseY + 0.45, 4.2), 0)
		facilitySign(model, baseY, 14, label, sub, C.navyDark, 10.3, 5.8)
	else
		box(model, "Body", Vector3.new(16, 8, 12), padPos + Vector3.new(0, baseY + 4, 0), col, Enum.Material.SmoothPlastic)
		box(model, "Roof", Vector3.new(18, 1, 14), padPos + Vector3.new(0, baseY + 8.5, 0), C.navyDark, Enum.Material.SmoothPlastic, { CanCollide = false })
		facilitySign(model, baseY, 14, label, sub, C.navyDark, 10.2, 6.4)
	end

	-- Level stars as little gold nodes on the roof corners
	for i = 1, (level or 1) do
		ball(model, "LevelGem" .. i, Vector3.new(1.2, 1.2, 1.2), padPos + Vector3.new(-7.6 + (i - 1) * 1.6, baseY + 11.6, 6.2), C.gold, Enum.Material.Neon, { CanCollide = false })
	end
	return model
end

return WorldBuilder
