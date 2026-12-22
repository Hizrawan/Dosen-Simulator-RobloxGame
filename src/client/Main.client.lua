--!nonstrict
-- Dosen Simulator: Kampus Nusantara — client entry point.
-- Wires remotes, state, HUD, panel, activity modals, toasts and confirm dialogs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local DoAction = remotes:WaitForChild("DoAction")
local StateChanged = remotes:WaitForChild("StateChanged")
local Notify = remotes:WaitForChild("Notify")
local OpenPanelRemote = remotes:WaitForChild("OpenPanel")
local OpenActivity = remotes:WaitForChild("OpenActivity")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Theme = require(script.Parent.Theme)
local Ctx = require(script.Parent.Ctx)
local Hud = require(script.Parent.Hud)
local Panel = require(script.Parent.Panel)
local Modals = require(script.Parent.Modals)
local C = Theme.C

-- ---------------------------------------------------------------------------
-- ScreenGui + layers
-- ---------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "DosenSimulatorUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ClipToDeviceSafeArea = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 5
gui.Parent = playerGui
Ctx.ui.gui = gui

Hud.build(gui)

local toastHolder = Instance.new("Frame")
toastHolder.Name = "ToastHolder"
toastHolder.BackgroundTransparency = 1
toastHolder.BorderSizePixel = 0
toastHolder.Size = UDim2.new(0, 330, 0, 0)
toastHolder.AutomaticSize = Enum.AutomaticSize.Y
toastHolder.ZIndex = 8
toastHolder.Parent = gui
local toastList = Instance.new("UIListLayout")
toastList.FillDirection = Enum.FillDirection.Vertical
toastList.SortOrder = Enum.SortOrder.LayoutOrder
toastList.Padding = UDim.new(0, 6)
toastList.Parent = toastHolder
Ctx.ui.toastHolder = toastHolder

Panel.build()

local activityLayer = Theme.frame({
	Parent = gui,
	Name = "ActivityLayer",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	NoStroke = true,
	Corner = 0,
	ZIndex = 16,
})
Ctx.ui.activityLayer = activityLayer

local welcomeLayer = Theme.frame({
	Parent = gui,
	Name = "WelcomeLayer",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	NoStroke = true,
	Corner = 0,
	ZIndex = 20,
})
Ctx.ui.welcomeLayer = welcomeLayer

local confirmLayer = Theme.frame({
	Parent = gui,
	Name = "ConfirmLayer",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	NoStroke = true,
	Corner = 0,
	ZIndex = 40,
})
Ctx.ui.confirmLayer = confirmLayer

-- ---------------------------------------------------------------------------
-- Server action bridge (serialised so rapid taps never hit the rate limit)
-- ---------------------------------------------------------------------------
local actionBusy = false

local function act(action, payload)
	local waited = 0
	while actionBusy and waited < 3 do
		task.wait(0.03)
		waited += 0.03
	end
	actionBusy = true
	payload = payload or {}
	payload.action = action
	local ok, resp = pcall(function()
		return DoAction:InvokeServer(payload)
	end)
	actionBusy = false
	if not ok or type(resp) ~= "table" then
		return { ok = false, msg = "Koneksi ke server bermasalah. Coba lagi." }
	end
	return resp
end

-- ---------------------------------------------------------------------------
-- Toasts
-- ---------------------------------------------------------------------------
local toastOrder = 0
local activeToasts = {}

local function toast(msg, kind)
	if not msg or msg == "" then
		return
	end
	kind = kind or "info"
	local accent = C.teal
	if kind == "gold" then
		accent = C.gold
	elseif kind == "good" then
		accent = C.green
	elseif kind == "warn" then
		accent = C.coral
	end
	toastOrder += 1
	local item = Theme.frame({
		Parent = toastHolder,
		LayoutOrder = toastOrder,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.05,
		StrokeColor = accent,
		StrokeTransparency = 0.25,
		Corner = 10,
	})
	Theme.pad(item, 7, 10, 7, 12)
	Theme.label({
		Parent = item,
		Text = msg,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = 12,
		TextColor3 = C.text,
		TextWrapped = true,
		Font = Enum.Font.GothamMedium,
	})
	table.insert(activeToasts, item)
	while #activeToasts > 4 do
		local old = table.remove(activeToasts, 1)
		if old and old.Parent then
			old:Destroy()
		end
	end
	task.delay(4.5, function()
		if item.Parent then
			item:Destroy()
		end
		local idx = table.find(activeToasts, item)
		if idx then
			table.remove(activeToasts, idx)
		end
	end)
end

-- ---------------------------------------------------------------------------
-- Confirm dialog
-- ---------------------------------------------------------------------------
local function showConfirm(title, body, confirmText, onConfirm)
	local layer = confirmLayer
	for _, ch in ipairs(layer:GetChildren()) do
		ch:Destroy()
	end
	local vp = Ctx.viewport()
	local w = math.min(460, vp.X - 24)
	local h = 236
	local dim = Theme.frame({
		Parent = layer,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = C.dim,
		BackgroundTransparency = 0.3,
		NoStroke = true,
		Corner = 0,
	})
	dim.Active = true
	local modal = Theme.frame({
		Parent = layer,
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 0.02,
		StrokeColor = C.gold,
		StrokeTransparency = 0.3,
		Corner = 16,
		ZIndex = 2,
	})
	Theme.label({
		Parent = modal,
		Text = title,
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.fromOffset(16, 14),
		Font = Enum.Font.FredokaOne,
		TextSize = 19,
		TextColor3 = C.gold,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	Theme.label({
		Parent = modal,
		Text = body,
		Size = UDim2.new(1, -40, 0, 92),
		Position = UDim2.fromOffset(20, 50),
		TextSize = 13,
		TextColor3 = C.text,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextXAlignment = Enum.TextXAlignment.Center,
		LineHeight = 1.1,
	})
	local function dismiss()
		for _, ch in ipairs(layer:GetChildren()) do
			ch:Destroy()
		end
	end
	local cancel = Theme.button({
		Parent = modal,
		Text = "Batal",
		Size = UDim2.new(0.5, -24, 0, 44),
		Position = UDim2.fromOffset(16, h - 58),
		BackgroundColor3 = C.card2,
		TextColor3 = C.text,
		TextSize = 14,
		Corner = 10,
		StrokeColor = C.stroke,
		ZIndex = 3,
	})
	Theme.onClick(cancel, dismiss)
	local ok = Theme.button({
		Parent = modal,
		Text = confirmText or "Ya, Lanjutkan",
		Size = UDim2.new(0.5, -24, 0, 44),
		Position = UDim2.new(0.5, 8, 0, h - 58),
		BackgroundColor3 = C.gold,
		TextColor3 = C.bg,
		Font = Enum.Font.FredokaOne,
		TextSize = 15,
		Corner = 10,
		StrokeColor = C.gold,
		ZIndex = 3,
	})
	Theme.onClick(ok, function()
		dismiss()
		onConfirm()
	end)
end

-- ---------------------------------------------------------------------------
-- Activity (teaching / consultation / meeting)
-- ---------------------------------------------------------------------------
local maybeShowWelcome

local function renderActivity()
	Modals.renderActivity()
end

local function closeActivity()
	local s = Ctx.s
	s.activity = nil
	Modals.renderActivity()
	maybeShowWelcome()
end

local function submitTeach(choice)
	local s = Ctx.s
	local actv = s.activity
	if not actv or actv.kind ~= "teaching" or actv.phase ~= "question" or actv.lock then
		return
	end
	actv.lock = true
	local resp = act("teach_answer", { index = actv.q.index, choice = if choice then choice else -1 })
	if resp.ok and resp.event == "teaching_feedback" then
		actv.feedback = resp.extra
		actv.phase = "feedback"
		actv.lock = false
		renderActivity()
	else
		actv.lock = false
		toast(resp.msg or "Jawaban gagal dikirim.", "warn")
		if resp.msg and string.find(resp.msg, "Tidak ada sesi") then
			closeActivity()
		end
	end
end

local function teachContinue()
	local s = Ctx.s
	local actv = s.activity
	if not actv or actv.kind ~= "teaching" or actv.phase ~= "feedback" then
		return
	end
	actv.lock = true
	local resp = act("teach_next")
	actv.lock = false
	if not resp.ok then
		toast(resp.msg or "Gagal melanjutkan.", "warn")
		return
	end
	if resp.event == "teaching_question" then
		actv.q = resp.extra.teaching
		actv.timePer = resp.extra.timePerQuestion or Config.TEACHING.timePerQuestion
		actv.qStart = os.clock()
		actv.phase = "question"
		actv.feedback = nil
		actv.autoSent = false
		renderActivity()
	elseif resp.event == "teaching_done" then
		actv.phase = "summary"
		actv.summary = resp.extra
		actv.feedback = nil
		renderActivity()
	else
		closeActivity()
	end
end

local function chooseScenario(i)
	local s = Ctx.s
	local actv = s.activity
	if not actv or actv.kind == "teaching" or actv.phase ~= "question" or actv.lock then
		return
	end
	actv.lock = true
	local actionName = if actv.kind == "consult" then "consult_answer" else "meeting_answer"
	local resp = act(actionName, { choice = i })
	actv.lock = false
	if resp.ok and resp.event == "activity_result" then
		actv.phase = "result"
		actv.result = {
			correct = resp.extra.correct,
			explain = resp.extra.explain,
			rewards = resp.extra.rewards,
		}
		renderActivity()
	else
		toast(resp.msg or "Gagal mengirim jawaban.", "warn")
		if resp.msg and string.find(resp.msg, "Tidak ada kegiatan") then
			closeActivity()
		end
	end
end

local function requestCloseActivity()
	local actv = Ctx.s.activity
	if not actv then
		return
	end
	if actv.kind == "teaching" then
		if actv.phase == "summary" then
			closeActivity()
			return
		end
		showConfirm("Batalkan sesi mengajar?", "Energi yang terpakai tidak kembali dan kamu harus menunggu jeda sebelum mengajar lagi.", "Ya, Batalkan", function()
			act("teach_abort")
			closeActivity()
		end)
	elseif actv.phase == "result" then
		closeActivity()
	else
		showConfirm("Batalkan kegiatan?", "Energi yang sudah dipakai tidak kembali dan kamu harus menunggu jeda sebelum mencoba lagi.", "Ya, Batalkan", function()
			act("activity_cancel")
			closeActivity()
		end)
	end
end

-- ---------------------------------------------------------------------------
-- Welcome tutorial
-- ---------------------------------------------------------------------------
local function hideWelcome(markSeen)
	local s = Ctx.s
	s.welcomeVisible = false
	s.welcomeDismissed = true
	for _, ch in ipairs(welcomeLayer:GetChildren()) do
		ch:Destroy()
	end
	if markSeen then
		act("dismiss_tutorial")
	end
end

maybeShowWelcome = function()
	local s = Ctx.s
	local st = s.state
	if not st then
		return
	end
	if st.flags and st.flags.tutorialSeen == false and not s.welcomeDismissed and not s.welcomeVisible and s.activity == nil then
		s.welcomeVisible = true
		Modals.renderWelcome()
	end
end

-- ---------------------------------------------------------------------------
-- Callbacks exposed to UI modules
-- ---------------------------------------------------------------------------
Ctx.cb.act = act
Ctx.cb.toast = toast
Ctx.cb.confirm = showConfirm
Ctx.cb.rerender = function()
	Panel.render(true)
end
Ctx.cb.closePanel = function()
	Panel.close()
end
Ctx.cb.openPanel = function(tabId)
	if Ctx.s.welcomeVisible then
		hideWelcome(true)
	end
	Panel.open(tabId)
end
Ctx.cb.closeActivity = closeActivity
Ctx.cb.requestCloseActivity = requestCloseActivity
Ctx.cb.submitTeach = submitTeach
Ctx.cb.teachContinue = teachContinue
Ctx.cb.chooseScenario = chooseScenario

-- ---------------------------------------------------------------------------
-- State handling
-- ---------------------------------------------------------------------------
local function onState(st)
	if type(st) ~= "table" then
		return
	end
	local s = Ctx.s
	s.state = st
	s.ready = true
	local now = st.serverNow or os.time()
	s.timeOffset = now - os.time()
	local res = st.research
	if res and res.stage == "review" then
		s.researchDeadline = now + (res.readyIn or 0)
	else
		s.researchDeadline = nil
	end
	if st.campus and st.campus.owned then
		s.cycleDeadline = now + (st.campus.nextCycleIn or 0)
		s.promoDeadline = now + (st.campus.promoReadyIn or 0)
	else
		s.cycleDeadline = nil
		s.promoDeadline = nil
	end
	Hud.refresh()
	if s.panelOpen then
		Panel.render(false)
	else
		s.lastSig = nil
	end
	maybeShowWelcome()
end

StateChanged.OnClientEvent:Connect(onState)

Notify.OnClientEvent:Connect(function(msg, kind)
	toast(msg, kind)
end)

OpenPanelRemote.OnClientEvent:Connect(function(tabId)
	if type(tabId) ~= "string" then
		return
	end
	if Ctx.s.welcomeVisible then
		hideWelcome(true)
	end
	Panel.open(tabId)
end)

OpenActivity.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	local s = Ctx.s
	if s.welcomeVisible then
		hideWelcome(true)
	end
	if s.panelOpen then
		Panel.close()
	end
	local kind = payload.kind
	local data = payload.data or {}
	if kind == "teaching" then
		if type(data.teaching) ~= "table" then
			return
		end
		s.activity = {
			kind = "teaching",
			phase = "question",
			q = data.teaching,
			timePer = data.timePerQuestion or Config.TEACHING.timePerQuestion,
			qStart = os.clock(),
			feedback = nil,
			summary = nil,
			lock = false,
			autoSent = false,
		}
	elseif kind == "consult" or kind == "meeting" then
		if type(data.scenario) ~= "table" then
			return
		end
		s.activity = {
			kind = kind,
			phase = "question",
			scenario = data.scenario,
			lock = false,
		}
	else
		return
	end
	renderActivity()
end)

-- Pull the initial snapshot (with retries until the first push arrives).
task.spawn(function()
	for _ = 1, 30 do
		if Ctx.s.ready then
			break
		end
		act("get_state")
		if Ctx.s.ready then
			break
		end
		task.wait(0.5)
	end
end)

-- ---------------------------------------------------------------------------
-- Live ticker: cycle countdown, promo cooldown, research review timer, quiz timer
-- ---------------------------------------------------------------------------
local function signedMoneyShort(n)
	if n >= 0 then
		return "+" .. Util.formatMoney(n)
	end
	return "-" .. Util.formatMoney(-n)
end

task.spawn(function()
	while true do
		task.wait(0.2)
		local s = Ctx.s
		local live = s.live
		local st = s.state
		if st then
			local now = Ctx.serverNow()

			if live.cycleLabel and live.cycleLabel.Parent and s.cycleDeadline then
				local rem = math.max(0, math.ceil(s.cycleDeadline - now))
				live.cycleLabel.Text = "⏳ Siklus #" .. tostring(st.campus.cycleCount + 1) .. " dalam " .. tostring(rem) .. " dtk  •  Laba " .. signedMoneyShort(st.campus.math.net)
			end

			if live.promoBtn and live.promoBtn.Parent then
				local rem = if s.promoDeadline then math.max(0, math.ceil(s.promoDeadline - now)) else 0
				local cost = Config.CAMPUS.promoCost
				local m = st.campus.math
				local full = st.campus.students >= m.capacity
				if rem > 0 then
					live.promoBtn.Text = "⏳ Promosi siap dalam " .. tostring(rem) .. " dtk"
					Theme.setEnabled(live.promoBtn, false)
					live.promoBtn.BackgroundColor3 = C.card2
					live.promoBtn.TextColor3 = C.muted
				else
					local can = st.money >= cost and not full
					if full then
						live.promoBtn.Text = "Kampus penuh — tambah daya tampung"
					elseif can then
						live.promoBtn.Text = "📣 Promosi Sekarang — " .. Util.formatMoney(cost)
					else
						live.promoBtn.Text = "🔒 Butuh " .. Util.formatMoney(cost)
					end
					Theme.setEnabled(live.promoBtn, can)
					live.promoBtn.BackgroundColor3 = if can then C.teal else C.card2
					live.promoBtn.TextColor3 = if can then C.bg else C.muted
				end
			end

			if live.researchBtn and live.researchBtn.Parent then
				local rem = if s.researchDeadline then math.max(0, math.ceil(s.researchDeadline - now)) else 0
				local stroke = live.researchBtn:FindFirstChildOfClass("UIStroke")
				if rem > 0 then
					live.researchBtn.Text = "⏳ Naskah sedang direview... " .. tostring(rem) .. " dtk"
					live.researchBtn.BackgroundColor3 = C.card2
					live.researchBtn.TextColor3 = C.muted
					if stroke then
						stroke.Color = C.stroke
					end
				else
					live.researchBtn.Text = "📤 Terbitkan di Jurnal Sekarang!"
					live.researchBtn.BackgroundColor3 = C.gold
					live.researchBtn.TextColor3 = C.bg
					if stroke then
						stroke.Color = C.gold
					end
				end
			end

			local actv = s.activity
			if actv and actv.kind == "teaching" and actv.phase == "question" and live.activityBar and live.activityBar.Parent then
				local total = actv.timePer or 14
				local elapsed = os.clock() - (actv.qStart or os.clock())
				local ratio = math.clamp(1 - elapsed / total, 0, 1)
				live.activityBar.Size = UDim2.new(ratio, 0, 1, 0)
				local col = if ratio > 0.5 then C.teal elseif ratio > 0.25 then C.gold else C.coral
				live.activityBar.BackgroundColor3 = col
				if live.activityTimer and live.activityTimer.Parent then
					local left = math.max(0, math.ceil(total - elapsed))
					live.activityTimer.Text = "⏱️ " .. tostring(left) .. "s"
					live.activityTimer.TextColor3 = if left <= 3 then C.coral else C.muted
				end
				if ratio <= 0 and not actv.autoSent and not actv.lock then
					actv.autoSent = true
					submitTeach(nil)
				end
			end
		end
	end
end)

-- ---------------------------------------------------------------------------
-- Responsive layout
-- ---------------------------------------------------------------------------
local function applyLayout()
	local vp = Ctx.viewport()
	if vp.X <= 0 or vp.Y <= 0 then
		return
	end
	Hud.layout()
	Panel.layout()
	if Ctx.s.activity then
		renderActivity()
	end
	if Ctx.s.welcomeVisible then
		Modals.renderWelcome()
	end
end

local resizeQueued = false
local function scheduleLayout()
	if resizeQueued then
		return
	end
	resizeQueued = true
	task.defer(function()
		resizeQueued = false
		applyLayout()
	end)
end

Ctx.ui.hudLayer:GetPropertyChangedSignal("AbsoluteSize"):Connect(scheduleLayout)
local cam = workspace.CurrentCamera
if cam then
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(scheduleLayout)
end

task.spawn(function()
	local layer = Ctx.ui.hudLayer
	local tries = 0
	while layer and layer.AbsoluteSize.X <= 0 and tries < 120 do
		task.wait(0.05)
		tries += 1
	end
	applyLayout()
end)

print("[DosenSimulator] Client boot OK")
