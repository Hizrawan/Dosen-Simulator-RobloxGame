--!strict
-- Persistent HUD: currency pills, level/XP, navigation buttons, quest tracker.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Util = require(ReplicatedStorage.Shared.Util)
local Theme = require(script.Parent.Theme)
local Ctx = require(script.Parent.Ctx)
local C = Theme.C

local Hud = {}

local function makePill(parent: Instance, accent: Color3, w: number, h: number): Frame
	return Theme.frame({
		Parent = parent,
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.08,
		StrokeColor = accent,
		StrokeTransparency = 0.5,
		Corner = 12,
	})
end

local function pillIcon(pill: Instance, text: string, color: Color3?): TextLabel
	return Theme.label({
		Parent = pill,
		Text = text,
		Size = UDim2.new(0, 26, 1, 0),
		Position = UDim2.fromOffset(6, 0),
		TextSize = 17,
		TextColor3 = color or C.text,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
end

local function pillValue(pill: Instance, color: Color3, font: Enum.Font, size: number): TextLabel
	return Theme.label({
		Parent = pill,
		Text = "",
		Size = UDim2.new(1, -36, 1, 0),
		Position = UDim2.fromOffset(32, 0),
		Font = font,
		TextSize = size,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextScaled = true,
	})
end

function Hud.build(gui: Instance)
	local s = Ctx.s
	local layer = Theme.frame({
		Parent = gui,
		Name = "Hud",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		NoStroke = true,
		Corner = 0,
		ZIndex = 1,
	})
	local h: any = {}
	Ctx.ui.hud = h
	Ctx.ui.hudLayer = layer

	-- Money
	h.money = makePill(layer, C.gold, 150, 46)
	pillIcon(h.money, "💰")
	h.moneyValue = pillValue(h.money, C.gold, Enum.Font.FredokaOne, 20)

	-- Energy
	h.energy = makePill(layer, C.teal, 140, 46)
	h.energyIcon = Theme.label({
		Parent = h.energy,
		Text = "⚡",
		Size = UDim2.fromOffset(22, 20),
		Position = UDim2.fromOffset(7, 4),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	h.energyValue = Theme.label({
		Parent = h.energy,
		Text = "",
		Size = UDim2.new(1, -38, 0, 20),
		Position = UDim2.fromOffset(30, 4),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextScaled = true,
	})
	h.energyBg, h.energyFill = Theme.bar(h.energy, nil, 6, C.teal)

	-- Reputation
	h.rep = makePill(layer, C.green, 90, 46)
	pillIcon(h.rep, "⭐", C.green)
	h.repValue = pillValue(h.rep, C.text, Enum.Font.FredokaOne, 18)

	-- Research points
	h.rp = makePill(layer, C.purple, 100, 46)
	pillIcon(h.rp, "🔬")
	h.rpValue = pillValue(h.rp, C.text, Enum.Font.FredokaOne, 18)

	-- Level + XP card
	h.levelCard = Theme.frame({
		Parent = layer,
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.08,
		StrokeColor = C.stroke,
		StrokeTransparency = 0.55,
		Corner = 12,
	})
	h.levelLabel = Theme.label({
		Parent = h.levelCard,
		Text = "Lv 1",
		Font = Enum.Font.FredokaOne,
		TextSize = 18,
		TextColor3 = C.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	h.rankLabel = Theme.label({
		Parent = h.levelCard,
		Text = "🌱 Dosen Baru",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	h.xpBg, h.xpFill = Theme.bar(h.levelCard, nil, 10, C.gold)
	h.xpText = Theme.label({
		Parent = h.levelCard,
		Text = "0/80 XP",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = C.muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextScaled = true,
	})

	-- Navigation buttons (top-right)
	h.nav = {}
	for i, t in ipairs(Ctx.TABS) do
		if i <= 4 then
			local btn = Theme.button({
				Parent = layer,
				Text = "",
				BackgroundColor3 = C.bg,
				BackgroundTransparency = 0.06,
				StrokeColor = C.stroke,
				StrokeTransparency = 0.35,
				Corner = 14,
			})
			local icon = Theme.label({
				Parent = btn,
				Text = t.icon,
				TextSize = 24,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
			})
			local cap = Theme.label({
				Parent = btn,
				Text = t.label,
				Font = Enum.Font.GothamBold,
				TextSize = 10,
				TextColor3 = C.text,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
			})
			local tabId = t.id
			Theme.onClick(btn, function()
				Ctx.cb.openPanel(tabId)
			end)
			table.insert(h.nav, { btn = btn, icon = icon, cap = cap })
		end
	end

	-- Help button (bottom-right)
	h.help = Theme.button({
		Parent = layer,
		Text = "❔",
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.06,
		StrokeColor = C.gold,
		StrokeTransparency = 0.45,
		Corner = 24,
		Font = Enum.Font.FredokaOne,
		TextColor3 = C.gold,
		TextSize = 22,
	})
	Theme.onClick(h.help, function()
		Ctx.cb.openPanel("panduan")
	end)

	-- Quest tracker (bottom-left)
	h.questCard = Theme.frame({
		Parent = layer,
		Name = "QuestTracker",
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.06,
		StrokeColor = C.gold,
		StrokeTransparency = 0.45,
		Corner = 14,
		AnchorPoint = Vector2.new(0, 1),
	})
	h.questHeader = Theme.label({
		Parent = h.questCard,
		Text = "📜 MISI 1/10",
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 14),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = C.gold,
	})
	h.questTitle = Theme.label({
		Parent = h.questCard,
		Text = "",
		Position = UDim2.fromOffset(12, 22),
		Font = Enum.Font.FredokaOne,
		TextSize = 16,
		TextColor3 = C.text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	h.questDesc = Theme.label({
		Parent = h.questCard,
		Text = "",
		TextSize = 11,
		TextColor3 = C.muted,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	h.questCount = Theme.label({
		Parent = h.questCard,
		Text = "0/1",
		Position = UDim2.new(1, -86, 0, 22),
		Size = UDim2.fromOffset(74, 26),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = C.teal,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	h.questClaim = Theme.button({
		Parent = h.questCard,
		Text = "🎁 Klaim",
		Position = UDim2.new(1, -94, 0, 22),
		Size = UDim2.fromOffset(84, 28),
		BackgroundColor3 = C.gold,
		TextColor3 = C.bg,
		Font = Enum.Font.FredokaOne,
		TextSize = 12,
		Corner = 9,
		StrokeColor = C.gold,
		ZIndex = 3,
	})
	Theme.onClick(h.questClaim, function()
		local resp = Ctx.cb.act("quest_claim")
		Ctx.cb.toast(resp.msg, if resp.ok then "gold" else "warn")
	end)
	h.questBg, h.questFill = Theme.bar(h.questCard, nil, 7, C.teal)
end

function Hud.refresh()
	local s = Ctx.s
	local h = Ctx.ui.hud
	local state = s.state
	if not state or not h then
		return
	end
	h.moneyValue.Text = Util.formatMoney(state.money)
	h.energyValue.Text = tostring(state.energy) .. "/" .. tostring(state.maxEnergy)
	local er = math.clamp(state.energy / state.maxEnergy, 0, 1)
	h.energyFill.Size = UDim2.new(er, 0, 1, 0)
	h.energyFill.BackgroundColor3 = if state.energy < 20 then C.coral elseif state.energy < 50 then C.gold else C.teal
	h.repValue.Text = tostring(state.rep)
	h.rpValue.Text = tostring(state.rp)
	h.levelLabel.Text = "Lv " .. tostring(state.level)
	h.rankLabel.Text = state.rank.icon .. " " .. state.rank.name
	local xr = math.clamp(state.xp / math.max(1, state.xpMax), 0, 1)
	h.xpFill.Size = UDim2.new(xr, 0, 1, 0)
	h.xpText.Text = Util.formatNumber(state.xp) .. "/" .. Util.formatNumber(state.xpMax) .. " XP"

	local q = state.quest
	if q.allDone then
		h.questHeader.Text = "📜 MISI SELESAI"
		h.questTitle.Text = "Semua Misi Tuntas! 🎉"
		h.questDesc.Text = q.desc or ""
		h.questFill.Size = UDim2.new(1, 0, 1, 0)
		h.questFill.BackgroundColor3 = C.green
		h.questClaim.Visible = false
		h.questCount.Visible = false
	else
		h.questHeader.Text = "📜 MISI " .. tostring(q.index) .. "/" .. tostring(q.total)
		h.questTitle.Text = q.title
		h.questDesc.Text = q.desc
		h.questFill.Size = UDim2.new(math.clamp(q.progress / math.max(1, q.target), 0, 1), 0, 1, 0)
		h.questFill.BackgroundColor3 = if q.ready then C.green else C.teal
		h.questClaim.Visible = q.ready == true
		h.questCount.Visible = not q.ready
		h.questCount.Text = tostring(q.progress) .. "/" .. tostring(q.target)
		h.questCount.TextColor3 = if q.ready then C.green else C.teal
	end
end

function Hud.layout()
	local s = Ctx.s
	local h = Ctx.ui.hud
	local ui = Ctx.ui
	local gui = ui.gui
	if not h or not gui then
		return
	end
	local vp = Ctx.viewport()
	local compact = vp.Y < 480 or vp.X < 760
	s.compact = compact
	s.panelWidth = math.floor(math.min(980, vp.X - 24))
	s.panelHeight = math.floor(math.min(690, vp.Y - (if compact then 16 else 70)))

	local pillH = if compact then 36 else 46
	local widths = if compact then { 118, 108, 72, 82 } else { 150, 140, 90, 100 }
	local gap = if compact then 5 else 6
	local x0 = if compact then 8 else 12
	local y0 = if compact then 6 else 10
	local x = x0
	h.money.Position = UDim2.fromOffset(x, y0)
	h.money.Size = UDim2.fromOffset(widths[1], pillH)
	x += widths[1] + gap
	h.energy.Position = UDim2.fromOffset(x, y0)
	h.energy.Size = UDim2.fromOffset(widths[2], pillH)
	x += widths[2] + gap
	h.rep.Position = UDim2.fromOffset(x, y0)
	h.rep.Size = UDim2.fromOffset(widths[3], pillH)
	x += widths[3] + gap
	h.rp.Position = UDim2.fromOffset(x, y0)
	h.rp.Size = UDim2.fromOffset(widths[4], pillH)
	x += widths[4]
	local totalW = x - x0

	-- Energy pill internals
	h.energyIcon.Size = UDim2.fromOffset(if compact then 18 else 22, if compact then 16 else 20)
	h.energyIcon.Position = UDim2.fromOffset(if compact then 6 else 7, if compact then 3 else 4)
	h.energyIcon.TextSize = if compact then 12 else 14
	h.energyValue.Size = UDim2.new(1, if compact then -32 else -38, 0, if compact then 16 else 20)
	h.energyValue.Position = UDim2.fromOffset(if compact then 25 else 30, if compact then 3 else 4)
	h.energyValue.TextSize = if compact then 11 else 13
	h.energyBg.Position = UDim2.fromOffset(if compact then 8 else 10, pillH - (if compact then 9 else 10))
	h.energyBg.Size = UDim2.new(1, if compact then -16 else -20, 0, if compact then 5 else 6)

	-- Level card
	local lh = if compact then 32 else 40
	h.levelCard.Position = UDim2.fromOffset(x0, y0 + pillH + (if compact then 4 else 6))
	h.levelCard.Size = UDim2.fromOffset(totalW, lh)
	h.levelLabel.Position = UDim2.fromOffset(if compact then 8 else 10, 0)
	h.levelLabel.Size = UDim2.fromOffset(if compact then 42 else 54, lh)
	h.levelLabel.TextSize = if compact then 15 else 18
	h.rankLabel.Position = UDim2.fromOffset(if compact then 50 else 64, 0)
	h.rankLabel.Size = UDim2.fromOffset(if compact then 108 else 150, lh)
	h.rankLabel.TextSize = if compact then 10 else 12
	local xpTextW = if compact then 86 else 100
	local barX = if compact then 160 else 220
	local barW = math.max(40, totalW - barX - xpTextW - 10)
	h.xpBg.Position = UDim2.fromOffset(barX, math.floor(lh / 2) - 5)
	h.xpBg.Size = UDim2.fromOffset(barW, if compact then 7 else 10)
	h.xpText.Position = UDim2.fromOffset(totalW - xpTextW - 8, 0)
	h.xpText.Size = UDim2.fromOffset(xpTextW, lh)
	h.xpText.TextSize = if compact then 9 else 11

	-- Nav buttons
	local btnW = if compact then 42 else 54
	local btnH = if compact then 46 else 58
	local navGap = if compact then 5 else 6
	local navTotal = 4 * btnW + 3 * navGap
	local navStart = vp.X - (if compact then 8 else 12) - navTotal
	local navY = if compact then 6 else 10
	for i, n in ipairs(h.nav) do
		n.btn.Position = UDim2.fromOffset(navStart + (i - 1) * (btnW + navGap), navY)
		n.btn.Size = UDim2.fromOffset(btnW, btnH)
		n.icon.Size = UDim2.new(1, 0, if compact then 0.64 else 0.66, 0)
		n.icon.Position = UDim2.fromOffset(0, if compact then 2 else 4)
		n.icon.TextSize = if compact then 17 else 24
		n.cap.Position = UDim2.new(0, 0, 1, if compact then -15 else -18)
		n.cap.Size = UDim2.new(1, 0, 0, 14)
		n.cap.TextSize = if compact then 9 else 10
	end

	-- Help button
	local helpSize = if compact then 38 else 46
	h.help.Size = UDim2.fromOffset(helpSize, helpSize)
	h.help.Position = UDim2.new(1, -(if compact then 8 else 14), 1, -(if compact then 8 else 14))
	h.help.AnchorPoint = Vector2.new(1, 1)
	h.help.TextSize = if compact then 18 else 22

	-- Quest tracker
	local qw = if compact then 250 else 320
	local qh = if compact then 94 else 108
	h.questCard.Size = UDim2.fromOffset(qw, qh)
	h.questCard.Position = UDim2.new(0, if compact then 8 else 12, 1, -(if compact then 8 else 12))
	h.questHeader.Position = UDim2.fromOffset(12, if compact then 6 else 8)
	h.questHeader.Size = UDim2.new(1, -24, 0, 13)
	h.questHeader.TextSize = if compact then 10 else 11
	h.questTitle.Position = UDim2.fromOffset(12, if compact then 19 else 22)
	h.questTitle.Size = UDim2.new(1, -100, 0, if compact then 22 else 24)
	h.questTitle.TextSize = if compact then 14 else 16
	h.questClaim.Position = UDim2.new(1, -90, 0, if compact then 18 else 21)
	h.questClaim.Size = UDim2.fromOffset(80, if compact then 27 else 29)
	h.questClaim.TextSize = 12
	h.questCount.Position = UDim2.new(1, -84, 0, if compact then 18 else 21)
	h.questCount.Size = UDim2.fromOffset(74, 26)
	h.questCount.TextSize = if compact then 12 else 13
	h.questDesc.Position = UDim2.fromOffset(12, if compact then 46 else 50)
	h.questDesc.Size = UDim2.new(1, -24, 0, if compact then 32 else 34)
	h.questDesc.TextSize = if compact then 10 else 11
	h.questDesc.TextYAlignment = Enum.TextYAlignment.Top
	h.questBg.Position = UDim2.fromOffset(12, qh - (if compact then 13 else 14))
	h.questBg.Size = UDim2.new(1, -24, 0, 7)

	-- Toast stack follows the HUD block
	if ui.toastHolder then
		ui.toastHolder.Position = UDim2.fromOffset(x0, y0 + pillH + (if compact then 4 else 6) + lh + 8)
		ui.toastHolder.Size = UDim2.new(0, if compact then 250 else 330, 0, 0)
	end
end

return Hud
