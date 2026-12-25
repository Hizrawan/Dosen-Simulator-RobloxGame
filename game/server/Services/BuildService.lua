--!strict
-- Mode Tata: posisi, batas benda, gudang, dekorasi, gaya, dan Suka.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E = require(Shared.Config.Economy)
local Items = require(Shared.Config.Items)
local F = require(Shared.Formulas)
local Rules = require(Shared.BuildRules)
local R = require(script.Parent.Registry)
local Eco = require(script.Parent.EconomyService)
local Students = require(script.Parent.StudentService)
local M = {}
local function isInt(n: any): boolean
	return type(n) == "number" and n == n and math.abs(n) < 1000 and n % 1 == 0
end
local function placedCount(d: any, id: string): number
	local n = 0
	for _, p in d.layout do
		if p.itemId == id then
			n += 1
		end
	end
	return n
end
-- Jumlah benda yang boleh dipasang pemain
local function allowed(d: any, item: any): number
	if item.kind == "seat" then
		return d.seats
	elseif item.kind == "wall" then
		return E.MaxPlacedItems
	end
	return d.decorOwned[item.id] or 0
end
-- index: benda terpasang yang dipindah (opsional)
function M.place(s: R.Session, id: any, x: any, z: any, rot: any, index: any): (boolean, string)
	local d = s.data
	local item = if type(id) == "string" then Items.ById[id] else nil
	if not item or not isInt(x) or not isInt(z) or not isInt(rot) then
		return false, "?"
	end
	if d.campusLevel < E.BuildModeLevel and d.accreditation == 0 then
		return false, "level"
	end
	if index ~= nil then
		if not isInt(index) or not d.layout[index] or d.layout[index].itemId ~= id then
			return false, "?"
		end
	elseif placedCount(d, id) >= allowed(d, item) then
		return false, "habis"
	end
	local ok, why = Rules.check(d.layout, id, x, z, rot, index)
	if not ok then
		return false, why
	end
	if index then
		d.layout[index] = { itemId = id, x = x, z = z, rot = rot }
	else
		table.insert(d.layout, { itemId = id, x = x, z = z, rot = rot })
	end
	s.campusDirty, s.dirty = true, true
	return true, ""
end
function M.store(s: R.Session, index: any): (boolean, string)
	local d = s.data
	if not isInt(index) or not d.layout[index] then
		return false, "?"
	end
	if d.layout[index].itemId == "seat" then
		return false, "kursi"
	end
	table.remove(d.layout, index)
	s.campusDirty, s.dirty = true, true
	return true, ""
end
function M.decorPrice(s: R.Session, minutes: number): number
	return F.minutesPrice(minutes, Eco.baseIncome(s), minutes * 60)
end
function M.buyDecor(s: R.Session, id: any): (boolean, string)
	local item = if type(id) == "string" then Items.ById[id] else nil
	if not item or item.kind ~= "decor" then
		return false, "?"
	end
	if (s.data.decorOwned[id] or 0) >= 20 then
		return false, "batas"
	end
	if not Eco.spend(s, M.decorPrice(s, item.minutes :: number), "dekorasi") then
		return false, "uang"
	end
	s.data.decorOwned[id] = (s.data.decorOwned[id] or 0) + 1
	return true, ""
end
function M.style(s: R.Session, kind: any, id: any): (boolean, string)
	local list = if type(kind) == "string" then Items.Styles[kind] else nil
	if not list then
		return false, "?"
	end
	for _, st in list do
		if st[1] == id then
			local own = s.data.stylesOwned[kind]
			if not own[id] and not s.passes.tema then
				if not Eco.spend(s, M.decorPrice(s, st[6]), "gaya") then
					return false, "uang"
				end
				own[id] = true
			end
			s.data.styles[kind] = id
			s.campusDirty, s.dirty = true, true
			return true, ""
		end
	end
	return false, "?"
end
function M.like(s: R.Session, ownerId: any): (boolean, string)
	local o = if type(ownerId) == "number" then R.byUserId(ownerId) else nil
	if not o or o == s then
		return false, "?"
	end
	if s.data.likeDay ~= R.day() then
		s.data.likeDay, s.data.liked = R.day(), {}
	end
	local k = tostring(ownerId)
	if s.data.liked[k] then
		return false, "sudah"
	end
	s.data.liked[k] = true
	o.data.likes += 1
	o.dirty, o.campusDirty, s.dirty = true, true, true
	if Students.OnMission then
		Students.OnMission(s, "suka", 1)
	end
	return true, ""
end
return M
