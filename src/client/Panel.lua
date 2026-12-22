--!strict
-- Main menu shell: dim, panel frame, header, tab bar and scrolling tab content.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local Ctx = require(script.Parent.Ctx)
local Panels = require(script.Parent.Panels)
local C = Theme.C

local Panel = {}

local function buildingSig(d: any): string
	local parts = {}
	for _, b in ipairs(d.buildings) do
		table.insert(parts, tostring(b.pad) .. ":" .. tostring(b.type) .. ":" .. tostring(b.level))
	end
	table.sort(parts)
	local progs = {}
	for _, id in ipairs(Config.PROGRAM_ORDER) do
		if d.programs[id] then
			table.insert(progs, id)
		end
	end
	return table.concat(parts, ",") .. "#" .. table.concat(progs, ",")
end

-- Cheap fingerprint of everything a tab renders so we only rebuild on real change.
local function signature(tabId: string): string
	local s = Ctx.s.state
	if tabId == "panduan" then
		return "static"
	elseif tabId == "kampus" then
		local d = s.campus
		return table.concat({
			tostring(s.money),
			tostring(s.rep),
			tostring(s.level),
			tostring(d.owned),
			tostring(d.students),
			tostring(d.tier),
			tostring(d.lifetimeIncome),
			tostring(s.skills.leadership),
			tostring(Ctx.s.selectedPad or 0),
			tostring(#d.buildings),
			tostring(d.staff.dosen),
			tostring(d.staff.admin),
			buildingSig(d),
		}, "|")
	elseif tabId == "karier" then
		local sk = {}
		for _, id in ipairs(Config.SKILL_ORDER) do
			table.insert(sk, tostring(s.skills[id]))
		end
		local st = s.stats
		return table.concat({
			tostring(s.level),
			tostring(s.rep),
			tostring(s.skillPoints),
			table.concat(sk, ","),
			tostring(st.teachingSessions),
			tostring(st.consultations),
			tostring(st.meetings),
			tostring(st.publications),
			tostring(st.correctAnswers),
			tostring(st.totalAnswers),
			tostring(st.libraryVisits),
			tostring(st.totalEarned),
		}, "|")
	elseif tabId == "riset" then
		local r = s.research
		return table.concat({
			tostring(s.level),
			tostring(s.energy),
			tostring(s.skills.research),
			tostring(r.topic),
			tostring(r.stage),
			tostring(r.step),
			tostring(r.steps),
		}, "|")
	elseif tabId == "misi" then
		local q = s.quest
		return table.concat({
			tostring(q.index),
			tostring(q.progress),
			tostring(q.ready),
			tostring(q.allDone),
		}, "|")
	elseif tabId == "toko" then
		return table.concat({
			tostring(s.money),
			tostring(s.energy),
			tostring(s.maxEnergy),
		}, "|")
	end
	return ""
end

function Panel.build()
	local ui = Ctx.ui
	local gui = ui.gui
	local layer = Theme.frame({
		Parent = gui,
		Name = "PanelLayer",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		NoStroke = true,
		Corner = 0,
		ZIndex = 10,
		Visible = false,
	})
	ui.panelLayer = layer

	local dim = Theme.frame({
		Parent = layer,
		Name = "Dim",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = C.dim,
		BackgroundTransparency = 0.3,
		NoStroke = true,
		Corner = 0,
		ZIndex = 10,
	})
	dim.Active = true
	ui.panelDim = dim
	dim.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Panel.close()
		end
	end)

	local panel = Theme.frame({
		Parent = layer,
		Name = "Panel",
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.02,
		StrokeColor = C.stroke,
		StrokeTransparency = 0.25,
		Corner = 18,
		ZIndex = 11,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
	})
	ui.panel = panel

	ui.panelIcon = Theme.label({
		Parent = panel,
		Text = "🏛️",
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	ui.panelTitle = Theme.label({
		Parent = panel,
		Text = "Kampus Saya",
		Font = Enum.Font.FredokaOne,
		TextSize = 20,
		TextColor3 = C.gold,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	ui.panelSub = Theme.label({
		Parent = panel,
		Text = "",
		TextSize = 11,
		TextColor3 = C.muted,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	ui.panelClose = Widgets.closeButton(panel, function()
		Panel.close()
	end)
	ui.panelClose.ZIndex = 13

	ui.tabBar = Theme.frame({
		Parent = panel,
		BackgroundColor3 = C.card,
		BackgroundTransparency = 0.45,
		Corner = 12,
		StrokeTransparency = 0.6,
		ZIndex = 12,
	})
	ui.tabButtons = {}
	for _, t in ipairs(Ctx.TABS) do
		local b = Theme.button({
			Parent = ui.tabBar,
			Text = t.icon .. "  " .. t.label,
			TextSize = 13,
			Corner = 10,
			BackgroundColor3 = C.card,
			BackgroundTransparency = 0.2,
			StrokeTransparency = 0.5,
			TextColor3 = C.text,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 13,
		})
		local tabId = t.id
		Theme.onClick(b, function()
			Panel.selectTab(tabId)
		end)
		table.insert(ui.tabButtons, { btn = b, id = tabId })
	end

	ui.tabDivider = Theme.frame({
		Parent = panel,
		BackgroundColor3 = C.stroke,
		BackgroundTransparency = 0.6,
		NoStroke = true,
		Corner = 0,
		ZIndex = 12,
	})

	ui.scroll, ui.panelContent, ui.panelList = Theme.scroll(panel, { ZIndex = 12 })
	ui.scroll.Active = true
	ui.panelList.Padding = UDim.new(0, 10)
	ui.scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if not ui.restoring then
			Ctx.s.scrollMemory[Ctx.s.panelTab] = ui.scroll.CanvasPosition.Y
		end
	end)
end

function Panel.layout()
	local s = Ctx.s
	local ui = Ctx.ui
	if not ui.panel then
		return
	end
	local compact = s.compact
	local pw = s.panelWidth
	local ph = s.panelHeight
	local panel = ui.panel
	panel.Size = UDim2.fromOffset(pw, ph)

	local hh = if compact then 44 else 54
	local th = if compact then 38 else 44

	ui.panelIcon.Position = UDim2.fromOffset(if compact then 10 else 14, math.floor((hh - 28) / 2))
	ui.panelIcon.Size = UDim2.fromOffset(28, 28)
	ui.panelIcon.TextSize = if compact then 18 else 22
	local tx = if compact then 42 else 52
	ui.panelTitle.Position = UDim2.fromOffset(tx, if compact then 3 else 5)
	ui.panelTitle.Size = UDim2.new(1, -(tx + 56), 0, if compact then 22 else 26)
	ui.panelTitle.TextSize = if compact then 17 else 20
	ui.panelSub.Position = UDim2.fromOffset(tx, if compact then 24 else 31)
	ui.panelSub.Size = UDim2.new(1, -(tx + 56), 0, 14)
	ui.panelSub.TextSize = if compact then 10 else 11
	ui.panelClose.Position = UDim2.new(1, -8, 0, math.floor((hh - 32) / 2))
	ui.panelClose.Size = UDim2.fromOffset(32, 32)

	local barX = if compact then 8 else 10
	local barW = pw - barX * 2
	ui.tabBar.Position = UDim2.fromOffset(barX, hh)
	ui.tabBar.Size = UDim2.fromOffset(barW, th)
	local pad = 4
	local gap = if compact then 4 else 5
	local n = #ui.tabButtons
	local bw = math.floor((barW - pad * 2 - gap * (n - 1)) / n)
	local bh = th - pad * 2
	for i, tb in ipairs(ui.tabButtons) do
		tb.btn.Position = UDim2.fromOffset(pad + (i - 1) * (bw + gap), pad)
		tb.btn.Size = UDim2.fromOffset(bw, bh)
		tb.btn.TextSize = if compact then 10 else 13
	end

	ui.tabDivider.Position = UDim2.fromOffset(barX, hh + th + 6)
	ui.tabDivider.Size = UDim2.fromOffset(barW, 1)

	local scrollX = if compact then 6 else 10
	local scrollTop = hh + th + 12
	local scrollW = pw - scrollX * 2
	ui.scroll.Position = UDim2.fromOffset(scrollX, scrollTop)
	ui.scroll.Size = UDim2.new(1, -scrollX * 2, 1, -(scrollTop + (if compact then 6 else 10)))
	ui.panelContentW = scrollW - 10

	local key = tostring(pw) .. "x" .. tostring(ph) .. (if compact then "c" else "d") .. tostring(ui.panelContentW)
	if key ~= ui.lastLayoutKey then
		ui.lastLayoutKey = key
		if s.panelOpen then
			Panel.render(true)
		end
	end
end

function Panel.render(force: boolean?)
	local s = Ctx.s
	local ui = Ctx.ui
	if not ui.panel then
		return
	end
	local state = s.state
	if not state then
		return
	end
	local tabId = s.panelTab
	if tabId ~= s.renderedTab then
		force = true
	end
	local sig = tabId .. "|" .. signature(tabId)
	if not force and sig == s.lastSig then
		return
	end
	s.lastSig = sig
	s.renderedTab = tabId

	local info = Ctx.tabInfo(tabId)
	ui.panelIcon.Text = info.icon
	ui.panelTitle.Text = info.title
	ui.panelSub.Text = info.sub
	for _, tb in ipairs(ui.tabButtons) do
		local active = tb.id == tabId
		tb.btn.BackgroundColor3 = if active then C.card2 else C.card
		tb.btn.BackgroundTransparency = if active then 0 else 0.55
		tb.btn.TextColor3 = if active then C.gold else C.muted
		local stroke = tb.btn:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if active then C.gold else C.stroke
			stroke.Transparency = if active then 0.15 else 0.7
			stroke.Thickness = if active then 1.5 else 1
		end
	end

	local scroll = ui.scroll
	local content = ui.panelContent
	local prev = s.scrollMemory[tabId] or 0
	ui.restoring = true
	for _, ch in ipairs(content:GetChildren()) do
		if not ch:IsA("UIListLayout") then
			ch:Destroy()
		end
	end
	s.live = {}
	scroll.CanvasPosition = Vector2.new(0, 0)
	Panels.build(tabId, content, ui.panelContentW or 700)
	task.spawn(function()
		task.wait()
		if s.panelTab == tabId then
			local maxScroll = math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteSize.Y)
			scroll.CanvasPosition = Vector2.new(0, math.min(prev, maxScroll))
		end
		task.wait()
		ui.restoring = false
	end)
end

function Panel.selectTab(tabId: string)
	local s = Ctx.s
	s.panelTab = tabId
	Panel.render(true)
end

function Panel.open(tabId: string?)
	local s = Ctx.s
	local ui = Ctx.ui
	if not ui.panel then
		return
	end
	s.panelOpen = true
	if tabId and tabId ~= s.panelTab then
		s.panelTab = tabId
	end
	ui.panelLayer.Visible = true
	Panel.layout()
	Panel.render(true)
end

function Panel.close()
	local s = Ctx.s
	local ui = Ctx.ui
	s.panelOpen = false
	if ui.panelLayer then
		ui.panelLayer.Visible = false
	end
end

return Panel
