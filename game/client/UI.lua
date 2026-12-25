--!strict
-- Gaya "kertas & spidol": panel krem, garis tinta tebal, warna spidol cerah.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Audio = require(script.Parent.Audio)
local U = {}
U.C = {
	ink = Color3.fromHex("2B2540"), paper = Color3.fromHex("FFF7E6"), paper2 = Color3.fromHex("FFEBC2"), white = Color3.new(1, 1, 1), red = Color3.fromHex("F0483E"), orange = Color3.fromHex("FF8A2B"),
	yellow = Color3.fromHex("FFD23F"), green = Color3.fromHex("35B558"), blue = Color3.fromHex("2F7DEB"), purple = Color3.fromHex("8E5BEF"), pink = Color3.fromHex("FF4FA3"), gray = Color3.fromHex("A9A3B5"), teal = Color3.fromHex("1FB5A6"), mute = Color3.fromHex("7A7391"),
}
U.Font = Enum.Font.FredokaOne
local gui = Instance.new("ScreenGui")
gui.Name = "DosenSimUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 5
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
U.Gui = gui
-- Billboard dalam dunia harus berada di gui terpisah agar bisa ditekan
local world = Instance.new("Folder")
world.Name = "DosenSimDunia"
world.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
U.World = world
-- Lapisan penanda 2D yang mengikuti titik di dunia (ikon kejadian, teks melayang, panah).
local pinGui = Instance.new("ScreenGui")
pinGui.Name = "DosenSimPenanda"
pinGui.ResetOnSpawn = false
pinGui.IgnoreGuiInset = true
pinGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pinGui.DisplayOrder = 3
pinGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local pins: { [Frame]: () -> Vector3? } = {}
function U.pin(size: Vector2, at: () -> Vector3?): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(size.X, size.Y)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(-1, -1)
	f.Parent = pinGui
	pins[f] = at
	f.Destroying:Connect(function()
		pins[f] = nil
	end)
	return f
end
game:GetService("RunService"):BindToRenderStep("DosenSimPenanda", Enum.RenderPriority.Camera.Value + 5, function()
	local cam = workspace.CurrentCamera
	for f, at in pins do
		local p = at()
		if p then
			local v, on = cam:WorldToViewportPoint(p)
			f.Visible = on and not f:GetAttribute("Off")
			f.Position = UDim2.fromOffset(v.X, v.Y)
			f.ZIndex = math.max(1, 1000 - math.floor(v.Z))
		else
			f.Visible = false
		end
	end
end)
function U.new(class: string, props: { [string]: any }, kids: { Instance }?): any
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" then
			o[k] = v
		end
	end
	for _, c in kids or {} do
		c.Parent = o
	end
	if parent then
		o.Parent = parent
	end
	return o
end
function U.corner(r: number): UICorner
	return U.new("UICorner", { CornerRadius = UDim.new(0, r) })
end
function U.stroke(t: number?, c: Color3?): UIStroke
	return U.new("UIStroke", { Thickness = t or 3, Color = c or U.C.ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
function U.pad(n: number): UIPadding
	local d = UDim.new(0, n)
	return U.new("UIPadding", { PaddingTop = d, PaddingBottom = d, PaddingLeft = d, PaddingRight = d })
end
function U.list(gap: number, horizontal: boolean?, alignX: any?, alignY: any?): UIListLayout
	return U.new("UIListLayout", { Padding = UDim.new(0, gap), FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = alignX or Enum.HorizontalAlignment.Left, VerticalAlignment = alignY or (if horizontal then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top) })
end
function U.frame(p: { [string]: any }, kids: { Instance }?): Frame
	p.BackgroundColor3 = p.BackgroundColor3 or U.C.paper
	return U.new("Frame", p, kids)
end
function U.text(t: string, size: number, p: { [string]: any }): TextLabel
	p.Text = t
	p.TextSize = size
	p.Font = p.Font or U.Font
	p.BackgroundTransparency = p.BackgroundTransparency or 1
	p.TextColor3 = p.TextColor3 or U.C.ink
	p.TextXAlignment = p.TextXAlignment or Enum.TextXAlignment.Left
	if p.TextWrapped == nil then
		p.TextWrapped = true
	end
	return U.new("TextLabel", p)
end
function U.press(b: GuiButton, fn: () -> (), silent: boolean?)
	local sc = U.new("UIScale", { Parent = b })
	b.AutoButtonColor = false
	b.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.07), { Scale = 0.92 }):Play()
	end)
	local function up()
		TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	b.Activated:Connect(function()
		if not silent then
			Audio.play("klik")
		end
		fn()
	end)
end
function U.button(t: string, size: number, color: Color3, p: { [string]: any }, fn: () -> ()): TextButton
	p.Text = t
	p.TextSize = size
	p.Font = U.Font
	p.BackgroundColor3 = color
	p.TextColor3 = p.TextColor3 or (if color == U.C.yellow or color == U.C.paper or color == U.C.paper2 or color == U.C.white then U.C.ink else U.C.white)
	if p.TextWrapped == nil then
		p.TextWrapped = true
	end
	local b = U.new("TextButton", p, { U.corner(14), U.stroke(3) })
	U.press(b, fn)
	return b
end
function U.scroll(p: { [string]: any }, kids: { Instance }?): ScrollingFrame
	p.BackgroundTransparency = 1
	p.CanvasSize = UDim2.new()
	p.AutomaticCanvasSize = p.AutomaticCanvasSize or Enum.AutomaticSize.Y
	p.ScrollBarThickness = 6
	p.ScrollBarImageColor3 = U.C.ink
	p.ScrollingDirection = p.ScrollingDirection or Enum.ScrollingDirection.Y
	return U.new("ScrollingFrame", p, kids)
end
function U.bar(p: { [string]: any }, color: Color3): (Frame, Frame)
	p.BackgroundColor3 = Color3.fromHex("E5D7B8")
	local fill = U.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color }, { U.corner(8) })
	local f = U.new("Frame", p, { U.corner(8), U.stroke(2), fill })
	return f, fill
end
function U.tween(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
function U.pop(o: GuiObject, from: number?)
	local s = (o:FindFirstChildOfClass("UIScale") or U.new("UIScale", { Parent = o })) :: UIScale
	s.Scale = from or 1.18
	U.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end
-- Notifikasi singkat
local toastBox = U.frame({ Size = UDim2.new(0, 360, 0, 120), Position = UDim2.new(0.5, 0, 0, 96), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, ZIndex = 50, Parent = gui }, { U.list(6, false, Enum.HorizontalAlignment.Center) })
function U.toast(t: string, color: Color3?)
	local kids: { any } = {}
	for _, c in toastBox:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(kids, c)
		end
	end
	if #kids >= 3 then
		kids[1]:Destroy()
	end
	local l = U.text(t, 18, { BackgroundTransparency = 0, BackgroundColor3 = color or U.C.ink, TextColor3 = if color == U.C.yellow then U.C.ink else U.C.white, TextXAlignment = Enum.TextXAlignment.Center, AutomaticSize = Enum.AutomaticSize.XY, TextWrapped = false, Parent = toastBox })
	U.new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = l })
	U.corner(12).Parent = l
	U.pop(l, 0.5)
	task.delay(2.6, function()
		if l.Parent then
			U.tween(l, 0.25, { TextTransparency = 1, BackgroundTransparency = 1 })
			task.wait(0.26)
			l:Destroy()
		end
	end)
end
-- Panel modal
U.Open = nil :: Frame?
function U.close()
	local o = U.Open
	if o then
		U.Open = nil
		Audio.play("tutup")
		o:Destroy()
	end
end
function U.modal(title: string, color: Color3, w: number, h: number): (Frame, Frame)
	U.close()
	local size = gui.AbsoluteSize
	w, h = math.min(w, size.X - 24), math.min(h, size.Y - 20)
	local holder = U.frame({ Size = UDim2.fromOffset(w, h), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 30, Active = true, Parent = gui }, { U.corner(20), U.stroke(4) })
	local head = U.frame({ Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = color, Parent = holder }, { U.corner(18) })
	U.frame({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -20), BackgroundColor3 = color, Parent = head })
	U.text(title, 25, { Size = UDim2.new(1, -84, 1, 0), Position = UDim2.fromOffset(18, 0), TextColor3 = if color == U.C.yellow then U.C.ink else U.C.white, Parent = head })
	U.button("✖", 22, U.C.paper, { Size = UDim2.fromOffset(48, 44), Position = UDim2.new(1, -52, 0, 4), Parent = head }, U.close)
	local body = U.frame({ Size = UDim2.new(1, -24, 1, -70), Position = UDim2.fromOffset(12, 60), BackgroundTransparency = 1, Parent = holder })
	U.Open = holder
	U.pop(holder, 0.85)
	return holder, body
end
return U
