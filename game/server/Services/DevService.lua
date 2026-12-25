--!strict
-- Kait uji: HANYA aktif di Roblox Studio. Tidak pernah terpasang di server publik.
local RunService = game:GetService("RunService")
local R = require(script.Parent.Registry)
local Map = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Campus)
local M = {}
function M.init(api: { [string]: any })
	if not RunService:IsStudio() then
		return
	end
	local b = Instance.new("BindableFunction")
	b.Name = "DevUji"
	b.OnInvoke = function(cmd: string, a: any, c: any): any
		local _, s = next(R.Sessions)
		if not s then
			return "tidak ada sesi"
		end
		if cmd == "set" then
			s.data[a] = c
		elseif cmd == "gpa" then
			for _, st in s.data.students do
				st.gpa = a
			end
		elseif cmd == "mahasiswa" then
			api.Students.add(s, a)
		elseif cmd == "level" then
			for _ = 1, a do
				s.data.cash = 1e17
				local av = Map.available(s.data.built, s.data.accreditation)
				table.sort(av, function(x, y) return x.idx < y.idx end)
				if av[1] then
					api.Campus.buy(s, "bangun", av[1].id)
				end
			end
		elseif cmd == "tahap" then
			-- langsung ke akreditasi a dengan semua bagian sebelumnya terbangun (c = bagian tahap itu juga)
			s.data.accreditation = a
			for _, n in Map.Nodes do
				if n.stage < a or (c and n.stage == a) then
					s.data.built[n.id] = true
				end
			end
			s.data.campusLevel = Map.count(s.data.built)
		elseif cmd == "kursi" then
			for _ = 1, a do
				s.data.cash = 1e15
				api.Campus.buy(s, "kursi")
			end
		elseif cmd == "festival" then
			api.Social.festival(false)
		elseif cmd == "hujan" then
			R.World.rainUntil = os.clock() + 60
			api.Social.pushWorld()
		elseif cmd == "calon" then
			return api.Street.spawn(a, nil).id
		elseif cmd == "mutasi" then
			api.Students.mutate(s, s.data.students[1], a)
		elseif cmd == "xp" then
			api.Eco.xp(s, a)
		elseif cmd == "riset" then
			for _, r in s.data.riset do
				r.done = 0
			end
		elseif cmd == "sesi" then
			return { antre = api.Kegiatan.queue(s.plot), jawab = if s.quiz then s.quiz.answer else 0, desa = if s.village then s.village.spots else {}, kerja = if s.job and s.job.list then s.job.list[s.job.i] else 0, d = s.data }
		elseif cmd == "get" then
			return s.data
		end
		s.dirty, s.campusDirty = true, true
		return "ok"
	end
	b.Parent = game:GetService("ServerStorage")
end
return M
