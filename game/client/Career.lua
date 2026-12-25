--!strict
-- Panel Karier: kegiatan, jabatan akademik, penelitian, dan BKD.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local A = require(Shared.Config.Academic)
local S = require(Shared.Config.Students)
local F = require(Shared.Formulas)
local L = require(Shared.Lang)
local Net = require(Shared.Net)
local Props = require(Shared.Props)
local U = require(script.Parent.UI)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Fx = require(script.Parent.Fx)
local Panels = require(script.Parent.Panels)
local Activity = require(script.Parent.Activity)
local Class = require(script.Parent.Class)
local M = {}
local C = U.C
local field = 1
local row = Panels.row
local function serverNow(): number
	return workspace:GetServerTimeNow()
end
local function dur(sec: number): string
	sec = math.max(0, math.ceil(sec))
	if sec >= 3600 then
		return string.format("%d%s %02d%s", sec // 3600, L.t("j", "h"), sec % 3600 // 60, L.t("m", "m"))
	end
	return L.time(sec)
end
local function price(j: any): number
	return F.minutesPrice(j.cost, State.data.baseIncome, j.floor)
end
function M.canPromote(): boolean
	local d = State.data
	local n = A.Ranks[d.jab + 1]
	return n ~= nil and A.kum(d.kum) >= n.kum and d.pubs >= n.pub and d.abdi >= n.abdi and d.intl >= n.intl
end
local function bkdReady(): (boolean, boolean)
	local b = State.data.bkd
	local all = not b.done
	for k, n in A.Bkd.goals do
		all = all and (b.c[k] or 0) >= n
	end
	return all, b.days >= A.Bkd.week and not b.claimed
end
function M.ready(): boolean
	local d = State.data
	for _, r in d.riset do
		if serverNow() >= r.done then
			return true
		end
	end
	local a, b = bkdReady()
	return a or b or M.canPromote()
end
local function submit(i: number)
	local ok, r = Net.fn("Research"):InvokeServer("kirim", i)
	if not ok then
		Activity.why(r)
		return
	end
	local function result(q: any)
		if q and q.ok then
			Audio.play("wisuda")
			Fx.confetti(80)
			Fx.coins(16, workspace.CurrentCamera.ViewportSize / 2)
			Fx.banner(if q.mult > 1 then L.t("TERBIT TANPA REVISI!", "ACCEPTED, NO REVISIONS!") else L.t("ARTIKEL TERBIT!", "PAPER PUBLISHED!"), "+" .. q.kum .. " KUM  ·  +" .. L.rp(q.cash) .. (if q.hot then "  ·  🔥 " .. L.t("Topik panas", "Hot topic") else ""), C.purple, 3.2)
		elseif q and q.revision then
			Audio.play("salah")
			U.toast(L.t("Revisi mayor! Reviewer minta perbaikan sebentar.", "Major revision! Fix it and resubmit."), C.orange)
		end
	end
	if r.next then
		Activity.quiz("🧐 " .. L.t("Pertanyaan Reviewer", "Reviewer Questions"), C.purple, r.next, result)
	else
		U.close()
		result(r.result)
	end
end
local function tabActivities(list: Instance)
	local d = State.data
	local function card(order: number, icon: string, title: string, desc: string, gain: string, button: string, color: Color3, cd: number, fn: () -> ())
		local r = row(list, 82, order)
		U.text(icon, 36, { Size = UDim2.fromOffset(58, 82), Position = UDim2.fromOffset(4, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = r })
		U.text(title, 19, { Size = UDim2.new(1, -206, 0, 24), Position = UDim2.fromOffset(64, 6), Parent = r })
		U.text(desc, 14, { Size = UDim2.new(1, -206, 0, 30), Position = UDim2.fromOffset(64, 29), TextColor3 = C.mute, Parent = r })
		U.text(gain, 14, { Size = UDim2.new(1, -206, 0, 18), Position = UDim2.fromOffset(64, 60), TextColor3 = C.green, Parent = r })
		local left = cd - os.clock()
		U.button(if left > 0 then "⏳ " .. math.ceil(left) else button, 17, if left > 0 then C.gray else color, { Size = UDim2.fromOffset(124, 54), Position = UDim2.new(1, -134, 0, 14), Parent = r }, fn)
	end
	card(1, "🔔", L.t("Mengajar", "Teach"), L.t("Kelas 45 detik. Pemasukan naik dan riset lebih cepat.", "A 45s class. Boosts income and speeds up research."), L.t("1–3 KUM", "1–3 KUM"), L.t("Mulai", "Start"), C.orange, Class.CooldownUntil, function()
		U.close()
		Activity.home()
		task.wait(0.25)
		Class.request()
	end)
	card(2, "🙋", L.t("Layanan Mahasiswa", "Student Services"), L.t("Ambil barang di meja, antarkan ke antrean loket.", "Take items from the desks to the queue."), L.t("Uang langsung + tip", "Instant cash + tips"), L.t("Ke loket", "Go"), C.blue, 0, function()
		U.close()
		Activity.home()
	end)
	card(3, "🔬", L.t("Penelitian", "Research"), L.t("Riset berjalan terus walau kamu keluar game.", "Studies keep running while you're offline."), "8–60 KUM", L.t("Buka", "Open"), C.purple, 0, function()
		M.open("riset")
	end)
	card(4, "🤲", L.t("Pengabdian Masyarakat", "Community Service"), L.t("8 tugas di Desa Binaan. Gotong royong server: ", "8 village tasks. Server goal: ") .. Activity.Community .. "/" .. A.Village.goal, "6 KUM + " .. L.t("uang", "cash"), L.t("Berangkat", "Go"), C.green, Activity.VillageCd, Activity.startVillage)
	for i, j in A.Jobs do
		local open = d.jab >= j.jab
		card(4 + i, j.icon, L.t("Kerja: ", "Job: ") .. L.pick(j.name), L.pick(j.desc), L.rp(F.minutesPrice(j.pay / 60, d.baseIncome, j.floor)) .. L.t(" per tugas · 2 KUM", " each · 2 KUM"), if open then L.t("Kerjakan", "Work") else "🔒 " .. A.Ranks[j.jab].short, if open then C.teal else C.gray, Activity.JobCd[j.id] or 0, function()
			Activity.startJob(j.id)
		end)
	end
end
local function tabRank(list: Instance)
	local d = State.data
	local cur, nxt = A.Ranks[d.jab], A.Ranks[d.jab + 1]
	local total = A.kum(d.kum)
	local top = row(list, 92, 0, C.paper2)
	U.text("🎖️ " .. L.pick(cur.name), 25, { Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 6), TextColor3 = Props.color(cur.color):Lerp(C.ink, 0.25), Parent = top })
	U.text(string.format("%s %s KUM  ·  %s +%d%%", L.t("Angka kredit:", "Credits:"), tostring(total), L.t("pemasukan", "income"), (d.jab - 1) * A.RankIncome * 100 + math.min(50, d.pubs)), 16, { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 40), TextColor3 = C.mute, Parent = top })
	if nxt then
		local _, fill = U.bar({ Size = UDim2.new(1, -24, 0, 16), Position = UDim2.fromOffset(12, 66), Parent = top }, C.orange)
		fill.Size = UDim2.fromScale(math.clamp((total - cur.kum) / (nxt.kum - cur.kum), 0.02, 1), 1)
		local h = row(list, 60, 1, C.white)
		U.text(L.t("Berikutnya: ", "Next: ") .. L.pick(nxt.name), 19, { Size = UDim2.new(1, -24, 0, 28), Position = UDim2.fromOffset(12, 4), Parent = h })
		U.text("🎁 " .. L.pick(nxt.perk), 15, { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 32), TextColor3 = C.mute, Parent = h })
		for i, q in { { "🎖️ KUM", total, nxt.kum }, { "📄 " .. L.t("Publikasi", "Papers"), d.pubs, nxt.pub }, { "🤲 " .. L.t("Pengabdian", "Community"), d.abdi, nxt.abdi }, { "🌏 " .. L.t("Publikasi Scopus", "Scopus papers"), d.intl, nxt.intl } } do
			if q[3] :: number > 0 then
				Panels.need(list, 1 + i, q[1] :: string, q[2] :: number, q[3] :: number, false)
			end
		end
		local ok = M.canPromote()
		U.button(if ok then L.t("🎤 MAJU SIDANG JABATAN", "🎤 FACE THE PROMOTION BOARD") else L.t("Lengkapi syarat di atas", "Complete the goals above"), 21, if ok then C.red else C.gray, { Size = UDim2.new(1, -12, 0, 60), LayoutOrder = 8, Parent = list }, function()
			local yes, r = Net.fn("Promote"):InvokeServer()
			if not yes then
				Activity.why(r)
				return
			end
			Activity.quiz("🎤 " .. L.t("Sidang Jabatan: minimal 4 benar", "Promotion Board: 4 correct to pass"), C.red, r.next, function(q)
				if q and not q.ok then
					Audio.play("salah")
					U.toast(L.t("Belum lulus sidang (" .. q.right .. "/5). Coba lagi sebentar lagi.", "Not passed (" .. q.right .. "/5). Try again soon."), C.orange)
				end
			end)
		end)
	else
		U.text("👑 " .. L.t("Puncak karier akademik!", "The top of academia!"), 16, { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 64), Parent = top })
	end
	local cr = row(list, 40 + #A.Kinds * 30, 9, C.paper2)
	U.text(L.t("KUM hari ini (di atas batas nilainya 20%)", "Today's credits (20% value past the cap)"), 16, { Size = UDim2.new(1, -24, 0, 28), Position = UDim2.fromOffset(12, 4), Parent = cr })
	local fresh = d.kumToday
	for i, k in A.Kinds do
		U.text(k.icon .. " " .. L.pick(k.name), 15, { Size = UDim2.new(0.36, 0, 0, 26), Position = UDim2.fromOffset(12, 6 + i * 29), Parent = cr })
		local b, fill = U.bar({ Size = UDim2.new(0.58, 0, 0, 20), Position = UDim2.new(0.39, 0, 0, 8 + i * 29), Parent = cr }, Props.color(k.color))
		fill.Size = UDim2.fromScale(math.clamp((fresh[k.id] or 0) / k.cap, 0, 1), 1)
		U.text(string.format("%.1f/%d  ·  %s %.0f", fresh[k.id] or 0, k.cap, L.t("total", "total"), d.kum[k.id] or 0), 13, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = b })
	end
	for i, r in A.Ranks do
		local rr = row(list, 40, 10 + i, if i == d.jab then C.yellow else C.white)
		U.text((if i <= d.jab then "✅ " else "🔒 ") .. L.pick(r.name), 16, { Size = UDim2.new(0.66, 0, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = rr })
		U.text(if i == 1 then "" else r.kum .. " KUM", 15, { Size = UDim2.new(0.3, -12, 1, 0), Position = UDim2.fromScale(0.7, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.mute, Parent = rr })
	end
end
local function tabResearch(list: Instance)
	local d = State.data
	local slots = A.slots(d.jab)
	U.text(string.format("📄 %d %s  ·  🌏 %d Scopus  ·  %s %d/%d", d.pubs, L.t("publikasi", "papers"), d.intl, L.t("slot riset", "study slots"), #d.riset, slots), 16, { Size = UDim2.new(1, -12, 0, 24), LayoutOrder = 0, TextColor3 = C.mute, Parent = list })
	for i, r in d.riset do
		local j = A.Journals[r.j]
		local f = row(list, 72, i, C.paper2)
		U.text(A.Fields[r.f].icon .. " " .. L.pick(j.name) .. (if r.rev then "  ✏️ " .. L.t("Revisi", "Revision") else ""), 18, { Size = UDim2.new(1, -170, 0, 26), Position = UDim2.fromOffset(12, 6), Parent = f })
		local b, fill = U.bar({ Size = UDim2.new(1, -176, 0, 24), Position = UDim2.fromOffset(12, 38), Parent = f }, C.purple)
		local label = U.text("", 14, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = b })
		local btn = U.button("", 16, C.gray, { Size = UDim2.fromOffset(136, 50), Position = UDim2.new(1, -146, 0, 11), Parent = f }, function()
			submit(i)
		end)
		task.spawn(function()
			while f.Parent do
				local left = r.done - serverNow()
				fill.Size = UDim2.fromScale(math.clamp(1 - left / math.max(1, r.done - r.start), 0, 1), 1)
				label.Text = if left > 0 then dur(left) else L.t("Data lengkap!", "Data ready!")
				btn.Text = if left > 0 then L.t("Meneliti…", "Working…") else L.t("📨 Kirim", "📨 Submit")
				btn.BackgroundColor3 = if left > 0 then C.gray else C.orange
				task.wait(0.5)
			end
		end)
	end
	local pick = row(list, 104, 10)
	U.text(L.t("Pilih bidang. Topik panas hari ini 🔥 = KUM ×1,5", "Pick a field. Today's hot topic 🔥 = ×1.5 KUM"), 16, { Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 4), Parent = pick })
	for i, f in A.Fields do
		U.button(f.icon .. (if i == d.hot then "🔥" else ""), 23, if i == field then C.yellow else C.paper2, { Size = UDim2.new(1 / 6, -8, 0, 44), Position = UDim2.new((i - 1) / 6, 6, 0, 30), Parent = pick }, function()
			field = i
			Panels.refresh()
		end)
	end
	U.text(L.pick(A.Fields[field].name) .. "  ·  " .. (d.bidang[tostring(field)] or 0) .. L.t(" artikel", " papers"), 15, { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 78), TextColor3 = C.mute, Parent = pick })
	for i, j in A.Journals do
		local open = d.jab >= j.jab
		local r = row(list, 72, 10 + i)
		local sec = if d.pubs == 0 and #d.riset == 0 then A.FirstPaperSeconds else j.seconds
		U.text(j.icon .. " " .. L.pick(j.name), 19, { Size = UDim2.new(1, -170, 0, 26), Position = UDim2.fromOffset(12, 8), Parent = r })
		U.text("⏱️ " .. dur(sec) .. "  ·  " .. j.kum .. " KUM  ·  " .. L.t("hibah ", "grant ") .. L.rp(price(j) * 2), 15, { Size = UDim2.new(1, -170, 0, 26), Position = UDim2.fromOffset(12, 36), TextColor3 = C.mute, Parent = r })
		U.button(if open then L.rp(price(j)) else "🔒 " .. L.pick(A.Ranks[j.jab].name), if open then 18 else 14, if not open or #d.riset >= slots or State.cash < price(j) then C.gray else C.green, { Size = UDim2.fromOffset(140, 50), Position = UDim2.new(1, -150, 0, 11), Parent = r }, function()
			local ok, why = Net.fn("Research"):InvokeServer("mulai", i, field)
			if ok then
				Audio.play("level")
				U.toast("🔬 " .. L.t("Penelitian dimulai!", "Research started!"), C.purple)
			else
				Activity.why(why)
			end
		end)
	end
end
local function claim(weekly: boolean)
	local ok, r = Net.fn("ClaimBkd"):InvokeServer(weekly)
	if ok then
		Audio.play("festival")
		Fx.confetti(90)
		Fx.coins(18, workspace.CurrentCamera.ViewportSize / 2)
		Fx.banner(if weekly then L.t("HIBAH SEMESTER!", "SEMESTER GRANT!") else L.t("BKD TUNTAS!", "WORKLOAD DONE!"), "+" .. L.rp(r.cash) .. "  ·  +" .. r.xp .. " XP" .. (if r.student and r.student ~= "" then "  ·  ◆ " .. L.pick(S.ById[r.student].name) else ""), C.orange, 3)
	else
		Activity.why(r)
	end
end
local function tabBkd(list: Instance)
	local d = State.data
	local b = d.bkd
	local day, week = bkdReady()
	local h = row(list, 56, 0, C.paper2)
	U.text(L.t("Beban Kerja Dosen: selesaikan 4 tugas setiap hari", "Lecturer Workload: finish 4 duties every day"), 18, { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = h })
	for i, k in A.Kinds do
		Panels.need(list, i, k.icon .. " " .. L.pick(A.Bkd.text[k.id]), b.c[k.id] or 0, A.Bkd.goals[k.id], false)
	end
	U.button(if b.done then L.t("✔ Tuntas. Sampai besok!", "✔ Done. See you tomorrow!") else L.t("AMBIL TUNJANGAN  ", "CLAIM BONUS  ") .. L.rp(math.max(A.Bkd.reward.cash, d.baseIncome * 60 * A.Bkd.reward.min)) .. " + 6 KUM", 19, if day then C.green else C.gray, { Size = UDim2.new(1, -12, 0, 56), LayoutOrder = 6, Parent = list }, function()
		claim(false)
	end)
	local w = row(list, 118, 7, C.white)
	U.text(L.t("Semester minggu ini: ", "This week's semester: ") .. math.min(b.days, A.Bkd.week) .. "/" .. A.Bkd.week .. L.t(" hari BKD", " workload days"), 18, { Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 6), Parent = w })
	for i = 1, A.Bkd.week do
		U.text(if b.days >= i then "✅" else "⬜", 26, { Size = UDim2.new(0.13, 0, 0, 34), Position = UDim2.new((i - 1) * 0.13, 12, 0, 34), TextXAlignment = Enum.TextXAlignment.Center, Parent = w })
	end
	U.text(L.t("Hadiah: 1 mahasiswa Jenius + uang besar + 1.500 XP", "Reward: 1 Genius student + big cash + 1,500 XP"), 15, { Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 76), TextColor3 = C.mute, Parent = w })
	U.button(if b.claimed then "✔" else L.t("Ambil", "Claim"), 18, if week then C.green else C.gray, { Size = UDim2.fromOffset(110, 48), Position = UDim2.new(1, -120, 0, 24), Parent = w }, function()
		claim(true)
	end)
end
function M.open(tab: string?)
	Panels.tabbed("karier", L.t("Karier Dosen", "Career"), C.purple, 600, 480, {
		{ "kegiatan", L.t("Kegiatan", "Activities"), tabActivities }, { "bkd", L.t("BKD Harian", "Daily"), tabBkd }, { "riset", L.t("Penelitian", "Research"), tabResearch }, { "jabatan", L.t("Jabatan", "Rank"), tabRank },
	}, tab)
end
function M.init()
	State.on("open", M.open)
end
return M
