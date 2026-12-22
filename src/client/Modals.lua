--!strict
-- Activity modals (teaching quiz, consultation/meeting scenarios) and the welcome tutorial.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local Ctx = require(script.Parent.Ctx)
local C = Theme.C

local Modals = {}

local function measure(text: string, size: number, font: Enum.Font, width: number): number
	local ok, bounds = pcall(function()
		return TextService:GetTextSize(text, size, font, Vector2.new(width, 4000))
	end)
	if ok and bounds then
		return bounds.Y
	end
	return size * 2
end

local function viewport(): Vector2
	return Ctx.viewport()
end

local function makeOverlay(layer: Instance): Frame
	for _, ch in ipairs(layer:GetChildren()) do
		ch:Destroy()
	end
	local dim = Theme.frame({
		Parent = layer,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = C.dim,
		BackgroundTransparency = 0.3,
		NoStroke = true,
		Corner = 0,
	})
	dim.Active = true
	return dim
end

-- ---------------------------------------------------------------------------
-- STUDENT CHIP
-- ---------------------------------------------------------------------------
local function studentChip(parent: Instance, mw: number, y: number, emoji: string, name: string, title: string): Frame
	local inner = mw - 32
	local chip = Theme.frame({
		Parent = parent,
		Size = UDim2.fromOffset(inner, 44),
		Position = UDim2.fromOffset(16, y),
		BackgroundColor3 = C.card2,
		BackgroundTransparency = 0.15,
		Corner = 12,
		StrokeTransparency = 0.4,
	})
	Theme.label({
		Parent = chip,
		Text = emoji,
		Size = UDim2.fromOffset(42, 44),
		Position = UDim2.fromOffset(6, 0),
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	Theme.label({
		Parent = chip,
		Text = name,
		Size = UDim2.new(1, -64, 0, 20),
		Position = UDim2.fromOffset(54, 4),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = C.text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	Theme.label({
		Parent = chip,
		Text = title,
		Size = UDim2.new(1, -64, 0, 15),
		Position = UDim2.fromOffset(54, 24),
		TextSize = 11,
		TextColor3 = C.gold,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	return chip
end

-- ---------------------------------------------------------------------------
-- TEACHING RENDERER
-- ---------------------------------------------------------------------------
local function renderTeaching(act: any, layer: Instance, compact: boolean)
	local vp = viewport()
	local live = Ctx.s.live
	local cb = Ctx.cb
	local mw = math.min(if compact then 600 else 660, vp.X - 16)
	local inner = mw - 32
	makeOverlay(layer)

	if act.phase == "summary" then
		local sm = act.summary
		local mh = 352
		local modal = Theme.frame({
			Parent = layer,
			Size = UDim2.fromOffset(mw, mh),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.bg,
			BackgroundTransparency = 0.02,
			StrokeColor = C.gold,
			StrokeTransparency = 0.25,
			Corner = 18,
			ZIndex = 2,
		})
		Theme.label({
			Parent = modal,
			Text = "🎓 Sesi Mengajar Selesai!",
			Size = UDim2.new(1, -32, 0, 28),
			Position = UDim2.fromOffset(16, 14),
			Font = Enum.Font.FredokaOne,
			TextSize = 21,
			TextColor3 = C.gold,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		local gradeEmoji = if sm.correct >= 4 then "🌟" elseif sm.correct == 3 then "🎉" elseif sm.correct == 2 then "👍" else "💪"
		Theme.label({
			Parent = modal,
			Text = gradeEmoji,
			Size = UDim2.new(1, 0, 0, 50),
			Position = UDim2.fromOffset(0, 46),
			TextSize = 40,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Theme.label({
			Parent = modal,
			Text = sm.grade or "Selesai",
			Size = UDim2.new(1, 0, 0, 30),
			Position = UDim2.fromOffset(0, 98),
			Font = Enum.Font.FredokaOne,
			TextSize = 24,
			TextColor3 = C.gold,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Theme.label({
			Parent = modal,
			Text = "Benar " .. tostring(sm.correct) .. " dari " .. tostring(sm.total) .. " pertanyaan",
			Size = UDim2.new(1, 0, 0, 18),
			Position = UDim2.fromOffset(0, 132),
			TextSize = 13,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		local box = Theme.frame({
			Parent = modal,
			Size = UDim2.new(1, -32, 0, 104),
			Position = UDim2.fromOffset(16, 160),
			BackgroundColor3 = C.card,
			BackgroundTransparency = 0.05,
			Corner = 12,
			StrokeTransparency = 0.4,
		})
		local rows = {
			{ "💰 Gaji mengajar", "+" .. Widgets.money(sm.payout), C.gold },
			{ "✨ Pengalaman", "+" .. tostring(sm.xp) .. " XP", C.teal },
			{ "⭐ Reputasi", "+" .. tostring(sm.rep), C.green },
			{ "🎯 Bonus akurasi", if sm.bonus > 0 then "+" .. Widgets.money(sm.bonus) else "—", C.muted },
		}
		for i, r in ipairs(rows) do
			local y = 10 + (i - 1) * 22
			Theme.label({
				Parent = box,
				Text = r[1],
				Size = UDim2.new(0.5, -16, 0, 20),
				Position = UDim2.fromOffset(14, y),
				TextSize = 13,
				TextColor3 = C.muted,
				TextYAlignment = Enum.TextYAlignment.Center,
			})
			Theme.label({
				Parent = box,
				Text = r[2],
				Size = UDim2.new(0.5, -16, 0, 20),
				Position = UDim2.new(0.5, 0, 0, y),
				Font = Enum.Font.GothamBold,
				TextSize = 13,
				TextColor3 = r[3],
				TextXAlignment = Enum.TextXAlignment.Right,
				TextYAlignment = Enum.TextYAlignment.Center,
			})
		end
		local doneBtn = Theme.button({
			Parent = modal,
			Text = "Selesai ✓",
			Size = UDim2.new(1, -32, 0, 46),
			Position = UDim2.new(0, 16, 1, -58),
			BackgroundColor3 = C.gold,
			TextColor3 = C.bg,
			Font = Enum.Font.FredokaOne,
			TextSize = 18,
			StrokeColor = C.gold,
		})
		Theme.onClick(doneBtn, function()
			cb.closeActivity()
		end)
		return
	end

	local q = act.q
	local fb = act.feedback
	local showFeedback = act.phase == "feedback" and fb ~= nil

	-- Measure
	local promptSize = 15
	local promptH = math.ceil(measure(q.prompt, promptSize, Enum.Font.GothamMedium, inner)) + 4
	local yChip = 74
	local yPrompt = yChip + 52
	local yOptions = yPrompt + promptH + 8
	local optGap = 8
	local optH = if compact then 44 else 52

	local function optionLabel(i: number): string
		local prefix = if i == 1 then "A. " elseif i == 2 then "B. " else "C. "
		return prefix .. q.options[i]
	end
	local longest = 0
	for i = 1, #q.options do
		local hh = math.ceil(measure(optionLabel(i), 14, Enum.Font.GothamMedium, inner - 28)) + 8
		if hh > longest then
			longest = hh
		end
	end
	if longest > optH then
		optH = math.min(if compact then 58 else 64, longest)
	end

	local fbH = 0
	local fbTextW = inner - 140
	local explainH = 0
	if showFeedback then
		explainH = math.ceil(measure(fb.explain, 11, Enum.Font.GothamMedium, fbTextW)) + 2
		fbH = math.max(if compact then 54 else 60, 26 + explainH + 10)
	end
	local needed = yOptions + 3 * (optH + optGap) + (if showFeedback then fbH + 8 else 0) + 14
	local avail = vp.Y - 12
	if needed > avail then
		optH = math.max(34, optH - math.ceil((needed - avail) / 3))
		needed = yOptions + 3 * (optH + optGap) + (if showFeedback then fbH + 8 else 0) + 14
	end
	local mh = math.min(needed, avail)

	local modal = Theme.frame({
		Parent = layer,
		Size = UDim2.fromOffset(mw, mh),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.02,
		StrokeColor = C.gold,
		StrokeTransparency = 0.3,
		Corner = 18,
		ZIndex = 2,
	})
	Theme.label({
		Parent = modal,
		Text = "🎓 Ruang Kelas A  •  Soal " .. tostring(q.index) .. "/" .. tostring(q.total),
		Size = UDim2.new(1, -68, 0, 26),
		Position = UDim2.fromOffset(16, 12),
		Font = Enum.Font.FredokaOne,
		TextSize = 18,
		TextColor3 = C.gold,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local closeBtn = Widgets.closeButton(modal, function()
		cb.requestCloseActivity()
	end)
	closeBtn.ZIndex = 3
	-- Timer bar
	local barBg, barFill = Theme.bar(modal, nil, 8, C.teal)
	barBg.Position = UDim2.fromOffset(16, 42)
	barBg.Size = UDim2.fromOffset(inner, 8)
	local timerLbl = Theme.label({
		Parent = modal,
		Text = "⏱️ 14s",
		Size = UDim2.new(1, -32, 0, 16),
		Position = UDim2.fromOffset(16, 53),
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.muted,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	live.activityBar = barFill
	live.activityTimer = timerLbl
	live.activityBarBg = barBg

	studentChip(modal, mw, yChip, q.emoji, q.student, q.title)
	Theme.label({
		Parent = modal,
		Text = q.prompt,
		Size = UDim2.fromOffset(inner, promptH),
		Position = UDim2.fromOffset(16, yPrompt),
		TextSize = promptSize,
		TextColor3 = C.text,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.05,
	})

	for i = 1, #q.options do
		local bg = C.card2
		local stroke = C.stroke
		local textColor = C.text
		if showFeedback then
			if i == fb.correctIndex then
				bg = C.greenDark
				stroke = C.green
				textColor = C.white
			elseif i == fb.chosen then
				bg = Color3.fromRGB(118, 42, 42)
				stroke = C.coral
				textColor = Color3.fromRGB(255, 224, 220)
			else
				textColor = C.muted
			end
		end
		local opt = Theme.button({
			Parent = modal,
			Text = optionLabel(i),
			Size = UDim2.fromOffset(inner, optH),
			Position = UDim2.fromOffset(16, yOptions + (i - 1) * (optH + optGap)),
			BackgroundColor3 = bg,
			TextColor3 = textColor,
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			TextWrapped = true,
			Corner = 12,
			StrokeColor = stroke,
			StrokeTransparency = 0.25,
			StrokeThickness = if showFeedback and (i == fb.correctIndex or i == fb.chosen) then 2 else 1,
		})
		if showFeedback then
			Theme.setEnabled(opt, false)
		else
			Theme.onClick(opt, function()
				cb.submitTeach(i)
			end)
		end
	end

	if showFeedback then
		local fbY = yOptions + 3 * (optH + optGap) + 2
		local box = Theme.frame({
			Parent = modal,
			Size = UDim2.fromOffset(inner, fbH),
			Position = UDim2.fromOffset(16, fbY),
			BackgroundColor3 = C.card2,
			BackgroundTransparency = 0.15,
			Corner = 12,
			StrokeColor = if fb.correct then C.green else C.coral,
			StrokeTransparency = 0.4,
			ZIndex = 2,
		})
		local verdict
		if fb.timedOut then
			verdict = "⏰ Waktu habis!"
		elseif fb.correct then
			verdict = "✅ Tepat sekali!"
		else
			verdict = "❌ Kurang tepat"
		end
		Theme.label({
			Parent = box,
			Text = verdict,
			Size = UDim2.new(1, -140, 0, 20),
			Position = UDim2.fromOffset(12, 6),
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = if fb.correct then C.green else C.coral,
		})
		Theme.label({
			Parent = box,
			Text = fb.explain,
			Size = UDim2.fromOffset(fbTextW, math.max(20, explainH)),
			Position = UDim2.fromOffset(12, 26),
			TextSize = 11,
			TextColor3 = C.muted,
			TextWrapped = true,
			LineHeight = 1.0,
		})
		local nextBtn = Theme.button({
			Parent = box,
			Text = if fb.isLast then "Lihat Hasil →" else "Lanjut →",
			Size = UDim2.fromOffset(116, 38),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = C.gold,
			TextColor3 = C.bg,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			Corner = 10,
			StrokeColor = C.gold,
			ZIndex = 3,
		})
		Theme.onClick(nextBtn, function()
			cb.teachContinue()
		end)
	end
end

-- ---------------------------------------------------------------------------
-- SCENARIO RENDERER (consult / meeting)
-- ---------------------------------------------------------------------------
local function renderScenario(act: any, layer: Instance, compact: boolean)
	local vp = viewport()
	local cb = Ctx.cb
	local mw = math.min(if compact then 600 else 640, vp.X - 16)
	local inner = mw - 32
	makeOverlay(layer)
	local sc = act.scenario
	local isConsult = act.kind == "consult"

	if act.phase == "result" then
		local res = act.result
		local mh = 316
		local modal = Theme.frame({
			Parent = layer,
			Size = UDim2.fromOffset(mw, mh),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.bg,
			BackgroundTransparency = 0.02,
			StrokeColor = if res.correct then C.green else C.coral,
			StrokeTransparency = 0.25,
			Corner = 18,
			ZIndex = 2,
		})
		Theme.label({
			Parent = modal,
			Text = if isConsult then "💬 Konsultasi Selesai" else "🏢 Rapat Selesai",
			Size = UDim2.new(1, -32, 0, 24),
			Position = UDim2.fromOffset(16, 14),
			Font = Enum.Font.FredokaOne,
			TextSize = 18,
			TextColor3 = C.gold,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Theme.label({
			Parent = modal,
			Text = if res.correct then "✅ Tanggapan Tepat!" else "❌ Kurang Tepat",
			Size = UDim2.new(1, -32, 0, 34),
			Position = UDim2.fromOffset(16, 48),
			Font = Enum.Font.FredokaOne,
			TextSize = 26,
			TextColor3 = if res.correct then C.green else C.coral,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		local box = Theme.frame({
			Parent = modal,
			Size = UDim2.new(1, -32, 0, 72),
			Position = UDim2.fromOffset(16, 92),
			BackgroundColor3 = C.card2,
			BackgroundTransparency = 0.15,
			Corner = 12,
			StrokeTransparency = 0.45,
		})
		Theme.label({
			Parent = box,
			Text = res.explain,
			Size = UDim2.new(1, -24, 1, -12),
			Position = UDim2.fromOffset(12, 6),
			TextSize = 12,
			TextColor3 = C.text,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		local rw = res.rewards
		local rewardFrame = Theme.frame({
			Parent = modal,
			Size = UDim2.new(1, -32, 0, 46),
			Position = UDim2.fromOffset(16, 174),
			BackgroundColor3 = C.card,
			BackgroundTransparency = 0.05,
			Corner = 12,
			StrokeColor = C.gold,
			StrokeTransparency = 0.5,
		})
		Theme.label({
			Parent = rewardFrame,
			Text = "💰 +" .. Widgets.money(rw.money) .. "    ✨ +" .. tostring(rw.xp) .. " XP    ⭐ +" .. tostring(rw.rep) .. " Rep",
			Size = UDim2.new(1, -20, 1, 0),
			Position = UDim2.fromOffset(10, 0),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = C.gold,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextScaled = true,
		})
		local doneBtn = Theme.button({
			Parent = modal,
			Text = "Tutup ✓",
			Size = UDim2.new(1, -32, 0, 46),
			Position = UDim2.new(0, 16, 1, -58),
			BackgroundColor3 = C.gold,
			TextColor3 = C.bg,
			Font = Enum.Font.FredokaOne,
			TextSize = 18,
			StrokeColor = C.gold,
		})
		Theme.onClick(doneBtn, function()
			cb.closeActivity()
		end)
		return
	end

	-- Scenario question phase
	local promptSize = 14
	local promptH = math.ceil(measure(sc.prompt, promptSize, Enum.Font.GothamMedium, inner)) + 4
	local yChip = 72
	local yPrompt = yChip + 52
	local yOptions = yPrompt + promptH + 8
	local optGap = 8
	local optH = if compact then 48 else 54
	local function optionLabel(i: number): string
		local prefix = if i == 1 then "A. " elseif i == 2 then "B. " else "C. "
		return prefix .. sc.options[i]
	end
	local longest = 0
	for i = 1, #sc.options do
		local hh = math.ceil(measure(optionLabel(i), 14, Enum.Font.GothamMedium, inner - 28)) + 8
		if hh > longest then
			longest = hh
		end
	end
	if longest > optH then
		optH = math.min(if compact then 62 else 68, longest)
	end
	local avail = vp.Y - 12
	local needed = yOptions + #sc.options * (optH + optGap) + 8
	if needed > avail then
		optH = math.max(34, optH - math.ceil((needed - avail) / #sc.options))
		needed = yOptions + #sc.options * (optH + optGap) + 8
	end
	local mh = math.min(needed, avail)

	local modal = Theme.frame({
		Parent = layer,
		Size = UDim2.fromOffset(mw, mh),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.02,
		StrokeColor = if isConsult then C.teal else C.blue,
		StrokeTransparency = 0.25,
		Corner = 18,
		ZIndex = 2,
	})
	Theme.label({
		Parent = modal,
		Text = if isConsult then "💬 Konsultasi Mahasiswa" else "🏢 Rapat Koordinasi",
		Size = UDim2.new(1, -68, 0, 26),
		Position = UDim2.fromOffset(16, 12),
		Font = Enum.Font.FredokaOne,
		TextSize = 18,
		TextColor3 = if isConsult then C.teal else C.blue,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local closeBtn = Widgets.closeButton(modal, function()
		cb.requestCloseActivity()
	end)
	closeBtn.ZIndex = 3
	Theme.label({
		Parent = modal,
		Text = "⏱️ Pilih respons terbaikmu — tidak ada batas waktu.",
		Size = UDim2.new(1, -32, 0, 16),
		Position = UDim2.fromOffset(16, 42),
		TextSize = 11,
		TextColor3 = C.muted,
	})
	studentChip(modal, mw, yChip, sc.emoji, sc.student, sc.title)
	Theme.label({
		Parent = modal,
		Text = sc.prompt,
		Size = UDim2.fromOffset(inner, promptH),
		Position = UDim2.fromOffset(16, yPrompt),
		TextSize = promptSize,
		TextColor3 = C.text,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.05,
	})
	for i = 1, #sc.options do
		local opt = Theme.button({
			Parent = modal,
			Text = optionLabel(i),
			Size = UDim2.fromOffset(inner, optH),
			Position = UDim2.fromOffset(16, yOptions + (i - 1) * (optH + optGap)),
			BackgroundColor3 = if act.answered and act.chosen == i then C.card3 else C.card2,
			TextColor3 = C.text,
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			TextWrapped = true,
			Corner = 12,
			StrokeColor = C.stroke,
			StrokeTransparency = 0.25,
		})
		if act.answered then
			Theme.setEnabled(opt, false)
		else
			Theme.onClick(opt, function()
				cb.chooseScenario(i)
			end)
		end
	end
end

function Modals.renderActivity()
	local s = Ctx.s
	local layer = Ctx.ui.activityLayer
	if not layer then
		return
	end
	local act = s.activity
	if not act then
		for _, ch in ipairs(layer:GetChildren()) do
			ch:Destroy()
		end
		return
	end
	if act.kind == "teaching" then
		renderTeaching(act, layer, s.compact)
	else
		renderScenario(act, layer, s.compact)
	end
end

-- ---------------------------------------------------------------------------
-- WELCOME TUTORIAL
-- ---------------------------------------------------------------------------
function Modals.renderWelcome()
	local s = Ctx.s
	local layer = Ctx.ui.welcomeLayer
	if not layer or not s.state then
		return
	end
	local cb = Ctx.cb
	local vp = viewport()
	local compact = s.compact
	local w = math.min(640, vp.X - 16)
	local h = math.min(620, vp.Y - 12)
	makeOverlay(layer)

	local modal = Theme.frame({
		Parent = layer,
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.02,
		StrokeColor = C.gold,
		StrokeTransparency = 0.25,
		Corner = 18,
		ZIndex = 2,
	})
	Theme.label({
		Parent = modal,
		Text = "🎓 Selamat Datang, Dosen Baru!",
		Size = UDim2.new(1, -32, 0, 28),
		Position = UDim2.fromOffset(16, 12),
		Font = Enum.Font.FredokaOne,
		TextSize = if compact then 19 else 23,
		TextColor3 = C.gold,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Theme.label({
		Parent = modal,
		Text = "Kampus Nusantara menanti kontribusimu, " .. Players.LocalPlayer.DisplayName .. "!",
		Size = UDim2.new(1, -32, 0, 18),
		Position = UDim2.fromOffset(16, 42),
		TextSize = 12,
		TextColor3 = C.muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local btnH = if compact then 42 else 48
	local btnY = h - btnH - 12
	local scroll = Theme.scroll(modal, {
		Size = UDim2.new(1, -24, 1, -(66 + btnH + 24)),
		Position = UDim2.fromOffset(12, 64),
		ZIndex = 2,
	})
	local content = scroll:FindFirstChild("Content")
	local list = content:FindFirstChildOfClass("UIListLayout")
	list.Padding = UDim.new(0, 8)
	local order = 0
	local function addContent(inst: Instance)
		order += 1
		inst.LayoutOrder = order
		inst.Parent = content
		return inst
	end

	local intro = Theme.frame({
		BackgroundColor3 = C.card2,
		BackgroundTransparency = 0.2,
		Corner = 12,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		StrokeColor = C.gold,
		StrokeTransparency = 0.5,
	})
	Theme.pad(intro, 10, 12, 10, 12)
	local introList = Instance.new("UIListLayout")
	introList.FillDirection = Enum.FillDirection.Vertical
	introList.SortOrder = Enum.SortOrder.LayoutOrder
	introList.Padding = UDim.new(0, 4)
	introList.Parent = intro
	Theme.label({
		Parent = intro,
		LayoutOrder = 1,
		Text = "Kamu adalah dosen baru di Kampus Nusantara. Mulai dari mengajar mahasiswa, membangun reputasi, hingga membangun kampus impianmu sendiri!",
		TextSize = 13,
		TextColor3 = C.text,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	})
	addContent(intro)

	local steps = {
		{ "1", "📜", "Ikuti Misi", "Cek kartu misi di kiri bawah. Selesaikan misi berurutan untuk hadiah uang, XP, dan reputasi." },
		{ "2", "🎓", "Mengajar di Ruang Kelas A", "Datangi gedung barat laut plaza, tekan prompt di podium, dan jawab 4 kuis kelas sebelum waktu habis." },
		{ "3", "🧑‍🏫", "Aktivitas Lain", "Konsultasi di Kantor Dosen, riset di Lab Riset, baca di Perpustakaan, rapat di Ruang Rapat, dan makan di Kantin." },
		{ "4", "🏗️", "Bangun Kampus Sendiri", "Kumpulkan Rp600, beli Lahan Kampus lewat Portal Kampus (kiri area spawn), lalu bangun fasilitas, rekrut staf, dan naikkan jenjang kampusmu!" },
	}
	for _, st in ipairs(steps) do
		local row = Theme.frame({
			BackgroundColor3 = C.card,
			BackgroundTransparency = 0.05,
			Corner = 12,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			StrokeTransparency = 0.45,
		})
		Theme.pad(row, 9, 12, 9, 10)
		local rowList = Instance.new("UIListLayout")
		rowList.FillDirection = Enum.FillDirection.Vertical
		rowList.SortOrder = Enum.SortOrder.LayoutOrder
		rowList.Padding = UDim.new(0, 3)
		rowList.Parent = row
		local rowHead = Theme.frame({
			Parent = row,
			LayoutOrder = 1,
			BackgroundTransparency = 1,
			NoStroke = true,
			Corner = 0,
			Size = UDim2.new(1, 0, 0, 22),
		})
		Theme.label({
			Parent = rowHead,
			Text = st[2] .. "  " .. st[3],
			Size = UDim2.new(1, 0, 1, 0),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = C.gold,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		Theme.label({
			Parent = row,
			LayoutOrder = 2,
			Text = st[4],
			TextSize = 12,
			TextColor3 = C.muted,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		})
		addContent(row)
	end

	local controls = Theme.frame({
		BackgroundColor3 = C.rowDone,
		BackgroundTransparency = 0.35,
		Corner = 12,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		StrokeColor = C.teal,
		StrokeTransparency = 0.5,
	})
	Theme.pad(controls, 9, 12, 9, 12)
	local cList = Instance.new("UIListLayout")
	cList.FillDirection = Enum.FillDirection.Vertical
	cList.SortOrder = Enum.SortOrder.LayoutOrder
	cList.Parent = controls
	Theme.label({
		Parent = controls,
		LayoutOrder = 1,
		Text = "💻 PC: WASD bergerak • Spasi lompat • E berinteraksi\n📱 HP: joystick kiri • tombol lompat kanan • tombol interaksi otomatis muncul\n🔘 Tombol bulat kanan atas membuka Kampus, Karier, Riset, Misi, dan Toko.",
		TextSize = 12,
		TextColor3 = C.text,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	})
	addContent(controls)

	local startBtn = Theme.button({
		Parent = modal,
		Text = "Mulai Mengabdi! 🚀",
		Size = UDim2.new(1, -32, 0, btnH),
		Position = UDim2.new(0, 16, 1, -btnH - 12),
		BackgroundColor3 = C.gold,
		TextColor3 = C.bg,
		Font = Enum.Font.FredokaOne,
		TextSize = 18,
		StrokeColor = C.gold,
		ZIndex = 3,
	})
	Theme.onClick(startBtn, function()
		s.welcomeVisible = false
		s.welcomeDismissed = true
		for _, ch in ipairs(layer:GetChildren()) do
			ch:Destroy()
		end
		cb.act("dismiss_tutorial")
	end)
end

return Modals
