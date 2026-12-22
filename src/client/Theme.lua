--!strict
-- Small declarative UI toolkit used by the client. Builds everything at runtime,
-- so the game needs no binary UI assets and stays crisp on any screen size.

local Theme = {}

Theme.C = {
	bg = Color3.fromRGB(15, 27, 45),
	card = Color3.fromRGB(22, 38, 63),
	card2 = Color3.fromRGB(32, 53, 83),
	card3 = Color3.fromRGB(42, 68, 104),
	stroke = Color3.fromRGB(60, 90, 130),
	gold = Color3.fromRGB(255, 209, 102),
	goldDark = Color3.fromRGB(168, 122, 36),
	teal = Color3.fromRGB(46, 196, 182),
	tealDark = Color3.fromRGB(22, 105, 100),
	coral = Color3.fromRGB(255, 107, 107),
	text = Color3.fromRGB(247, 243, 232),
	muted = Color3.fromRGB(157, 178, 206),
	green = Color3.fromRGB(82, 210, 115),
	greenDark = Color3.fromRGB(28, 92, 54),
	purple = Color3.fromRGB(155, 123, 255),
	blue = Color3.fromRGB(96, 168, 255),
	dim = Color3.fromRGB(12, 18, 30),
	white = Color3.fromRGB(255, 255, 255),
	rowDone = Color3.fromRGB(24, 52, 48),
}

local function apply(inst: Instance, props: any)
	for k, v in pairs(props) do
		if k ~= "Parent" and k ~= "Corner" and k ~= "StrokeColor" and k ~= "StrokeThickness" and k ~= "StrokeTransparency" and k ~= "NoStroke" then
			(inst :: any)[k] = v
		end
	end
end

function Theme.corner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = parent
	return c
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.C.stroke
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.15
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Theme.pad(parent: Instance, top: number, right: number, bottom: number, left: number): UIPadding
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, top)
	p.PaddingRight = UDim.new(0, right)
	p.PaddingBottom = UDim.new(0, bottom)
	p.PaddingLeft = UDim.new(0, left)
	p.Parent = parent
	return p
end

function Theme.frame(props: any): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Theme.C.card
	f.BackgroundTransparency = 0
	f.Size = UDim2.new(1, 0, 0, 100)
	apply(f, props)
	Theme.corner(f, props.Corner or 12)
	if not props.NoStroke then
		Theme.stroke(f, props.StrokeColor or Theme.C.stroke, props.StrokeThickness or 1, props.StrokeTransparency or 0.25)
	end
	f.Parent = props.Parent
	return f
end

function Theme.label(props: any): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Font = Enum.Font.GothamMedium
	l.TextColor3 = Theme.C.text
	l.TextSize = 14
	l.Text = ""
	l.TextWrapped = false
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Size = UDim2.new(1, 0, 0, 20)
	apply(l, props)
	l.Parent = props.Parent
	return l
end

function Theme.button(props: any): TextButton
	local b = Instance.new("TextButton")
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.BackgroundColor3 = Theme.C.card2
	b.TextColor3 = Theme.C.text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.Text = ""
	b.TextWrapped = true
	b.Size = UDim2.new(0, 120, 0, 40)
	apply(b, props)
	Theme.corner(b, props.Corner or 10)
	if not props.NoStroke then
		Theme.stroke(b, props.StrokeColor or Theme.C.stroke, props.StrokeThickness or 1, props.StrokeTransparency or 0.2)
	end
	b:SetAttribute("Disabled", false)
	b.Parent = props.Parent
	return b
end

function Theme.setEnabled(btn: GuiButton, enabled: boolean)
	btn:SetAttribute("Disabled", not enabled)
	btn.AutoButtonColor = enabled
	btn.Active = enabled
	btn.BackgroundTransparency = if enabled then 0 else 0.45
	btn.TextTransparency = if enabled then 0 else 0.45
end

function Theme.onClick(btn: GuiButton, fn: () -> ())
	btn.MouseButton1Click:Connect(function()
		if btn:GetAttribute("Disabled") == true then
			return
		end
		fn()
	end)
end

function Theme.bar(parent: Instance, width: number?, height: number?, color: Color3?, bgColor: Color3?): (Frame, Frame)
	local bg = Instance.new("Frame")
	bg.Name = "BarBg"
	bg.BorderSizePixel = 0
	bg.BackgroundColor3 = bgColor or Color3.fromRGB(10, 20, 36)
	bg.Size = UDim2.new(1, 0, 0, height or 10)
	bg.LayoutOrder = 0
	Theme.corner(bg, 99)
	bg.ClipsDescendants = true
	bg.Parent = parent
	local fill = Instance.new("Frame")
	fill.Name = "BarFill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = color or Theme.C.teal
	fill.Size = UDim2.new(0, 0, 1, 0)
	Theme.corner(fill, 99)
	fill.Parent = bg
	return bg, fill
end

function Theme.emojiText(emoji: string, text: string?): string
	if text and text ~= "" then
		return emoji .. " " .. text
	end
	return emoji
end

-- Set a ScrollingFrame up for a vertical auto-sizing list.
function Theme.scroll(parent: Instance, props: any): (ScrollingFrame, Frame, UIListLayout)
	local s = Instance.new("ScrollingFrame")
	s.Name = "Scroll"
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 6
	s.ScrollBarImageColor3 = Theme.C.stroke
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.CanvasSize = UDim2.new(0, 0, 0, 0)
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	s.ClipsDescendants = true
	apply(s, props)
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Size = UDim2.new(1, -10, 0, 0)
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.Parent = s
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 10)
	list.Parent = content
	s.Parent = parent
	return s, content, list
end

return Theme
