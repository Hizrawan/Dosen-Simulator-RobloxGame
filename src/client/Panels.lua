--!strict
-- Panel tab builders: Karier, Riset, Misi, Toko, Panduan + dispatcher.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local Ctx = require(script.Parent.Ctx)
local CampusTab = require(script.Parent.CampusTab)
local C = Theme.C

local fmtMoney = Widgets.money
local fmtNum = Widgets.num

local Panels = {}

-- ---------------------------------------------------------------------------
-- Karier
-- ---------------------------------------------------------------------------
local function careerTab(content: Instance, innerW: number)
	local state = Ctx.s.state
	local compact = Ctx.s.compact
	local cb = Ctx.cb
	local cw = innerW - 28

	local _, add = Widgets.makeCard(content, "🎖️ Jenjang Karier", "Kumpulkan level dan reputasi untuk naik pangkat akademik.")
	for i, rank in ipairs(Config.RANKS) do
		local cur = i == state.rank.index
		local done = i < state.rank.index
		local row = Theme.frame({
			BackgroundColor3 = if cur then C.card3 else if done then C.rowDone else C.card2,
			BackgroundTransparency = if cur then 0 else 0.4,
			Corner = 10,
			Size = UDim2.new(1, 0, 0, 38),
			StrokeColor = if cur then C.gold else if done then C.green else C.stroke,
			StrokeTransparency = if cur then 0 else 0.6,
			StrokeThickness = if cur then 2 else 1,
		})
		Theme.label({
			Parent = row,
			Text = tostring(i) .. ".  " .. rank.icon .. " " .. rank.name,
			Size = UDim2.new(1, -140, 1, 0),
			Position = UDim2.new(0, 12, 0, 0),
			Font = if cur or done then Enum.Font.GothamBold else Enum.Font.GothamMedium,
			TextSize = 13,
			TextColor3 = if cur then C.gold else if done then C.green else C.muted,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		Theme.label({
			Parent = row,
			Text = if cur then "⭐ Saat ini" elseif done then "✅ Tercapai" else "Lv " .. tostring(rank.minLevel) .. " • Rep " .. tostring(rank.minRep),
			Size = UDim2.fromOffset(128, 38),
			Position = UDim2.new(1, -10, 0, 0),
			AnchorPoint = Vector2.new(1, 0),
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			TextColor3 = if cur then C.gold elseif done then C.green else C.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		add(row)
	end
	local nxt = state.rank.next
	if nxt then
		local lvOk = state.level >= nxt.minLevel
		local repOk = state.rep >= nxt.minRep
		add(Theme.label({
			Text = "Menuju " .. nxt.icon .. " " .. nxt.name .. ":  Level " .. tostring(state.level) .. "/" .. tostring(nxt.minLevel) .. (if lvOk then " ✅" else " ⬜") .. "   •   Reputasi " .. tostring(state.rep) .. "/" .. tostring(nxt.minRep) .. (if repOk then " ✅" else " ⬜"),
			TextSize = 12,
			TextColor3 = C.gold,
			Font = Enum.Font.GothamBold,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}))
	else
		add(Theme.label({
			Text = "🏆 Kamu sudah mencapai pangkat tertinggi: Guru Besar!",
			TextSize = 13,
			TextColor3 = C.gold,
			Font = Enum.Font.GothamBold,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}))
	end

	-- Stats
	local _, addStats = Widgets.makeCard(content, "📊 Statistik Dosen", nil, { gap = 3 })
	local st = state.stats
	local accuracy = if st.totalAnswers > 0 then math.floor(st.correctAnswers / st.totalAnswers * 100 + 0.5) else 0
	Widgets.kvRow(addStats, "🎓 Sesi mengajar", tostring(st.teachingSessions), C.text)
	Widgets.kvRow(addStats, "💬 Konsultasi mahasiswa", tostring(st.consultations), C.text)
	Widgets.kvRow(addStats, "🏢 Rapat koordinasi", tostring(st.meetings), C.text)
	Widgets.kvRow(addStats, "🔬 Publikasi ilmiah", tostring(st.publications), C.text)
	Widgets.kvRow(addStats, "✅ Jawaban kelas benar", tostring(st.correctAnswers) .. "/" .. tostring(st.totalAnswers) .. " (" .. tostring(accuracy) .. "%)", C.teal)
	Widgets.kvRow(addStats, "📖 Kunjungan perpustakaan", tostring(st.libraryVisits), C.text)
	Widgets.kvRow(addStats, "💰 Total pendapatan", fmtMoney(st.totalEarned), C.gold)

	-- Skills
	local _, addSkills = Widgets.makeCard(content, "🧠 Skill Dosen", "Poin Skill: " .. tostring(state.skillPoints) .. " — dapatkan poin baru setiap naik level.")
	for _, skillId in ipairs(Config.SKILL_ORDER) do
		local sk = Config.SKILLS[skillId]
		local lvl = state.skills[skillId] or 1
		local maxed = lvl >= Config.SKILL_MAX
		local row = Theme.frame({
			BackgroundColor3 = C.card2,
			BackgroundTransparency = 0.3,
			Corner = 12,
			Size = UDim2.new(1, 0, 0, if compact then 64 else 68),
			StrokeTransparency = 0.55,
		})
		Theme.label({
			Parent = row,
			Text = sk.icon .. " " .. sk.name .. "  •  Lv " .. tostring(lvl) .. "/" .. tostring(Config.SKILL_MAX),
			Size = UDim2.new(1, -140, 0, 20),
			Position = UDim2.new(0, 12, 0, 7),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = if maxed then C.gold else C.text,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		Theme.label({
			Parent = row,
			Text = sk.desc,
			Size = UDim2.new(1, -138, 0, 32),
			Position = UDim2.new(0, 12, 0, 28),
			TextSize = 11,
			TextColor3 = C.muted,
			TextWrapped = true,
		})
		local can = (not maxed) and state.skillPoints >= 1
		local btnText = if maxed then "✨ Maksimal" elseif state.skillPoints >= 1 then "⬆️ Upgrade" else "Butuh Poin"
		local btn = Theme.button({
			Parent = row,
			Text = btnText,
			Size = UDim2.fromOffset(116, 36),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = if can then C.gold else C.card,
			TextColor3 = if can then C.bg else C.muted,
			TextSize = 12,
			Corner = 9,
			StrokeColor = if can then C.gold else C.stroke,
		})
		Theme.setEnabled(btn, can)
		Theme.onClick(btn, function()
			local resp = cb.act("upgrade_skill", { skill = skillId })
			cb.toast(resp.msg, if resp.ok then "good" else "warn")
			if resp.ok then
				cb.rerender()
			end
		end)
		addSkills(row)
	end
end

-- ---------------------------------------------------------------------------
-- Riset
-- ---------------------------------------------------------------------------
local function risetTab(content: Instance, innerW: number)
	local state = Ctx.s.state
	local compact = Ctx.s.compact
	local cb = Ctx.cb
	local live = Ctx.s.live
	local res = state.research

	if res.stage == "idle" then
		local _, addIntro = Widgets.makeCard(content, "🔬 Riset & Publikasi", "Pilih topik riset, kumpulkan data, analisis, tulis naskah, lalu terbitkan. Publikasi memberi uang, XP, reputasi, dan Poin Riset besar!")
		addIntro(Theme.label({
			Text = "⚡ Energi kamu: " .. tostring(state.energy) .. "/" .. tostring(state.maxEnergy) .. " • Level kamu: " .. tostring(state.level),
			TextSize = 12,
			TextColor3 = C.muted,
			Size = UDim2.new(1, 0, 0, 18),
		}))

		local mult = 1 + 0.08 * (state.skills.research - 1)
		for _, topic in ipairs(Config.RESEARCH_TOPICS) do
			local locked = state.level < topic.levelReq
			local card, add = Widgets.makeCard(content, topic.icon .. " " .. topic.name, "Bidang " .. topic.field .. " • " .. topic.desc, {
				bg = C.card2,
				transparency = 0.2,
				titleSize = 16,
				titleColor = if locked then C.muted else C.text,
				gap = 6,
			})
			add(Theme.label({
				Text = "Hadiah: 💰 " .. fmtMoney(math.floor(topic.reward.money * mult + 0.5)) .. "  •  ✨ " .. tostring(topic.reward.xp) .. " XP  •  ⭐ +" .. tostring(topic.reward.rep) .. " Rep  •  🔬 +" .. tostring(topic.reward.rp) .. " RP",
				TextSize = 12,
				Font = Enum.Font.GothamBold,
				TextColor3 = C.gold,
				TextWrapped = true,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
			}))
			add(Theme.label({
				Text = "Tahapan: " .. tostring(topic.dataSteps) .. "× data (⚡" .. tostring(topic.stepEnergy) .. "/klik) → analisis (⚡" .. tostring(Config.RESEARCH.analysisEnergy) .. ") → tulis (⚡" .. tostring(Config.RESEARCH.writeEnergy) .. ") → review " .. tostring(Config.RESEARCH.reviewSeconds) .. " dtk. Syarat: Level " .. tostring(topic.levelReq) .. ".",
				TextSize = 11,
				TextColor3 = C.muted,
				TextWrapped = true,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
			}))
			local btn = add(Theme.button({
				Text = if locked then "🔒 Butuh Level " .. tostring(topic.levelReq) else "▶️ Mulai Riset",
				Size = UDim2.new(1, 0, 0, 40),
				BackgroundColor3 = if locked then C.card else C.teal,
				TextColor3 = if locked then C.muted else C.bg,
				Font = Enum.Font.FredokaOne,
				TextSize = 15,
				StrokeColor = if locked then C.stroke else C.teal,
			}))
			Theme.setEnabled(btn, not locked)
			Theme.onClick(btn, function()
				local resp = cb.act("research_start", { topic = topic.id })
				cb.toast(resp.msg, if resp.ok then "good" else "warn")
				if resp.ok then
					cb.rerender()
				end
			end)
		end
		return
	end

	local topic = nil
	for _, t in ipairs(Config.RESEARCH_TOPICS) do
		if t.id == res.topic then
			topic = t
		end
	end
	if not topic then
		return
	end

	local card, add = Widgets.makeCard(content, topic.icon .. " " .. topic.name, "Bidang " .. topic.field .. " • " .. topic.desc, { gap = 10 })
	-- Stepper
	local stages = {
		{ key = "data", icon = "📊", label = "Data" },
		{ key = "analysis", icon = "🔎", label = "Analisis" },
		{ key = "write", icon = "✍️", label = "Tulis" },
		{ key = "review", icon = "📤", label = "Review" },
	}
	local cur = 1
	if res.stage == "analysis" then
		cur = 2
	elseif res.stage == "write" then
		cur = 3
	elseif res.stage == "review" or res.stage == "ready" then
		cur = 4
	end
	local cw = innerW - 28
	local gap = 6
	local stepW = math.floor((cw - gap * 3) / 4)
	local stepFrame = add(Theme.frame({
		BackgroundTransparency = 1,
		NoStroke = true,
		Corner = 0,
		Size = UDim2.new(1, 0, 0, 52),
	}))
	for i, stg in ipairs(stages) do
		local active = i == cur
		local done = i < cur
		local cell = Theme.frame({
			Parent = stepFrame,
			BackgroundColor3 = if active then C.gold else if done then C.rowDone else C.card2,
			BackgroundTransparency = if active then 0 else 0.25,
			Corner = 10,
			Size = UDim2.fromOffset(stepW, 52),
			Position = UDim2.fromOffset((i - 1) * (stepW + gap), 0),
			StrokeColor = if active then C.gold else if done then C.green else C.stroke,
			StrokeTransparency = if active then 0 else 0.5,
			StrokeThickness = if active then 2 else 1,
		})
		Theme.label({
			Parent = cell,
			Text = if done then "✅" else stg.icon,
			Size = UDim2.new(1, 0, 0, 24),
			Position = UDim2.new(0, 0, 0, 5),
			TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Theme.label({
			Parent = cell,
			Text = stg.label,
			Size = UDim2.new(1, 0, 0, 16),
			Position = UDim2.new(0, 0, 1, -20),
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			TextColor3 = if active then C.bg else if done then C.green else C.muted,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end

	-- Progress
	local progressText = ""
	local progressRatio = 0
	if res.stage == "data" then
		progressText = "Data terkumpul: " .. tostring(res.step) .. "/" .. tostring(res.steps)
		progressRatio = res.step / math.max(1, res.steps)
	elseif res.stage == "analysis" then
		progressText = "Data lengkap! Saatnya menganalisis temuan."
		progressRatio = 1
	elseif res.stage == "write" then
		progressText = "Analisis selesai! Saatnya menulis naskah."
		progressRatio = 1
	elseif res.stage == "review" or res.stage == "ready" then
		progressText = "Naskah dikirim ke jurnal. Menunggu hasil review..."
		progressRatio = 1
	end
	add(Theme.label({
		Text = progressText,
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.text,
		Size = UDim2.new(1, 0, 0, 18),
	}))
	local barBg, barFill = Theme.bar(add(Theme.frame({
		BackgroundTransparency = 1,
		NoStroke = true,
		Corner = 0,
		Size = UDim2.new(1, 0, 0, 10),
	})), nil, 10, C.teal)
	barBg.Size = UDim2.new(1, 0, 1, 0)
	barFill.Size = UDim2.new(math.clamp(progressRatio, 0, 1), 0, 1, 0)

	-- Action button
	local btnText = ""
	local can = false
	if res.stage == "data" then
		can = state.energy >= topic.stepEnergy
		btnText = "📊 Kumpulkan Data (" .. tostring(res.step) .. "/" .. tostring(res.steps) .. ") — ⚡" .. tostring(topic.stepEnergy)
	elseif res.stage == "analysis" then
		can = state.energy >= Config.RESEARCH.analysisEnergy
		btnText = "🔎 Analisis Data — ⚡" .. tostring(Config.RESEARCH.analysisEnergy)
	elseif res.stage == "write" then
		can = state.energy >= Config.RESEARCH.writeEnergy
		btnText = "✍️ Tulis Naskah — ⚡" .. tostring(Config.RESEARCH.writeEnergy)
	elseif res.stage == "review" then
		can = false
		btnText = "⏳ Sedang Ditinjau..."
	else
		can = true
		btnText = "📤 Terbitkan di Jurnal Sekarang!"
	end
	local btn = add(Theme.button({
		Text = btnText,
		Size = UDim2.new(1, 0, 0, if compact then 44 else 50),
		BackgroundColor3 = if can then C.gold else C.card2,
		TextColor3 = if can then C.bg else C.muted,
		Font = Enum.Font.FredokaOne,
		TextSize = 15,
		StrokeColor = if can then C.gold else C.stroke,
	}))
	if res.stage == "review" then
		live.researchBtn = btn
	else
		Theme.setEnabled(btn, can)
	end
	Theme.onClick(btn, function()
		local resp = cb.act("research_step")
		if resp.ok then
			if resp.event == "research_claimed" then
				local r = resp.extra.rewards
				cb.toast("📚 " .. resp.extra.result .. "! Hadiah: " .. Widgets.rewardText(r), "gold")
			end
			cb.rerender()
		else
			cb.toast(resp.msg or "Belum bisa sekarang.", "warn")
			cb.rerender()
		end
	end)

	add(Theme.label({
		Text = "⚡ Energi kamu: " .. tostring(state.energy) .. "/" .. tostring(state.maxEnergy) .. (if not can and (res.stage ~= "review" and res.stage ~= "ready") then " — energi tidak cukup, isi di Kantin atau istirahat dulu!" elseif res.stage == "review" then " — tunggu sampai review selesai." else ""),
		TextSize = 12,
		TextColor3 = if not can and (res.stage ~= "review" and res.stage ~= "ready") then C.coral else C.muted,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}))

	local abandon = add(Theme.button({
		Text = "Batalkan Riset",
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = C.card,
		TextColor3 = C.coral,
		TextSize = 12,
		StrokeColor = C.stroke,
		StrokeTransparency = 0.4,
	}))
	Theme.onClick(abandon, function()
		cb.confirm("Batalkan riset?", "Progres riset \"" .. topic.name .. "\" akan hilang dan energi yang sudah dipakai tidak kembali.", "Ya, Batalkan", function()
			local resp = cb.act("research_abandon")
			cb.toast(resp.msg, "info")
			cb.rerender()
		end)
	end)
end

-- ---------------------------------------------------------------------------
-- Misi
-- ---------------------------------------------------------------------------
local function misiTab(content: Instance, innerW: number)
	local state = Ctx.s.state
	local compact = Ctx.s.compact
	local cb = Ctx.cb
	local cw = innerW - 28
	local q = state.quest

	local doneCount = math.min(q.index - 1, q.total)
	local intro, addIntro = Widgets.makeCard(content, "📜 Misi Akademik  •  " .. tostring(doneCount) .. "/" .. tostring(q.total) .. " selesai", "Selesaikan misi secara berurutan. Hadiah uang, XP, reputasi, dan Poin Riset langsung masuk setelah diklaim.")
	if q.allDone then
		addIntro(Theme.label({
			Text = "🎉 Semua misi telah selesai! Kamu resmi menjadi legenda Kampus Nusantara.",
			TextSize = 14,
			Font = Enum.Font.GothamBold,
			TextColor3 = C.gold,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}))
	end

	for i, quest in ipairs(Config.QUESTS) do
		local done = i < q.index
		local current = (not q.allDone) and i == q.index
		if current then
			local row = Theme.frame({
				BackgroundColor3 = C.card2,
				BackgroundTransparency = 0.1,
				Corner = 14,
				Size = UDim2.new(1, 0, 0, 190),
				StrokeColor = C.gold,
				StrokeTransparency = 0.25,
				StrokeThickness = 2,
			})
			Theme.label({
				Parent = row,
				Text = "▶️ Misi " .. tostring(i) .. ": " .. quest.title,
				Size = UDim2.new(1, -24, 0, 22),
				Position = UDim2.new(0, 12, 0, 10),
				Font = Enum.Font.FredokaOne,
				TextSize = 16,
				TextColor3 = C.gold,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Theme.label({
				Parent = row,
				Text = quest.desc,
				Size = UDim2.new(1, -24, 0, 18),
				Position = UDim2.new(0, 12, 0, 34),
				TextSize = 13,
				TextColor3 = C.text,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Theme.label({
				Parent = row,
				Text = "💡 " .. quest.hint,
				Size = UDim2.new(1, -24, 0, 30),
				Position = UDim2.new(0, 12, 0, 56),
				TextSize = 11,
				TextColor3 = C.muted,
				TextWrapped = true,
				TextYAlignment = Enum.TextYAlignment.Top,
			})
			Theme.label({
				Parent = row,
				Text = "Hadiah: " .. Widgets.rewardText(quest.reward),
				Size = UDim2.new(1, -110, 0, 18),
				Position = UDim2.new(0, 12, 0, 92),
				TextSize = 12,
				Font = Enum.Font.GothamBold,
				TextColor3 = C.gold,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Theme.label({
				Parent = row,
				Text = tostring(q.progress) .. "/" .. tostring(q.target),
				Size = UDim2.fromOffset(90, 18),
				Position = UDim2.new(1, -12, 0, 92),
				AnchorPoint = Vector2.new(1, 0),
				TextSize = 12,
				Font = Enum.Font.GothamBold,
				TextColor3 = if q.ready then C.green else C.teal,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			local barBg, barFill = Theme.bar(row, nil, 10, if q.ready then C.green else C.teal)
			barBg.Position = UDim2.new(0, 12, 0, 118)
			barBg.Size = UDim2.new(1, -24, 0, 10)
			barFill.Size = UDim2.new(math.clamp(q.progress / math.max(1, q.target), 0, 1), 0, 1, 0)
			local btn = Theme.button({
				Parent = row,
				Text = if q.ready then "🎁 Klaim Hadiah Misi!" else "⏳ Selesaikan misi ini dulu...",
				Size = UDim2.new(1, -24, 0, 42),
				Position = UDim2.new(0, 12, 0, 138),
				BackgroundColor3 = if q.ready then C.gold else C.card,
				TextColor3 = if q.ready then C.bg else C.muted,
				Font = Enum.Font.FredokaOne,
				TextSize = 15,
				StrokeColor = if q.ready then C.gold else C.stroke,
			})
			Theme.setEnabled(btn, q.ready == true)
			Theme.onClick(btn, function()
				local resp = cb.act("quest_claim")
				cb.toast(resp.msg, if resp.ok then "gold" else "warn")
				if resp.ok then
					cb.rerender()
				end
			end)
			addIntro(row)
		else
			local row = Theme.frame({
				BackgroundColor3 = if done then C.rowDone else C.card,
				BackgroundTransparency = if done then 0.35 else 0.45,
				Corner = 10,
				Size = UDim2.new(1, 0, 0, 36),
				StrokeColor = if done then C.green else C.stroke,
				StrokeTransparency = 0.6,
			})
			Theme.label({
				Parent = row,
				Text = (if done then "✅ " else "🔒 ") .. tostring(i) .. ". " .. quest.title,
				Size = UDim2.new(1, -150, 1, 0),
				Position = UDim2.new(0, 12, 0, 0),
				Font = if done then Enum.Font.GothamBold else Enum.Font.GothamMedium,
				TextSize = 13,
				TextColor3 = if done then C.green else C.muted,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Theme.label({
				Parent = row,
				Text = if done then "Selesai" else "Terkunci",
				Size = UDim2.fromOffset(70, 36),
				Position = UDim2.new(1, -10, 0, 0),
				AnchorPoint = Vector2.new(1, 0),
				TextSize = 11,
				Font = Enum.Font.GothamBold,
				TextColor3 = if done then C.green else C.muted,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextYAlignment = Enum.TextYAlignment.Center,
			})
			addIntro(row)
		end
	end
end

-- ---------------------------------------------------------------------------
-- Toko
-- ---------------------------------------------------------------------------
local function tokoTab(content: Instance, innerW: number)
	local state = Ctx.s.state
	local compact = Ctx.s.compact
	local cb = Ctx.cb
	local cw = innerW - 28

	local _, addHead = Widgets.makeCard(content, "🍜 Kantin Nusantara", "Energi pulih otomatis +1 setiap 5 detik. Makanan di sini memulihkan energi lebih cepat!")
	addHead(Theme.label({
		Text = "💰 Uang: " .. fmtMoney(state.money) .. "     ⚡ Energi: " .. tostring(state.energy) .. "/" .. tostring(state.maxEnergy),
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.gold,
		Size = UDim2.new(1, 0, 0, 18),
	}))
	local barBg, barFill = Theme.bar(addHead(Theme.frame({
		BackgroundTransparency = 1,
		NoStroke = true,
		Corner = 0,
		Size = UDim2.new(1, 0, 0, 10),
	})), nil, 10, C.teal)
	barBg.Size = UDim2.new(1, 0, 1, 0)
	barFill.Size = UDim2.new(math.clamp(state.energy / state.maxEnergy, 0, 1), 0, 1, 0)

	for _, itemId in ipairs(Config.SHOP_ORDER) do
		local cfg = Config.SHOP[itemId]
		local energyFull = state.energy >= state.maxEnergy
		local can = (not energyFull) and state.money >= cfg.price
		local card = Theme.frame({
			BackgroundColor3 = C.card,
			BackgroundTransparency = 0.05,
			Corner = 14,
			Size = UDim2.new(1, 0, 0, 88),
			StrokeTransparency = 0.35,
		})
		Theme.label({
			Parent = card,
			Text = cfg.icon,
			Size = UDim2.fromOffset(44, 48),
			Position = UDim2.fromOffset(10, 12),
			TextSize = 32,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		Theme.label({
			Parent = card,
			Text = cfg.name,
			Size = UDim2.new(1, -192, 0, 20),
			Position = UDim2.fromOffset(62, 9),
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextColor3 = C.text,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		Theme.label({
			Parent = card,
			Text = cfg.desc,
			Size = UDim2.new(1, -190, 0, 30),
			Position = UDim2.fromOffset(62, 29),
			TextSize = 11,
			TextColor3 = C.muted,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		Theme.label({
			Parent = card,
			Text = "⚡ +" .. tostring(cfg.energy) .. " Energi",
			Size = UDim2.new(1, -190, 0, 18),
			Position = UDim2.fromOffset(62, 58),
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = C.teal,
		})
		local btnText
		if energyFull then
			btnText = "Energi Penuh"
		elseif state.money < cfg.price then
			btnText = "🔒 " .. fmtMoney(cfg.price)
		else
			btnText = "Beli — " .. fmtMoney(cfg.price)
		end
		local btn = Theme.button({
			Parent = card,
			Text = btnText,
			Size = UDim2.fromOffset(116, 42),
			Position = UDim2.new(1, -12, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = if can then C.gold else C.card2,
			TextColor3 = if can then C.bg else C.muted,
			TextSize = 13,
			Corner = 10,
			StrokeColor = if can then C.gold else C.stroke,
		})
		Theme.setEnabled(btn, can)
		Theme.onClick(btn, function()
			local resp = cb.act("buy_item", { item = itemId })
			cb.toast(resp.msg, if resp.ok then "good" else "warn")
			if resp.ok then
				cb.rerender()
			end
		end)
		addHead(card)
	end
	addHead(Theme.label({
		Text = "💡 Kamu juga bisa membeli makanan langsung dari Kantin Nusantara di kampus utama (tekan prompt di konter).",
		TextSize = 11,
		TextColor3 = C.muted,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}))
end

-- ---------------------------------------------------------------------------
-- Panduan
-- ---------------------------------------------------------------------------
local function panduanTab(content: Instance)
	Widgets.infoCard(
		content,
		"🎮 Kontrol Bermain",
		"💻 PC: WASD untuk bergerak, Spasi untuk lompat, dan tombol E saat mendekati objek atau orang untuk berinteraksi.\n📱 HP: joystick kiri untuk bergerak, tombol kanan untuk lompat, dan tombol interaksi akan muncul saat kamu dekat dengan objek.\n🖱️ Semua menu bisa dibuka lewat tombol bulat di kanan atas atau tombol ❔ di kanan bawah."
	)
	Widgets.infoCard(
		content,
		"🗺️ Lokasi Penting di Kampus Utama",
		"🎓 Ruang Kelas A (barat laut) — mengajar mahasiswa dengan kuis interaktif.\n💬 Kantor Dosen (tengah utara) — konsultasi mahasiswa.\n🔬 Lab Riset (timur laut) — memulai dan menyelesaikan penelitian.\n📚 Perpustakaan (timur) — membaca referensi: +XP dan +Poin Riset.\n🍜 Kantin Nusantara (barat daya) — membeli makanan & minuman untuk energi.\n🏢 Ruang Rapat (tenggara) — mengikuti rapat koordinasi.\n🌀 Portal Kampus (kiri area spawn) — menuju lahan kampus pribadimu.\n👩‍🏫 Bu Rina (dekat spawn) — tanya panduan kapan saja.\n🏆 Papan Peringkat (kanan area spawn) — lihat 5 dosen terbaik."
	)
	Widgets.infoCard(
		content,
		"🧑‍🏫 Aktivitas Harian & Energi",
		"🎓 Mengajar: ⚡20 → gaji Rp100 + bonus hingga Rp120, XP 40–120, Reputasi 1–3. Jawab 4 pertanyaan dalam 14 detik per soal.\n💬 Konsultasi: ⚡10 → Rp30–55, XP 18–30, Reputasi 1–2.\n🏢 Rapat: ⚡15 → Rp40–65, XP 20–32, Reputasi 1–2.\n📚 Perpustakaan: ⚡10 → +28 XP, +2 Poin Riset.\n🔬 Riset: pakai energi di tiap tahap → hadiah hingga Rp850+, XP, reputasi, dan Poin Riset.\n⚡ Energi pulih otomatis +1 setiap 5 detik, atau beli Kopi Dosen (Rp25), Gorengan (Rp40), dan Nasi Padang (Rp70) di Kantin."
	)
	Widgets.infoCard(
		content,
		"🏗️ Tycoon Kampus",
		"1. Kumpulkan Rp600 lalu beli Lahan Kampus lewat tab Kampus atau Portal Kampus.\n2. Bangun Ruang Kelas pertamamu agar daya tampung terbuka.\n3. Mahasiswa baru datang otomatis setiap siklus 12 detik; pendapatan masuk tiap siklus setelah dipotong biaya operasional.\n4. Rekrut Dosen (kualitas +5) dan Staf Admin (kepuasan +3, kualitas +1).\n5. Upgrade fasilitas hingga Level 3 dan buka program studi untuk menaikkan biaya kuliah, kualitas, dan kapasitas.\n6. Naikkan jenjang kampus: Akademi → Sekolah Tinggi → Institut → Universitas. Setiap jenjang memberi bonus pendapatan dan hadiah besar!"
	)
	Widgets.infoCard(
		content,
		"💡 Tips Cepat",
		"• Selesaikan misi di urutan yang benar — hadiahnya sangat membantu modal kampus.\n• Mengajar dengan jawaban benar semua memberi bonus terbesar. Perhatikan penjelasan tiap jawaban!\n• Kampus dengan banyak fasilitas butuh pendapatan yang cukup untuk menutup biaya operasional. Cek tab Kampus bagian Keuangan.\n• Iklan Promosi Kampus menjaring +6 mahasiswa dan +1 reputasi setiap 20 detik.\n• Ikuti papan peringkat untuk bersaing menjadi dosen terbaik!"
	)
end

function Panels.build(tabId: string, content: Instance, innerW: number)
	if tabId == "kampus" then
		CampusTab.build(content, innerW)
	elseif tabId == "karier" then
		careerTab(content, innerW)
	elseif tabId == "riset" then
		risetTab(content, innerW)
	elseif tabId == "misi" then
		misiTab(content, innerW)
	elseif tabId == "toko" then
		tokoTab(content, innerW)
	elseif tabId == "panduan" then
		panduanTab(content)
	end
end

return Panels
