--!strict
-- Shared tycoon math. The server is authoritative; the client may call this
-- for previews, but every mutation is validated on the server.

local Config = require(script.Parent.Config)
local CampusMath = {}

local function round(n: number): number
	return math.floor(n + 0.5)
end

function CampusMath.tierFor(rep: number, buildingsCount: number, students: number, programCount: number): number
	local best = 1
	for i, tier in ipairs(Config.TIERS) do
		if buildingsCount >= tier.minBuildings
			and students >= tier.minStudents
			and programCount >= tier.minPrograms
			and rep >= tier.minRep
		then
			best = i
		end
	end
	return best
end

function CampusMath.nextTier(tierIndex: number, rep: number, buildingsCount: number, students: number, programCount: number)
	local nextIndex = math.min(tierIndex + 1, #Config.TIERS)
	if nextIndex <= tierIndex or tierIndex >= #Config.TIERS then
		return nil
	end
	local tier = Config.TIERS[nextIndex]
	return {
		index = nextIndex,
		name = tier.name,
		icon = tier.icon,
		requirements = {
			{ label = "Gedung", have = buildingsCount, need = tier.minBuildings },
			{ label = "Mahasiswa", have = students, need = tier.minStudents },
			{ label = "Program Studi", have = programCount, need = tier.minPrograms },
			{ label = "Reputasi", have = rep, need = tier.minRep },
		},
	}
end

-- Compute every derived campus number from owned buildings, staff, programs.
-- `campus` is the saved campus table; `leadershipLevel` is the player's skill.
function CampusMath.compute(campus, leadershipLevel: number, rep: number, tierOverride: number?)
	local buildings = campus.buildings or {}
	local staff = campus.staff or {}
	local programs = campus.programs or {}

	local capacity = 0
	local facilityQuality = 0
	local facilityUpkeep = 0
	local buildingsCount = 0

	for _, b in ipairs(buildings) do
		local cfg = Config.BUILDINGS[b.type]
		if cfg then
			local stats = Config.buildingStats(b.type, b.level or 1)
			if stats then
				capacity += stats.capacity
				facilityQuality += stats.quality
				facilityUpkeep += stats.upkeep
				buildingsCount += 1
			end
		end
	end

	local dosen = math.max(0, staff.dosen or 0)
	local admin = math.max(0, staff.admin or 0)
	local staffQuality = dosen * Config.STAFF.dosen.quality + admin * Config.STAFF.admin.quality
	local staffUpkeep = dosen * Config.STAFF.dosen.salary + admin * Config.STAFF.admin.salary

	local programFee = 0
	local programQuality = 0
	local programCapacity = 0
	local programCount = 0
	for id, enabled in pairs(programs) do
		if enabled and Config.PROGRAMS[id] then
			local p = Config.PROGRAMS[id]
			programFee += p.fee
			programQuality += p.quality
			programCapacity += p.cap
			programCount += 1
		end
	end

	capacity += programCapacity
	local quality = facilityQuality + staffQuality + programQuality
	local upkeep = facilityUpkeep + staffUpkeep
	local students = math.max(0, campus.students or 0)
	local fillRatio = if capacity > 0 then math.min(1, students / capacity) else 0

	local satisfaction = round(
		Config.CAMPUS.satisfactionBase
			+ quality * 0.35
			+ admin * Config.STAFF.admin.satisfaction
			+ programCount * 2
			- fillRatio * 10
	)
	satisfaction = math.clamp(satisfaction, 5, 100)

	local tierIndex = tierOverride or math.clamp(campus.tier or 1, 1, #Config.TIERS)
	local tier = Config.TIERS[tierIndex]
	local leadershipBonus = 0.05 * ((leadershipLevel or 1) - 1)
	local tuition = Config.CAMPUS.baseTuition + programFee
	local revenue = 0
	local net = -upkeep
	if students > 0 then
		revenue = round(students * tuition * (1 + quality / 200 + leadershipBonus + tier.bonus))
		net = revenue - upkeep
	end

	local enrollBatch = 0
	if capacity > students and satisfaction >= Config.CAMPUS.enrollMinSatisfaction then
		enrollBatch = math.min(
			capacity - students,
			3 + math.floor(quality / 12) + math.floor(rep / 20) + math.min(programCount, 3)
		)
	end

	return {
		buildingsCount = buildingsCount,
		capacity = capacity,
		students = students,
		fillRatio = fillRatio,
		facilityQuality = facilityQuality,
		staffQuality = staffQuality,
		programQuality = programQuality,
		quality = quality,
		facilityUpkeep = facilityUpkeep,
		staffUpkeep = staffUpkeep,
		upkeep = upkeep,
		programFee = programFee,
		programCount = programCount,
		programCapacity = programCapacity,
		tuition = tuition,
		baseRevenue = students * tuition,
		revenue = revenue,
		net = net,
		satisfaction = satisfaction,
		enrollBatch = enrollBatch,
		tier = tierIndex,
		tierName = tier.name,
		tierIcon = tier.icon,
		tierBonus = tier.bonus,
		leadershipBonus = leadershipBonus,
		dosen = dosen,
		admin = admin,
	}
end

-- Net income preview if the campus is NOT owned (all zeros, safe for UI).
function CampusMath.empty()
	return {
		buildingsCount = 0,
		capacity = 0,
		students = 0,
		fillRatio = 0,
		facilityQuality = 0,
		staffQuality = 0,
		programQuality = 0,
		quality = 0,
		facilityUpkeep = 0,
		staffUpkeep = 0,
		upkeep = 0,
		programFee = 0,
		programCount = 0,
		programCapacity = 0,
		tuition = Config.CAMPUS.baseTuition,
		baseRevenue = 0,
		revenue = 0,
		net = 0,
		satisfaction = Config.CAMPUS.satisfactionBase,
		enrollBatch = 0,
		tier = 0,
		tierName = "Belum Memiliki",
		tierIcon = "📍",
		tierBonus = 0,
		leadershipBonus = 0,
		dosen = 0,
		admin = 0,
	}
end

return CampusMath
