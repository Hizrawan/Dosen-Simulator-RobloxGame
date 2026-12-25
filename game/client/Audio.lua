--!strict
-- SFX dari pustaka resmi Roblox (Roblox_UI_*) dan musik berlisensi; melodi dirangkai dari nada.
-- Versi buatan sendiri (sintesis Blender) ada di assets/audio; isi CUSTOM bila sudah diunggah.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local State = require(script.Parent.State)
local A = {}
A.CUSTOM = {} :: { [string]: number }
local CLICK, SMALL, POP, STING, WH2, WH3, SWEEP, DEL, IND, COIN, PAPER = 15675059323, 15675032796, 15675055424, 15675043410, 15675028888, 15674975792, 15675046931, 15675075163, 15675085146, 127645268874265, 15675037413
-- {id, nada (semitone), jeda, volume}
local R: { [string]: { { number } } } = {
	uang = { { COIN, 0, 0, 0.8 }, { COIN, 4, 0.07, 0.7 }, { COIN, 7, 0.14, 0.7 } },
	klik = { { CLICK, 0, 0, 0.5 } }, tutup = { { SMALL, -3, 0, 0.5 } }, koin = { { COIN, 0, 0, 0.45 } }, dung = { { POP, -5, 0, 0.8 }, { COIN, 0, 0.05, 0.3 } },
	benar = { { POP, 4, 0, 0.8 }, { IND, 0, 0.03, 0.4 } }, salah = { { DEL, -6, 0, 0.7 } }, lempar = { { WH3, 5, 0, 0.6 } }, kertas = { { PAPER, 0, 0, 0.6 } },
	rekrut = { { POP, 0, 0, 0.7 }, { POP, 4, 0.08, 0.7 }, { POP, 7, 0.16, 0.8 } }, wisuda = { { STING, 0, 0, 0.8 }, { POP, 7, 0.15, 0.6 }, { POP, 12, 0.3, 0.6 } },
	level = { { POP, 0, 0, 0.7 }, { POP, 4, 0.08, 0.7 }, { POP, 7, 0.16, 0.7 }, { POP, 12, 0.24, 0.8 }, { STING, 5, 0.32, 0.8 } },
	bel = { { IND, 7, 0, 0.7 }, { IND, 3, 0.18, 0.7 }, { IND, 7, 0.36, 0.7 } }, festival = { { STING, 0, 0, 1 }, { STING, 5, 0.3, 1 }, { STING, 7, 0.6, 1 } },
	stempel = { { POP, -14, 0, 1 }, { WH2, -10, 0, 1 }, { DEL, -14, 0.02, 1 } }, wush = { { WH2, 0, 0, 0.6 } }, sapu = { { SWEEP, 0, 0, 0.6 } },
	kombo = { { IND, 5, 0, 0.6 }, { IND, 12, 0.08, 0.6 } },
	reguler = { { SMALL, 0, 0, 0.25 } }, rajin = { { POP, 0, 0, 0.3 } }, prestasi = { { POP, 0, 0, 0.4 }, { POP, 5, 0.1, 0.4 } },
	jenius = { { IND, 0, 0, 0.7 }, { IND, 4, 0.1, 0.7 }, { IND, 9, 0.2, 0.7 } }, legenda = { { STING, 0, 0, 0.9 }, { IND, 7, 0.25, 0.8 }, { IND, 12, 0.4, 0.8 } },
	mitos = { { STING, -5, 0, 1 }, { STING, 2, 0.3, 1 }, { STING, 7, 0.6, 1 }, { IND, 12, 0.9, 1 }, { IND, 16, 1.05, 1 } },
}
local pool: { Sound } = {}
local idx = 0
for i = 1, 20 do
	local s = Instance.new("Sound")
	s.Name = "DS_Sfx" .. i
	s.Parent = SoundService
	pool[i] = s
end
function A.play(name: string, semi: number?, vol: number?)
	if State.data and State.data.settings and not State.data.settings.sfx then
		return
	end
	for _, n in R[name] or {} do
		task.delay(n[3], function()
			idx = idx % #pool + 1
			local s = pool[idx]
			s:Stop()
			s.SoundId = "rbxassetid://" .. n[1]
			s.PlaybackSpeed = 2 ^ ((n[2] + (semi or 0)) / 12)
			s.Volume = n[4] * (vol or 1)
			s:Play()
		end)
	end
end
local TRACKS = { 140722099430139, 140658234151287, 104785908097156, 137777291732799 }
local music = Instance.new("Sound")
music.Name = "DS_Musik"
music.Volume = 0
music.Parent = SoundService
local rain = Instance.new("Sound")
rain.Name = "DS_Hujan"
rain.SoundId = "rbxassetid://1516791621"
rain.Looped = true
rain.Volume = 0
rain.Parent = SoundService
local track = math.random(#TRACKS)
local function nextTrack()
	track = track % #TRACKS + 1
	music.SoundId = "rbxassetid://" .. TRACKS[track]
	music:Play()
end
music.Ended:Connect(nextTrack)
function A.mood()
	local on = State.data == nil or State.data.settings.music
	local w = State.world
	local fest = w.festivalEnd and w.festivalEnd > workspace:GetServerTimeNow()
	local speed = if State.inClass then 1.22 elseif fest then 1.3 else 1
	TweenService:Create(music, TweenInfo.new(1.2), { Volume = if on then (if State.inClass then 0.32 else 0.24) else 0, PlaybackSpeed = speed }):Play()
	TweenService:Create(rain, TweenInfo.new(2), { Volume = if w.rain and on then 0.25 else 0 }):Play()
	if w.rain and not rain.IsPlaying then
		rain:Play()
	end
end
function A.init()
	nextTrack()
	A.mood()
	State.on("world", A.mood)
	State.on("class", A.mood)
	State.on("settings", A.mood)
end
return A
