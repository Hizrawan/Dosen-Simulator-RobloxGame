--!strict
-- Rumus murni dari GDD; tanpa efek samping, diuji lewat tests/run.luau.
local E = require(script.Parent.Config.Economy)
local S = require(script.Parent.Config.Students)
local F = {}
function F.stage(acc: number): any
	return E.Stages[math.clamp(acc, 0, #E.Stages - 1) + 1]
end
function F.seatCost(seats: number): number
	return math.floor(E.SeatBase * E.SeatGrowth ^ math.max(0, seats - E.SeatStart) + 0.5)
end
-- Harga satu bagian kampus. idx = urutan bagian, first = urutan pertama di akreditasinya.
function F.nodeCost(stage: number, k: number): number
	local c = E.StageCost[stage + 1]
	return math.floor(c[1] * c[2] ^ k + 0.5)
end
function F.maxSeats(acc: number, extraPass: boolean): number
	return F.stage(acc).seats + (if extraPass then 4 else 0)
end
function F.base(charId: string): number
	local c = S.ById[charId]
	return if c then S.Rarity[c.rarity].income else 0
end
function F.mutation(m: string?): number
	local d = if m then S.Mutations[m] else nil
	return if d then d.mult else 1
end
function F.studentIncome(charId: string, gpa: number, m: string?): number
	return F.base(charId) * (0.5 + gpa / 4) * F.mutation(m)
end
function F.campusMult(level: number, acc: number): number
	return E.LevelIncome ^ level * F.stage(acc).mult
end
function F.income(students: { any }, level: number, acc: number, k: number, b: number): number
	local sum = 0
	for _, s in students do
		sum += F.studentIncome(s.characterId, s.gpa, s.mutation)
	end
	return sum * F.campusMult(level, acc) * k * b
end
function F.gpaPerSecond(charId: string): number
	local c = S.ById[charId]
	return if c then 4 / (S.Rarity[c.rarity].minutes * 60) else 0
end
function F.graduateReward(charId: string, level: number, acc: number): number
	return math.floor(F.base(charId) * E.GraduateSeconds * F.campusMult(level, acc))
end
function F.xpNeeded(level: number): number
	return math.floor(E.XpBase * level ^ E.XpPower + 0.5)
end
-- Pemasukan offline: IPK naik linear sampai 4,0 lalu datar (integral eksak).
function F.offline(students: { any }, level: number, acc: number, b: number, seconds: number): number
	local t = math.min(seconds, E.OfflineMaxSeconds)
	local sum = 0
	for _, s in students do
		local rate = F.gpaPerSecond(s.characterId)
		local grow = if rate > 0 then math.min(t, (4 - s.gpa) / rate) else 0
		local area = 0.5 * t + (s.gpa * grow + rate * grow * grow / 2) / 4 + (t - grow) * (if t > grow then 1 else 0)
		sum += F.base(s.characterId) * F.mutation(s.mutation) * area
	end
	return math.floor(sum * F.campusMult(level, acc) * b * E.OfflineRate)
end
function F.yearbookSets(book: { [string]: number }): number
	local seen: { [string]: boolean } = {}
	for key, n in book do
		if n > 0 then
			seen[(string.split(key, ":"))[1]] = true
		end
	end
	local sets = 0
	for _, r in S.Order do
		local full = true
		for _, c in S.ByRarity[r] do
			if not seen[c.id] then
				full = false
				break
			end
		end
		if full then
			sets += 1
		end
	end
	return sets
end
function F.star(ratio: number): number
	local star = 1
	for i, s in E.Stars do
		if ratio >= s.min - 1e-9 then
			star = i
		end
	end
	return star
end
function F.favoriteSlots(acc: number): number
	return 1 + acc
end
-- Harga staf mengikuti tahap agar tetap terasa di akreditasi berikutnya, tetapi dibayar sekali.
function F.minutesPrice(minutes: number, incomePerSec: number, floor: number): number
	return math.max(floor, math.floor(incomePerSec * 60 * minutes))
end
return F
