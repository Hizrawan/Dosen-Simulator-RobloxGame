--!strict
-- Reusable layout widgets shared by Panels and Modals.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Util = require(ReplicatedStorage.Shared.Util)
local Theme = require(script.Parent.Theme)
local C = Theme.C

local Widgets = {}

function Widgets.money(n: number): string
	return Util.formatMoney(n)
end

function Widgets.num(n: number): string
	return Util.formatNumber(n)
end

function Widgets.signedMoney(n: number): string
	if n >= 0 then
		return "+" .. Util.formatMoney(n)
	end
	return "-" .. Util.formatMoney(-n)
end

function Widgets.rewardText(r: any): string
	if not r then
		return ""
	end
	local parts = {}
	if r.money then
		table.insert(parts, "💰 " .. Util.formatMoney(r.money))
	end
	if r.xp then
		table.insert(parts, "✨ " .. tostring(r.xp) .. " XP")
	end
	if r.rep then
		table.insert(parts, "⭐ +" .. tostring(r.rep) .. " Rep")
	end
	if r.rp then
		table.insert(parts, "🔬 +" .. tostring(r.rp) .. " RP")
	end
	return table.concat(parts, " • ")
end

-- Auto-height card with a vertical list layout. Returns card, add(child), order().
function Widgets.makeCard(parent: Instance, title: string?, subtitle: string?, opts: any?): (Frame, (Instance) -> any, () -> number)
	opts = opts or {}
	local card = Theme.frame({
		Parent = parent,
		BackgroundColor3 = opts.bg or C.card,
		BackgroundTransparency = opts.transparency or 0.05,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Corner = opts.corner or 14,
		StrokeColor = opts.stroke or C.stroke,
		StrokeTransparency = opts.strokeTransparency or 0.35,
		StrokeThickness = opts.strokeThickness or 1,
	})
	Theme.pad(card, opts.padV or 12, opts.padH or 14, opts.padV or 12, opts.padH or 14)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, opts.gap or 8)
	layout.Parent = card
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local function add(inst: Instance)
		inst.LayoutOrder = nextOrder()
		inst.Parent = card
		return inst
	end
	if title then
		add(Theme.label({
			Text = title,
			Font = Enum.Font.FredokaOne,
			TextSize = opts.titleSize or 17,
			TextColor3 = opts.titleColor or C.gold,
			Size = UDim2.new(1, 0, 0, opts.titleHeight or 24),
		}))
	end
	if subtitle then
		add(Theme.label({
			Text = subtitle,
			TextSize = 12,
			TextColor3 = C.muted,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}))
	end
	return card, add, nextOrder
end

function Widgets.makeGrid(parent: Instance, cellW: number, cellH: number, cols: number, gap: number): UIGridLayout
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(cellW, cellH)
	grid.CellPadding = UDim2.fromOffset(gap, gap)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = cols
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Left
	grid.VerticalAlignment = Enum.VerticalAlignment.Top
	grid.Parent = parent
	return grid
end

function Widgets.gridHeight(rows: number, cellH: number, gap: number): number
	return rows * cellH + math.max(0, rows - 1) * gap
end

-- Key/value row for finance and stats lists.
function Widgets.kvRow(add: (Instance) -> any, keyText: string, valueText: string, valueColor: Color3?, height: number?): Frame
	local h = height or 24
	local row = Theme.frame({
		BackgroundTransparency = 1,
		NoStroke = true,
		Corner = 0,
		Size = UDim2.new(1, 0, 0, h),
	})
	Theme.label({
		Parent = row,
		Text = keyText,
		Size = UDim2.new(0.62, 0, 1, 0),
		TextSize = 13,
		TextColor3 = C.muted,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	Theme.label({
		Parent = row,
		Text = valueText,
		Size = UDim2.new(0.38, 0, 1, 0),
		Position = UDim2.new(0.62, 0, 0, 0),
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		TextColor3 = valueColor or C.text,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	add(row)
	return row
end

function Widgets.infoCard(parent: Instance, title: string, body: string)
	local _, add = Widgets.makeCard(parent, title, nil, { gap = 6 })
	add(Theme.label({
		Text = body,
		TextSize = 13,
		TextColor3 = C.text,
		TextWrapped = true,
		LineHeight = 1.12,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}))
end

-- Small top-right close "X" button.
function Widgets.closeButton(parent: Instance, onClick: () -> ()): TextButton
	local b = Theme.button({
		Parent = parent,
		Text = "X",
		Size = UDim2.fromOffset(36, 36),
		Position = UDim2.new(1, -10, 0, 8),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = C.card2,
		TextColor3 = C.text,
		TextSize = 16,
		Corner = 10,
		StrokeTransparency = 0.3,
	})
	Theme.onClick(b, onClick)
	return b
end

return Widgets
