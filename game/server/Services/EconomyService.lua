--!strict
-- Satu-satunya modul yang mengubah uang dan XP.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E = require(Shared.Config.Economy)
local F = require(Shared.Formulas)
local Career = require(Shared.Config.Career)
local Net = require(Shared.Net)
local R = require(script.Parent.Registry)
local Analytics = require(script.Parent.Analytics)
local M = {}
M.OnLevel = nil :: ((R.Session, number) -> ())?

function M.bonus(s: R.Session): number
	local b = 1 + math.min(0.3, F.yearbookSets(s.data.yearbook) * E.YearbookBonus) + math.min(E.FriendMax, s.friends * E.FriendBonus)
	return b * (if s.passes.uang2 then 2 else 1) * (1 + s.data.branch * E.BranchBonus)
end
function M.buff(s: R.Session): (number, number, number)
	local star = 0
	if s.buffUntil > os.clock() then
		star = s.buffStar
	end
	if s.data.staff.asisten then
		star = math.max(star, if s.passes.asisten then 2 else 1)
	end
	local st = E.Stars[star]
	if st then
		return st.income, st.gpa, star
	end
	return 1, 1, 0
end
function M.income(s: R.Session): number
	local d = s.data
	return F.income(d.students, d.campusLevel, d.accreditation, (M.buff(s)), M.bonus(s))
end
-- Pemasukan tanpa buff kelas, dasar untuk harga dekorasi dan hadiah menit.
function M.baseIncome(s: R.Session): number
	local d = s.data
	return F.income(d.students, d.campusLevel, d.accreditation, 1, M.bonus(s))
end
function M.add(s: R.Session, amount: number, source: string)
	if amount ~= amount or amount <= 0 then
		return
	end
	s.data.cash = math.min(1e18, s.data.cash + amount)
	if source ~= "tik" then
		s.dirty = true
		Analytics.economy(s.player, true, amount, s.data.cash, source)
	end
end
-- Pemasukan mahasiswa menumpuk di loket sampai diambil, kecuali sudah ada Bendahara.
function M.earn(s: R.Session, amount: number)
	if amount ~= amount or amount <= 0 then
		return
	end
	if s.data.staff.bendahara then
		M.add(s, amount, "tik")
	else
		s.data.bank = math.min(1e18, s.data.bank + amount)
	end
end
function M.collect(s: R.Session): number
	local n = s.data.bank
	if n < 1 then
		return 0
	end
	s.data.bank = 0
	M.add(s, n, "loket")
	return n
end
function M.spend(s: R.Session, amount: number, sink: string): boolean
	if amount ~= amount or amount < 0 or s.data.cash < amount then
		return false
	end
	s.data.cash -= amount
	s.dirty = true
	Analytics.economy(s.player, false, amount, s.data.cash, sink)
	return true
end
function M.xp(s: R.Session, amount: number)
	local d = s.data
	d.xp += math.floor(amount)
	local ups = 0
	while d.xp >= F.xpNeeded(d.level) and ups < 100 do
		d.xp -= F.xpNeeded(d.level)
		d.level += 1
		ups += 1
	end
	s.dirty = true
	if ups > 0 then
		local _, before = Career.rank(d.level - ups)
		local _, after = Career.rank(d.level)
		Net.ev("Fx"):FireAllClients("level", s.player.UserId, d.level, after > before)
		if M.OnLevel then
			M.OnLevel(s, before)
		end
	end
end
function M.bailout(s: R.Session): boolean
	return #s.data.students == 0 and s.data.cash + s.data.bank < E.BailoutCash
end
function M.refreshFriends()
	for p, s in R.Sessions do
		local n = 0
		for _, o in Players:GetPlayers() do
			if o ~= p then
				local ok, yes = pcall(function()
					return p:IsFriendsWithAsync(o.UserId)
				end)
				if ok and yes then
					n += 1
				end
			end
		end
		s.friends = n
	end
end
return M
