--!strict
-- IPK, mutasi, wisuda, favorit.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local F = require(Shared.Formulas)
local E = require(Shared.Config.Economy)
local S = require(Shared.Config.Students)
local Net = require(Shared.Net)
local R = require(script.Parent.Registry)
local Eco = require(script.Parent.EconomyService)
local Data = require(script.Parent.DataService)
local Analytics = require(script.Parent.Analytics)
local M = {}
M.OnMission = nil :: ((R.Session, string, number) -> ())?
function M.find(s: R.Session, id: any): (any?, number)
	for i, st in s.data.students do
		if st.id == id then
			return st, i
		end
	end
	return nil, 0
end
function M.add(s: R.Session, characterId: string): any
	local st = Data.newStudent(characterId)
	table.insert(s.data.students, st)
	local c = S.ById[characterId]
	local value = F.base(characterId) * 100 + S.Rarity[c.rarity].i
	if s.data.rarestWeek ~= R.week() or value > s.data.rarestValue then
		s.data.rarestWeek, s.data.rarestValue = R.week(), value
	end
	s.dirty, s.campusDirty = true, true
	return st
end
function M.mutate(s: R.Session, st: any, id: string)
	if st.mutation then
		return
	end
	st.mutation = id
	s.dirty, s.campusDirty = true, true
	Net.ev("Fx"):FireAllClients("mutasi", s.plot, st.id, id)
end
function M.tick(s: R.Session, dt: number)
	local _, speed = Eco.buff(s)
	local w = R.World
	local raining, viral = w.rainUntil > os.clock(), w.festivalUntil > os.clock() and R.weekend()
	for _, st in s.data.students do
		if st.gpa < 4 then
			st.gpa = math.min(4, st.gpa + F.gpaPerSecond(st.characterId) * speed * dt)
			if st.gpa >= 4 then
				s.campusDirty, s.dirty = true, true
			end
		end
		if not st.mutation then
			local roll = math.random()
			if viral and roll < S.MutationChance.viral then
				M.mutate(s, st, "viral")
			elseif raining and roll < S.MutationChance.hujan then
				M.mutate(s, st, "hujan")
			elseif w.night and roll < S.MutationChance.begadang then
				M.mutate(s, st, "begadang")
			end
		end
	end
end
function M.graduate(s: R.Session, id: any, quiet: boolean?): (boolean, number)
	local st, i = M.find(s, id)
	if not st or st.gpa < 4 or st.favorite then
		return false, 0
	end
	local d = s.data
	table.remove(d.students, i)
	local reward = math.floor(F.graduateReward(st.characterId, d.campusLevel, d.accreditation) * (1 + d.branch * E.BranchBonus))
	Eco.add(s, reward, "wisuda")
	d.graduatedThisStage += 1
	d.totalGraduated += 1
	local key = st.characterId .. ":" .. (st.mutation or "biasa")
	local isNew = d.yearbook[key] == nil
	d.yearbook[key] = (d.yearbook[key] or 0) + 1
	local rarity = S.ById[st.characterId].rarity
	Eco.xp(s, 20 * S.Rarity[rarity].i)
	if M.OnMission then
		M.OnMission(s, "wisuda", 1)
	end
	s.campusDirty = true
	Analytics.event(s.player, "graduate", reward, rarity, st.mutation)
	if not quiet then
		Net.ev("Fx"):FireAllClients("wisuda", s.plot, st.id, st.characterId, st.mutation, reward, s.player.UserId, isNew)
	end
	if rarity == "legenda" or rarity == "mitos" then
		Net.ev("Fx"):FireAllClients("parade", s.player.DisplayName, st.characterId, st.mutation)
	end
	return true, reward
end
function M.graduateAll(s: R.Session, onlyLow: boolean?): (number, number)
	local n, total = 0, 0
	for i = #s.data.students, 1, -1 do
		local st = s.data.students[i]
		if st and st.gpa >= 4 and not st.favorite and (not onlyLow or S.Rarity[S.ById[st.characterId].rarity].i <= 2) then
			local ok, r = M.graduate(s, st.id, not onlyLow)
			if ok then
				n += 1
				total += r
			end
		end
	end
	return n, total
end
function M.setFavorite(s: R.Session, id: any, on: boolean): (boolean, string)
	local st = M.find(s, id)
	if not st then
		return false, "?"
	end
	local n = 0
	for _, o in s.data.students do
		if o.favorite then
			n += 1
		end
	end
	if on and not st.favorite and n >= F.favoriteSlots(s.data.accreditation) then
		return false, "slot"
	end
	st.favorite = on
	s.dirty, s.campusDirty = true, true
	return true, ""
end
return M
