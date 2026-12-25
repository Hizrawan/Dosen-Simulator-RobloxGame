--!strict
-- Muat, simpan, kunci sesi, dan migrasi versi.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E = require(Shared.Config.Economy)
local S = require(Shared.Config.Students)
local Items = require(Shared.Config.Items)
local Campus = require(Shared.Config.Campus)
local Rules = require(Shared.BuildRules)
local Academic = require(Shared.Config.Academic)
local D = {}
local LOCK_TTL = 180
local token = HttpService:GenerateGUID(false)
local store: DataStore? = nil
do
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore(E.DataStore)
	end)
	if ok then
		store = res
	end
end
D.MemoryOnly = false

function D.newStudent(characterId: string): any
	return { id = string.sub(HttpService:GenerateGUID(false), 1, 8), characterId = characterId, gpa = 0, favorite = false }
end
function D.default(): any
	local d: any = {
		version = E.DataVersion, cash = E.StartCash, xp = 0, level = 1, accreditation = 0, graduatedThisStage = 0, totalGraduated = 0,
		seats = E.SeatStart, campusLevel = 0, built = {}, branch = 0, jab = 1, kum = { ajar = 0, riset = 0, abdi = 0, tunjang = 0 }, kumDay = 0, kumToday = {}, riset = {}, bidang = {}, pubs = 0, intl = 0, abdi = 0, served = 0, jobs = 0,
		bkd = { day = 0, c = {}, done = false, week = 0, days = 0, claimed = false }, layout = {}, decorOwned = {}, stylesOwned = { floor = { kayu = true }, wall = { polos = true }, roof = { merah = true } },
		styles = { floor = "kayu", wall = "polos", roof = "merah" }, students = {}, staff = {}, adminFilter = { reguler = true }, yearbook = {}, cosmetics = {},
		daily = { lastDay = 0, streak = 0, missionDay = 0, missions = {}, claimed = {} }, purchases = {}, codes = {}, likes = 0, likeDay = 0, liked = {}, subject = "",
		tutorial = 0, playtime = 0, geniusSeen = false, settings = { music = true, sfx = true, lite = false, en = false }, lastSeen = os.time(), rarestWeek = 0, rarestValue = 0, coop = 0,
	}
	for _ = 1, E.StarterStudents do
		local pool = S.ByRarity.reguler
		table.insert(d.students, D.newStudent(pool[math.random(#pool)].id))
	end
	for _ = 1, d.seats do
		table.insert(d.layout, Rules.placeSeat(d.layout))
	end
	return d
end
-- Mengisi kolom baru dan membuang isi yang tidak sah.
function D.reconcile(raw: any): any
	local d = D.default()
	if type(raw) ~= "table" then
		return d
	end
	for k, v in d do
		if raw[k] ~= nil and type(raw[k]) == type(v) then
			if type(v) == "table" and k ~= "layout" and k ~= "students" then
				for kk, vv in v do
					if raw[k][kk] == nil then
						raw[k][kk] = vv
					end
				end
			end
			d[k] = raw[k]
		end
	end
	for _, k in { "cash", "xp", "level", "seats", "campusLevel", "accreditation", "branch", "jab", "pubs", "intl", "abdi", "served", "jobs" } do
		if d[k] ~= d[k] or d[k] < 0 or d[k] == math.huge then
			d[k] = D.default()[k]
		end
	end
	for i = #d.students, 1, -1 do
		if not S.ById[d.students[i].characterId] then
			table.remove(d.students, i)
		end
	end
	for i = #d.layout, 1, -1 do
		local p = d.layout[i]
		local item = Items.ById[p.itemId]
		-- benda tycoon kini punya tempat tetap; dekorasi yang tertimpa gedung kembali ke gudang
		if not item or item.kind == "upgrade" or (item.kind ~= "seat" and not Rules.check(d.layout, p.itemId, p.x, p.z, p.rot, i)) then
			table.remove(d.layout, i)
		end
	end
	if (tonumber(raw.version) or 0) < 3 then
		-- versi lama hanya menyimpan angka level: bangun bagian sebanyak itu secara berurutan
		d.built = {}
		for i, n in Campus.Nodes do
			if i <= d.campusLevel and n.stage <= d.accreditation then
				d.built[n.id] = true
			end
		end
	end
	for id in d.built do
		if not Campus.ById[id] then
			d.built[id] = nil
		end
	end
	d.campusLevel = Campus.count(d.built)
	d.jab = math.clamp(math.floor(d.jab), 1, #Academic.Ranks)
	d.version = E.DataVersion
	return d
end
local function key(id: number): string
	return "u_" .. id
end
-- Mengembalikan data, atau nil bila profil masih dikunci server lain.
function D.load(player: Player): (any?, string)
	if not store then
		D.MemoryOnly = true
		return D.default(), "memori"
	end
	local lastErr = ""
	for attempt = 1, 6 do
		local locked = false
		local result: any = nil
		local ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(key(player.UserId), function(old: any)
				locked = false
				local rec = old or {}
				local lock = rec.lock
				if lock and lock.token ~= token and os.time() - lock.at < LOCK_TTL then
					locked = true
					return nil
				end
				rec.lock = { token = token, at = os.time() }
				result = rec.data
				return rec
			end)
		end)
		if ok and not locked then
			return D.reconcile(result), "ok"
		end
		lastErr = tostring(err)
		if not ok and RunService:IsStudio() then
			warn("[DosenSim] DataStore tidak aktif di Studio; progres hanya di memori. " .. lastErr)
			D.MemoryOnly = true
			return D.default(), "memori"
		end
		task.wait(if locked then 5 else attempt)
		if not player.Parent then
			return nil, "keluar"
		end
	end
	return nil, lastErr
end
function D.save(player: Player, data: any, release: boolean): boolean
	if not store or D.MemoryOnly then
		return true
	end
	data.lastSeen = os.time()
	for attempt = 1, 4 do
		local lost = false
		local ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(key(player.UserId), function(old: any)
				local rec = old or {}
				if rec.lock and rec.lock.token ~= token then
					lost = true
					return nil
				end
				rec.data = data
				rec.lock = if release then nil else { token = token, at = os.time() }
				return rec, { player.UserId }
			end)
		end)
		if ok then
			return not lost
		end
		warn("[DosenSim] simpan gagal: " .. tostring(err))
		task.wait(attempt)
	end
	return false
end
return D
