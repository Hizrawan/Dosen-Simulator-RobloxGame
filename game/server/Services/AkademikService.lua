--!strict
-- Angka kredit, jabatan, penelitian, sidang, dan target BKD.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local A = require(Shared.Config.Academic)
local Ev = require(Shared.Config.Events)
local S = require(Shared.Config.Students)
local F = require(Shared.Formulas)
local Net = require(Shared.Net)
local R = require(script.Parent.Registry)
local Eco = require(script.Parent.EconomyService)
local Students = require(script.Parent.StudentService)
local Analytics = require(script.Parent.Analytics)
local M = {}
M.OnRank = nil :: ((R.Session) -> ())?
M.Reward = nil :: ((R.Session, any, string) -> (number, number))?
M.OnQuiz = {} :: { [string]: (R.Session, number, number) -> any }
local CAP: { [string]: number } = {}
for _, k in A.Kinds do
	CAP[k.id] = k.cap
end
local function mission(s: R.Session, id: string, n: number)
	if Students.OnMission then
		Students.OnMission(s, id, n)
	end
end
local function rollDay(s: R.Session)
	local d = s.data
	if d.kumDay ~= R.day() then
		d.kumDay, d.kumToday = R.day(), {}
	end
	local b = d.bkd
	if b.day ~= R.day() then
		b.day, b.c, b.done = R.day(), {}, false
	end
	if b.week ~= R.week() then
		b.week, b.days, b.claimed = R.week(), 0, false
	end
end
M.rollDay = rollDay
-- Menambah KUM; di atas batas harian nilainya tinggal 20% supaya main tiap hari lebih untung daripada begadang.
function M.credit(s: R.Session, kind: string, amount: number): number
	rollDay(s)
	local d = s.data
	local today = d.kumToday[kind] or 0
	local full = math.clamp(CAP[kind] - today, 0, amount)
	local gain = math.floor((full + (amount - full) * A.OverCap) * 10 + 0.5) / 10
	d.kumToday[kind] = today + amount
	d.kum[kind] = math.floor(((d.kum[kind] or 0) + gain) * 10 + 0.5) / 10
	s.dirty = true
	if gain >= 1 then
		Net.ev("Fx"):FireClient(s.player, "kum", kind, gain)
	end
	return gain
end
function M.duty(s: R.Session, kind: string, n: number)
	rollDay(s)
	local c = s.data.bkd.c
	c[kind] = math.min(A.Bkd.goals[kind], (c[kind] or 0) + n)
	s.dirty = true
end
function M.claimBkd(s: R.Session, weekly: boolean): (boolean, any)
	rollDay(s)
	local b = s.data.bkd
	if weekly then
		if b.claimed or b.days < A.Bkd.week then
			return false, "syarat"
		end
		b.claimed = true
		local c, x = (M.Reward :: any)(s, A.Bkd.weekReward, "semester")
		local got = ""
		if #s.data.students < s.data.seats then
			local pool = S.ByRarity.jenius
			got = pool[math.random(#pool)].id
			Students.add(s, got)
		end
		return true, { cash = c, xp = x, student = got }
	end
	if b.done then
		return false, "sudah"
	end
	for k, n in A.Bkd.goals do
		if (b.c[k] or 0) < n then
			return false, "syarat"
		end
	end
	b.done = true
	b.days += 1
	M.credit(s, "tunjang", A.Bkd.kum)
	local c, x = (M.Reward :: any)(s, A.Bkd.reward, "bkd")
	Analytics.event(s.player, "bkd", b.days, "")
	return true, { cash = c, xp = x }
end
function M.taught(s: R.Session, star: number)
	M.credit(s, "ajar", star)
	M.duty(s, "ajar", 1)
	for _, r in s.data.riset do
		r.done -= A.ClassBoost * star
	end
	s.dirty = true
end
-- Kuis bersama: tanya jawab reviewer, sidang jabatan, dan les privat --------------------
local function ask(q: any): any
	local list: any = if q.easy then Ev.Questions else A.Questions
	local pick = 0
	repeat
		pick = math.random(#list)
	until not q.used[pick]
	q.used[pick] = true
	local e = list[pick]
	q.answer = math.random(2)
	q.at = os.clock()
	local right = if q.easy then { e[3], e[3] } else { e[3], e[4] }
	local wrong = if q.easy then { e[4], e[4] } else { e[5], e[6] }
	return { q = { e[1], e[2] }, a = if q.answer == 1 then { right, wrong } else { wrong, right }, i = q.i, n = q.n, seconds = A.QuizSeconds }
end
function M.startQuiz(s: R.Session, kind: string, n: number, easy: boolean, extra: any?): any
	local q = { kind = kind, i = 1, n = n, right = 0, easy = easy, used = {}, extra = extra, answer = 0, at = 0 }
	s.quiz = q
	return ask(q)
end
function M.answer(s: R.Session, choice: any): (boolean, any)
	local q = s.quiz
	if not q then
		return false, nil
	end
	local good = choice == q.answer and os.clock() - q.at <= A.QuizSeconds + 1.5
	if good then
		q.right += 1
	end
	if q.i < q.n then
		q.i += 1
		return good, { next = ask(q) }
	end
	s.quiz = nil
	return good, { result = M.OnQuiz[q.kind](s, q.right, q.extra) }
end
-- Penelitian -------------------------------------------------------------------------------
function M.hot(): number
	return R.day() % #A.Fields + 1
end
function M.price(s: R.Session, j: any): number
	return F.minutesPrice(j.cost, Eco.baseIncome(s), j.floor)
end
function M.research(s: R.Session, action: any, a: any, b: any): (boolean, any)
	local d = s.data
	if action == "mulai" then
		local j = if type(a) == "number" then A.Journals[a] else nil
		if not j or type(b) ~= "number" or not A.Fields[b] then
			return false, "?"
		end
		if d.jab < j.jab then
			return false, "jabatan"
		end
		if #d.riset >= A.slots(d.jab) then
			return false, "slot"
		end
		if not Eco.spend(s, M.price(s, j), "riset") then
			return false, "uang"
		end
		local sec = if d.pubs == 0 and #d.riset == 0 then A.FirstPaperSeconds else j.seconds
		table.insert(d.riset, { j = a, f = b, start = os.time(), done = os.time() + sec, rev = false })
		M.duty(s, "riset", 1)
		s.dirty = true
		return true, sec
	elseif action == "kirim" then
		local r = if type(a) == "number" then d.riset[a] else nil
		if not r or os.time() < r.done then
			return false, "belum"
		end
		if r.rev then
			return true, { result = M.publish(s, r, 0.8) }
		end
		return true, { next = M.startQuiz(s, "reviewer", 3, false, r) }
	end
	return false, "?"
end
function M.publish(s: R.Session, r: any, mult: number): any
	local d = s.data
	local i = table.find(d.riset, r)
	if not i then
		return { ok = false }
	end
	table.remove(d.riset, i)
	local j = A.Journals[r.j]
	local hot = r.f == M.hot()
	local kum = M.credit(s, "riset", j.kum * mult * (if hot then A.HotMult else 1))
	d.pubs += 1
	d.intl += if j.intl then 1 else 0
	d.bidang[tostring(r.f)] = (d.bidang[tostring(r.f)] or 0) + 1
	local cash = M.price(s, j) * 2
	Eco.add(s, cash, "riset")
	Eco.xp(s, j.kum * 8)
	M.duty(s, "riset", 1)
	mission(s, "terbit", 1)
	Analytics.event(s.player, "publish", d.pubs, j.id)
	Net.ev("Fx"):FireAllClients("terbit", s.player.UserId, s.player.DisplayName, r.j, r.f)
	return { ok = true, kum = kum, cash = cash, hot = hot, mult = mult, j = r.j }
end
M.OnQuiz.reviewer = function(s, right, r: any)
	if right >= 2 then
		return M.publish(s, r, if right == 3 then 1.25 else 1)
	end
	r.rev = true
	r.done = os.time() + math.ceil(A.Journals[r.j].seconds * A.RevisionShare)
	s.dirty = true
	return { ok = false, revision = true }
end
-- Jabatan ------------------------------------------------------------------------------------
function M.canPromote(d: any): boolean
	local n = A.Ranks[d.jab + 1]
	return n ~= nil and A.kum(d.kum) >= n.kum and d.pubs >= n.pub and d.abdi >= n.abdi and d.intl >= n.intl
end
function M.promote(s: R.Session): (boolean, any)
	if not M.canPromote(s.data) then
		return false, "syarat"
	end
	if os.clock() < s.sidangCd then
		return false, "jeda"
	end
	s.sidangCd = os.clock() + A.SidangCooldown
	return true, { next = M.startQuiz(s, "sidang", A.SidangQuestions, false) }
end
M.OnQuiz.sidang = function(s, right)
	if right < A.SidangPass or not M.canPromote(s.data) then
		return { ok = false, right = right }
	end
	s.data.jab += 1
	s.sidangCd = 0
	s.dirty, s.campusDirty = true, true
	if M.OnRank then
		M.OnRank(s)
	end
	Net.ev("Fx"):FireAllClients("jabatan", s.player.UserId, s.player.DisplayName, s.data.jab)
	Analytics.event(s.player, "promote", s.data.jab, A.Ranks[s.data.jab].short)
	return { ok = true, right = right, jab = s.data.jab }
end
return M
