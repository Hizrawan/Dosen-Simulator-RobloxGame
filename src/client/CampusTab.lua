--!strict
-- "Kampus" tab: buy land, facilities, programs, staff, promotion, tier-up, finance.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local CampusMath = require(ReplicatedStorage.Shared.CampusMath)
local Theme = require(script.Parent.Theme)
local Widgets = require(script.Parent.Widgets)
local Ctx = require(script.Parent.Ctx)
local C = Theme.C

local fmtMoney = Widgets.money
local signedMoney = Widgets.signedMoney

local CampusTab = {}

local function heroCard(content: Instance, innerW: number)
	local state = Ctx.s.state
	local compact = Ctx.s.compact
	local cb = Ctx.cb
	local live = Ctx.s.live
	local d = state.campus
	local m = d.math

	local card, add = Widgets.makeCard(content, nil, nil, { gap = 10 })
	-- Title row
	add(Theme.label({
		Text = m.tierIcon .. " " .. m.tierName .. "  •  " .. string.upper(state.rank.name),
		Font = Enum.Font.FredokaOne,
		TextSize = if compact then 17 else 21,
		TextColor3 = C.gold,
		Size = UDim2.new(1, 0, 0, 28),
	}))
	-- Stat tiles
	local cols = if innerW - 28 >= 560 then 5 elseif innerW - 28 >= 360 then 3 else 2
	local cw = innerW - 28
	local gap = 8
	local cellW = math.floor((cw - (cols - 1) * gap) / cols)
	local cellH = if compact then 58 else 66
	local rows = math.ceil(5 / cols)
	local gridFrame = add(Theme.frame({
		BackgroundTransparency = 1,
		NoStroke = true,
		Corner = 0,
		Size = UDim2.new(1, 0, 0, Widgets.gridHeight(rows, cellH, gap)),
	}))
	Widgets.makeGrid(gridFrame, cellW, cellH, cols, gap)
	local tiles = {
		{ "👥 " .. tostring(m.students) .. "/" .. tostring(m.capacity), "Mahasiswa", C.text },
		{ "✨ " .. tostring(m.quality), "Kualitas", C.teal },
		{ "😊 " .. tostring(m.satisfaction) .. "%", "Kepuasan", if m.satisfaction >= 50 then C.green else C.gold },
		{ "💰 " .. signedMoney(m.net), "Laba/siklus", if m.net >= 0 then C.green else C.coral },
		{ "🏢 " .. tostring(m.buildingsCount) .. "/" .. tostring(Config.PLOT.pads), "Gedung", C.text },
	}
	for i, t in ipairs(tiles) do
		local tile = Theme.frame({
			Parent = gridFrame,
			LayoutOrder = i,
			BackgroundColor3 = C.card2,
			BackgroundTransparency = 0.25,
			Corner = 10,
			StrokeTransparency = 0.5,
		})
		Theme.label({
			Parent = tile,
			Text = t[1],
			Size = UDim2.new(1, -6, 0, if compact then 28 else 34),
			Position = UDim2.new(0, 3, 0, if compact then 5 else 7),
			Font = Enum.Font.FredokaOne,
			TextSize = if compact then 14 else 17,
			TextColor3 = t[3],
			TextXAlignment = Enum.TextXAlignment.Center,
			TextScaled = true,
		})
		Theme.label({
			Parent = tile,
			Text = t[2],
			Size = UDim2.new(1, -6, 0, 14),
			Position = UDim2.new(0, 3, 1, -18),
			TextSize = 10,
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	-- Cycle row
	local cycleRow = add(Theme.frame({
		BackgroundColor3 = C.card2,
		BackgroundTransparency = 0.35,
		Corner = 10,
		Size = UDim2.new(1, 0, 0, 38),
	}))
	local cycleLbl = Theme.label({
		Parent = cycleRow,
		Text = "⏳ Menyiapkan siklus...",
		Size = UDim2.new(0.6, -14, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		TextSize = 12,
		TextColor3 = C.muted,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	live.cycleLabel = cycleLbl
	local visitBtn = Theme.button({
		Parent = cycleRow,
		Text = "🏫 Kunjungi Kampus",
		Size = UDim2.new(0, 142, 0, 28),
		Position = UDim2.new(1, -8, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = C.tealDark,
		TextColor3 = C.white,
		TextSize = 12,
		Corner = 8,
		StrokeColor = C.teal,
		StrokeTransparency = 0.4,
	})
	Theme.onClick(visitBtn, function()
		local resp = cb.act("campus_teleport")
		if resp.ok then
			cb.closePanel()
			cb.toast(resp.msg, "info")
		else
			cb.toast(resp.msg or "Tidak bisa teleport sekarang.", "warn")
		end
	end)
	return card
end

local function tierCard(content: Instance)
	local state = Ctx.s.state
	local cb = Ctx.cb
	local d = state.campus
	local nt = d.nextTier
	if not nt then
		local _, add = Widgets.makeCard(content, "🎓 Universitas Tercapai!", nil)
		add(Theme.label({
			Text = "Kamu sudah mencapai jenjang tertinggi! Terus tambah fasilitas, program studi, dan mahasiswa untuk menjadi kampus terbaik di papan peringkat.",
			TextSize = 12,
			TextColor3 = C.muted,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}))
		return
	end
	local card, add = Widgets.makeCard(content, "⬆️ Naik Jenjang: " .. nt.icon .. " " .. nt.name, nil, { stroke = if nt.eligible then C.gold else C.stroke, strokeTransparency = if nt.eligible then 0.2 else 0.35 })
	for _, req in ipairs(nt.requirements) do
		if req.need > 0 then
			local ok = req.have >= req.need
			add(Theme.label({
				Text = (if ok then "✅ " else "• ") .. req.label .. "  " .. math.min(req.have, req.need) .. "/" .. req.need,
				TextSize = 13,
				TextColor3 = if ok then C.green else C.muted,
				Size = UDim2.new(1, 0, 0, 20),
				Font = if ok then Enum.Font.GothamBold else Enum.Font.GothamMedium,
			}))
		end
	end
	local btn = add(Theme.button({
		Text = if nt.eligible then "🎉 Naikkan Institusi Sekarang!" else "Lengkapi syarat untuk naik jenjang",
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundColor3 = if nt.eligible then C.gold else C.card2,
		TextColor3 = if nt.eligible then C.bg else C.muted,
		Font = Enum.Font.FredokaOne,
		TextSize = 15,
		StrokeColor = if nt.eligible then C.gold else C.stroke,
	}))
	Theme.setEnabled(btn, nt.eligible == true)
	Theme.onClick(btn, function()
		local resp = cb.act("tier_up")
		cb.toast(resp.msg, if resp.ok then "gold" else "warn")
		if resp.ok then
			cb.rerender()
		end
	end)
end

local function facilitiesSection(content: Instance, innerW: number)
	local state = Ctx.s.state
	local compact = Ctx.s.compact
	local cb = Ctx.cb
	local d = state.campus
	local cw = innerW - 28

	local function buildingAt(pad: number)
		for _, b in ipairs(d.buildings) do
			if b.pad == pad then
				return b
			end
		end
		return nil
	end

	if Ctx.s.selectedPad == nil then
		Ctx.s.selectedPad = 1
		for pad = 1, Config.PLOT.pads do
			if not buildingAt(pad) then
				Ctx.s.selectedPad = pad
				break
			end
		end
	end
	local sel = Ctx.s.selectedPad

	local _, add = Widgets.makeCard(content, "🏗️ Lahan Fasilitas (8)", "Pilih lahan untuk membangun fasilitas baru atau meningkatkan yang sudah ada.")
	-- Pad grid
	local gap = 8
	local cols = 4
	local cellW = math.floor((cw - (cols - 1) * gap) / cols)
	local padH = if compact then 76 else 90
	local rows = math.ceil(Config.PLOT.pads / cols)
	local gridFrame = add(Theme.frame({
		BackgroundTransparency = 1,
		NoStroke = true,
		Corner = 0,
		Size = UDim2.new(1, 0, 0, Widgets.gridHeight(rows, padH, gap)),
	}))
	Widgets.makeGrid(gridFrame, cellW, padH, cols, gap)

	for pad = 1, Config.PLOT.pads do
		local b = buildingAt(pad)
		local isSel = sel == pad
		local tile = Theme.button({
			Parent = gridFrame,
			LayoutOrder = pad,
			BackgroundColor3 = if isSel then C.card3 else C.card2,
			BackgroundTransparency = 0.05,
			StrokeColor = if isSel then C.gold else C.stroke,
			StrokeThickness = if isSel then 2.5 else 1,
			StrokeTransparency = if isSel then 0 else 0.45,
			Corner = 12,
			AutoButtonColor = true,
		})
		local cfg = if b then Config.BUILDINGS[b.type] else nil
		Theme.label({
			Parent = tile,
			Text = if cfg then cfg.icon else "➕",
			Size = UDim2.new(1, 0, 0, if compact then 26 else 30),
			Position = UDim2.new(0, 0, 0, if compact then 4 else 7),
			TextSize = if compact then 20 else 24,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Theme.label({
			Parent = tile,
			Text = if cfg then cfg.name else "Lahan Kosong",
			Size = UDim2.new(1, -8, 0, if compact then 30 else 32),
			Position = UDim2.new(0, 4, 0, if compact then 28 else 36),
			Font = Enum.Font.GothamBold,
			TextSize = if compact then 11 else 12,
			TextColor3 = if cfg then C.text else C.muted,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		local infoText = "Lahan " .. tostring(pad) .. " • Kosong"
		if b and cfg then
			local st = Config.buildingStats(b.type, b.level)
			infoText = "Lv " .. tostring(b.level) .. " • +" .. tostring(st.quality) .. " ✨"
		end
		Theme.label({
			Parent = tile,
			Text = infoText,
			Size = UDim2.new(1, -6, 0, 14),
			Position = UDim2.new(0, 3, 1, -17),
			TextSize = 10,
			TextColor3 = if isSel then C.gold else C.muted,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Theme.onClick(tile, function()
			Ctx.s.selectedPad = pad
			cb.rerender()
		end)
	end

	local selBuilding = buildingAt(sel)
	if selBuilding then
		local cfg = Config.BUILDINGS[selBuilding.type]
		local st = Config.buildingStats(selBuilding.type, selBuilding.level)
		local maxed = selBuilding.level >= Config.CAMPUS.maxLevel
		local ucard, uadd = Widgets.makeCard(content, cfg.icon .. " " .. cfg.name .. " — Lahan " .. tostring(sel), "Level " .. tostring(selBuilding.level) .. " / " .. tostring(Config.CAMPUS.maxLevel) .. " • " .. cfg.desc, {
			bg = C.card2,
			transparency = 0.15,
			titleSize = 16,
			titleColor = C.text,
			gap = 6,
		})
		uadd(Theme.label({
			Text = "Kapasitas +" .. tostring(st.capacity) .. "   •   Kualitas +" .. tostring(st.quality) .. "   •   Operasional " .. fmtMoney(st.upkeep) .. "/siklus",
			TextSize = 13,
			Font = Enum.Font.GothamBold,
			TextColor3 = C.teal,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}))
		if not maxed then
			local nextSt = Config.buildingStats(selBuilding.type, selBuilding.level + 1)
			local cost = Config.upgradeCost(selBuilding.type, selBuilding.level)
			uadd(Theme.label({
				Text = "Level berikutnya: Kapasitas +" .. tostring(nextSt.capacity) .. " • Kualitas +" .. tostring(nextSt.quality) .. " • Operasional " .. fmtMoney(nextSt.upkeep) .. "/siklus",
				TextSize = 12,
				TextColor3 = C.muted,
				TextWrapped = true,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
			}))
			local can = state.money >= cost
			local btn = uadd(Theme.button({
				Text = "⬆️ Upgrade ke Level " .. tostring(selBuilding.level + 1) .. " — " .. fmtMoney(cost),
				Size = UDim2.new(1, 0, 0, 44),
				BackgroundColor3 = if can then C.gold else C.card,
				TextColor3 = if can then C.bg else C.muted,
				Font = Enum.Font.FredokaOne,
				TextSize = 15,
				StrokeColor = if can then C.gold else C.stroke,
			}))
			Theme.setEnabled(btn, can)
			Theme.onClick(btn, function()
				local resp = cb.act("upgrade_facility", { pad = sel })
				cb.toast(resp.msg, if resp.ok then "good" else "warn")
				if resp.ok then
					cb.rerender()
				end
			end)
		else
			uadd(Theme.label({
				Text = "✅ Fasilitas ini sudah mencapai level maksimal.",
				TextSize = 13,
				TextColor3 = C.green,
				Size = UDim2.new(1, 0, 0, 20),
			}))
		end
		return
	end

	-- Empty pad: show catalog
	local ccard, cadd = Widgets.makeCard(content, "🏗️ Bangun di Lahan " .. tostring(sel), "Pilih fasilitas yang ingin dibangun. Uangmu: " .. fmtMoney(state.money), {
		bg = C.card2,
		transparency = 0.15,
		titleSize = 16,
		titleColor = C.text,
		gap = 8,
	})
	local catCols = if cw >= 430 then 4 else 2
	local catGap = 8
	local catCellW = math.floor((cw - (catCols - 1) * catGap) / catCols)
	local catCellH = if compact then 112 else 122
	local catRows = math.ceil(#Config.BUILDING_ORDER / catCols)
	local catFrame = cadd(Theme.frame({
		BackgroundTransparency = 1,
		NoStroke = true,
		Corner = 0,
		Size = UDim2.new(1, 0, 0, Widgets.gridHeight(catRows, catCellH, catGap)),
	}))
	Widgets.makeGrid(catFrame, catCellW, catCellH, catCols, catGap)

	for idx, typeId in ipairs(Config.BUILDING_ORDER) do
		local cfg = Config.BUILDINGS[typeId]
		local st = Config.buildingStats(typeId, 1)
		local can = state.money >= cfg.price
		local cell = Theme.button({
			Parent = catFrame,
			LayoutOrder = idx,
			BackgroundColor3 = C.card,
			BackgroundTransparency = 0.05,
			StrokeColor = if can then C.stroke else Color3.fromRGB(52, 62, 80),
			StrokeTransparency = 0.3,
			Corner = 12,
		})
		Theme.label({
			Parent = cell,
			Text = cfg.icon,
			Size = UDim2.new(1, 0, 0, if compact then 24 else 28),
			Position = UDim2.new(0, 0, 0, if compact then 4 else 6),
			TextSize = if compact then 18 else 22,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Theme.label({
			Parent = cell,
			Text = cfg.name,
			Size = UDim2.new(1, -8, 0, if compact then 26 else 28),
			Position = UDim2.new(0, 4, 0, if compact then 26 else 32),
			Font = Enum.Font.GothamBold,
			TextSize = if compact then 10 else 11,
			TextColor3 = C.text,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		local effectParts = {}
		if st.capacity > 0 then
			table.insert(effectParts, "+" .. tostring(st.capacity) .. " kapasitas")
		end
		table.insert(effectParts, "+" .. tostring(st.quality) .. " kualitas")
		Theme.label({
			Parent = cell,
			Text = table.concat(effectParts, "\n"),
			Size = UDim2.new(1, -8, 0, 26),
			Position = UDim2.new(0, 4, 0, if compact then 52 else 60),
			TextSize = 10,
			TextColor3 = C.muted,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Theme.label({
			Parent = cell,
			Text = fmtMoney(cfg.price),
			Size = UDim2.new(1, -8, 0, 18),
			Position = UDim2.new(0, 4, 1, -22),
			Font = Enum.Font.GothamBold,
			TextSize = if compact then 11 else 12,
			TextColor3 = if can then C.gold else C.coral,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		Theme.setEnabled(cell, can)
		Theme.onClick(cell, function()
			local resp = cb.act("build_facility", { pad = sel, type = typeId })
			cb.toast(resp.msg, if resp.ok then "good" else "warn")
			if resp.ok then
				cb.rerender()
			end
		end)
	end
end

local function programsSection(content: Instance, innerW: number)
	local state = Ctx.s.state
	local compact = Ctx.s.compact
	local cb = Ctx.cb
	local d = state.campus
	local cw = innerW - 28
	local _, add = Widgets.makeCard(content, "🎓 Program Studi", "Program studi menaikkan biaya kuliah, kualitas, dan kapasitas mahasiswa.")

	for _, programId in ipairs(Config.PROGRAM_ORDER) do
		local cfg = Config.PROGRAMS[programId]
		local enabled = d.programs[programId] == true
		local hasBuilding = false
		for _, b in ipairs(d.buildings) do
			if b.type == cfg.reqBuilding then
				hasBuilding = true
			end
		end
		local row = Theme.frame({
			BackgroundColor3 = if enabled then C.rowDone else C.card2,
			BackgroundTransparency = if enabled then 0.35 else 0.3,
			Corner = 12,
			Size = UDim2.new(1, 0, 0, if compact then 70 else 76),
			StrokeColor = if enabled then C.green else C.stroke,
			StrokeTransparency = 0.55,
		})
		Theme.label({
			Parent = row,
			Text = cfg.icon .. " " .. cfg.name,
			Size = UDim2.new(1, -140, 0, 20),
			Position = UDim2.new(0, 12, 0, 8),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = if enabled then C.green else C.text,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		Theme.label({
			Parent = row,
			Text = cfg.desc .. " Syarat: " .. Config.BUILDINGS[cfg.reqBuilding].name .. " & Rep " .. tostring(cfg.repReq) .. ".",
			Size = UDim2.new(1, -138, 0, 36),
			Position = UDim2.new(0, 12, 0, 28),
			TextSize = 11,
			TextColor3 = C.muted,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		local btn: TextButton
		if enabled then
			btn = Theme.button({
				Parent = row,
				Text = "✅ Terbuka",
				Size = UDim2.fromOffset(114, 36),
				Position = UDim2.new(1, -10, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = C.greenDark,
				TextColor3 = C.green,
				TextSize = 12,
				Corner = 9,
				StrokeColor = C.green,
				StrokeTransparency = 0.5,
			})
			Theme.setEnabled(btn, false)
		else
			local can = (not enabled) and state.money >= cfg.cost and state.rep >= cfg.repReq and hasBuilding
			btn = Theme.button({
				Parent = row,
				Text = "Buka — " .. fmtMoney(cfg.cost),
				Size = UDim2.fromOffset(114, 36),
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
				local resp = cb.act("add_program", { program = programId })
				cb.toast(resp.msg, if resp.ok then "good" else "warn")
				if resp.ok then
					cb.rerender()
				end
			end)
		end
		add(row)
	end
end

local function staffSection(content: Instance, innerW: number)
	local state = Ctx.s.state
	local compact = Ctx.s.compact
	local cb = Ctx.cb
	local d = state.campus
	local _, add = Widgets.makeCard(content, "🧑‍🏫 Dosen & Staf", "Kualitas dan kepuasan meningkat. Gaji dibayar otomatis tiap siklus.")

	for _, staffType in ipairs(Config.STAFF_ORDER) do
		local cfg = Config.STAFF[staffType]
		local count = d.staff[staffType] or 0
		local row = Theme.frame({
			BackgroundColor3 = C.card2,
			BackgroundTransparency = 0.3,
			Corner = 12,
			Size = UDim2.new(1, 0, 0, if compact then 68 else 74),
			StrokeTransparency = 0.5,
		})
		Theme.label({
			Parent = row,
			Text = cfg.icon .. " " .. cfg.name .. "  (" .. tostring(count) .. "/4)",
			Size = UDim2.new(1, -140, 0, 20),
			Position = UDim2.new(0, 12, 0, 8),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = C.text,
		})
		Theme.label({
			Parent = row,
			Text = cfg.desc .. " Rekrut: " .. fmtMoney(cfg.hireCost) .. ".",
			Size = UDim2.new(1, -138, 0, 34),
			Position = UDim2.new(0, 12, 0, 28),
			TextSize = 11,
			TextColor3 = C.muted,
			TextWrapped = true,
		})
		local maxed = count >= 4
		local can = (not maxed) and state.money >= cfg.hireCost
		local btn = Theme.button({
			Parent = row,
			Text = if maxed then "Maksimal" elseif state.money >= cfg.hireCost then "Rekrut — " .. fmtMoney(cfg.hireCost) else "🔒 " .. fmtMoney(cfg.hireCost),
			Size = UDim2.fromOffset(120, 36),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = if can then C.teal else C.card,
			TextColor3 = if can then C.bg else C.muted,
			TextSize = 12,
			Corner = 9,
			StrokeColor = if can then C.teal else C.stroke,
		})
		Theme.setEnabled(btn, can)
		Theme.onClick(btn, function()
			local resp = cb.act("hire_staff", { staffType = staffType })
			cb.toast(resp.msg, if resp.ok then "good" else "warn")
			if resp.ok then
				cb.rerender()
			end
		end)
		add(row)
	end
end

local function promoSection(content: Instance)
	local state = Ctx.s.state
	local cb = Ctx.cb
	local live = Ctx.s.live
	local d = state.campus
	local m = d.math
	local card, add = Widgets.makeCard(content, "📣 Promosi Kampus", "Jaring mahasiswa baru lebih cepat: +" .. tostring(Config.CAMPUS.promoStudents) .. " mahasiswa, +" .. tostring(Config.CAMPUS.promoRep) .. " reputasi.")
	local btn = add(Theme.button({
		Text = "📣 Promosi Sekarang — " .. fmtMoney(Config.CAMPUS.promoCost),
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundColor3 = C.card2,
		TextColor3 = C.muted,
		Font = Enum.Font.FredokaOne,
		TextSize = 15,
	}))
	live.promoBtn = btn
	Theme.onClick(btn, function()
		local resp = cb.act("promo")
		cb.toast(resp.msg, if resp.ok then "good" else "warn")
		if resp.ok then
			cb.rerender()
		end
	end)
	add(Theme.label({
		Text = "💡 Promosi butuh daya tampung kosong. Bangun atau upgrade fasilitas bila kampus penuh.",
		TextSize = 11,
		TextColor3 = C.muted,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}))
end

local function financeSection(content: Instance)
	local state = Ctx.s.state
	local d = state.campus
	local m = d.math
	local _, add = Widgets.makeCard(content, "💰 Keuangan Kampus", nil, { gap = 4 })
	Widgets.kvRow(add, "Pendapatan per siklus", signedMoney(m.revenue), C.text)
	Widgets.kvRow(add, "Biaya operasional", "-" .. fmtMoney(m.upkeep), if m.upkeep > 0 then C.coral else C.muted)
	Widgets.kvRow(add, "Laba bersih per siklus", signedMoney(m.net), if m.net >= 0 then C.green else C.coral)
	Widgets.kvRow(add, "Biaya kuliah per mahasiswa", fmtMoney(m.tuition) .. "/siklus", C.text)
	Widgets.kvRow(add, "Mahasiswa baru per siklus", "+" .. tostring(m.enrollBatch), C.teal)
	Widgets.kvRow(add, "Total pendapatan seumur hidup", fmtMoney(d.lifetimeIncome), C.gold)
	Widgets.kvRow(add, "Bonus leadership & jenjang", "+" .. tostring(math.floor((m.leadershipBonus + m.tierBonus) * 100 + 0.5)) .. "%", C.muted)
end

function CampusTab.build(content: Instance, innerW: number)
	local state = Ctx.s.state
	local d = state.campus
	if not d.owned then
		-- Landing hero before buying land
		local card, add = Widgets.makeCard(content, nil, nil, { gap = 12 })
		add(Theme.label({
			Text = "🏗️ Bangun Kampus Impianmu",
			Font = Enum.Font.FredokaOne,
			TextSize = if Ctx.s.compact then 20 else 25,
			TextColor3 = C.gold,
			Size = UDim2.new(1, 0, 0, 32),
		}))
		add(Theme.label({
			Text = "Dosen hebat tidak berhenti di ruang kelas. Beli lahan pribadi, bangun fasilitas, rekrut staf, dan ubah akademi kecilmu menjadi Universitas kebanggaan Nusantara!",
			TextSize = 14,
			TextColor3 = C.text,
			TextWrapped = true,
			LineHeight = 1.1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}))
		add(Theme.label({
			Text = "✅ 8 lahan fasilitas dengan upgrade hingga Level 3\n✅ 3 program studi: Informatika, Bisnis, Ilmu Kesehatan\n✅ Rekrut Dosen & Staf Admin untuk kualitas dan pelayanan\n✅ Pendapatan pasif tiap 12 detik + mahasiswa baru otomatis\n✅ Naik jenjang: Akademi → Sekolah Tinggi → Institut → Universitas",
			TextSize = 13,
			TextColor3 = C.muted,
			TextWrapped = true,
			LineHeight = 1.25,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}))
		local price = Config.PLOT.landCost
		local can = state.money >= price
		local labelText
		if can then
			labelText = "🛒 Beli Lahan Kampus — " .. fmtMoney(price)
		else
			labelText = "🔒 Butuh " .. fmtMoney(price) .. " (kurang " .. fmtMoney(price - state.money) .. ")"
		end
		local btn = add(Theme.button({
			Text = labelText,
			Size = UDim2.new(1, 0, 0, if Ctx.s.compact then 46 else 54),
			BackgroundColor3 = if can then C.gold else C.card2,
			TextColor3 = if can then C.bg else C.muted,
			Font = Enum.Font.FredokaOne,
			TextSize = 17,
			StrokeColor = if can then C.gold else C.stroke,
		}))
		Theme.setEnabled(btn, can)
		Theme.onClick(btn, function()
			Ctx.cb.confirm("Beli Lahan Kampus?", "Kamu akan membeli lahan kampus pribadi seharga " .. fmtMoney(price) .. ". Setelah itu kamu langsung diantar ke lokasimu.", "Beli Sekarang", function()
				local resp = Ctx.cb.act("buy_land")
				Ctx.cb.toast(resp.msg, if resp.ok then "good" else "warn")
				if resp.ok then
					Ctx.cb.rerender()
				end
			end)
		end)
		add(Theme.label({
			Text = "💡 Lahan bisa dikunjungi kapan saja lewat Portal Kampus di kiri area spawn, atau tombol \"Kunjungi Kampus\" setelah memilikinya.",
			TextSize = 12,
			TextColor3 = C.muted,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}))
		return
	end

	heroCard(content, innerW)
	tierCard(content)
	facilitiesSection(content, innerW)
	programsSection(content, innerW)
	staffSection(content, innerW)
	promoSection(content)
	financeSection(content)
end

return CampusTab
