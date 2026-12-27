--!strict
-- Efek lokal: koin terbang, angka melayang, dan suara. Murni hiasan.

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local EfekKampus = {}

local JUMLAH_KOIN = 30
local LAMA_TERBANG = 0.45
local JAUH = CFrame.new(0, -500, 0)

type Koin = { part: Part, mulai: number, dari: Vector3, tujuan: BasePart?, aktif: boolean }

local folder = Instance.new("Folder")
folder.Name = "EfekLokal"
folder.Parent = workspace

local kolam: { Koin } = {}
for _ = 1, JUMLAH_KOIN do
	local part = Instance.new("Part")
	part.Name = "Koin"
	part.Size = Vector3.new(0.7, 0.7, 0.15)
	part.Color = Color3.fromRGB(255, 205, 70)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = JAUH
	part.Parent = folder
	table.insert(kolam, { part = part, mulai = 0, dari = Vector3.zero, tujuan = nil, aktif = false })
end

local giliran = 0

function EfekKampus.koin(dari: Vector3, tujuan: BasePart)
	giliran = giliran % JUMLAH_KOIN + 1
	local k = kolam[giliran]
	k.dari = dari
	k.tujuan = tujuan
	k.mulai = os.clock()
	k.aktif = true
end

RunService.RenderStepped:Connect(function()
	local kini = os.clock()
	for _, k in kolam do
		if not k.aktif then
			continue
		end
		local t = (kini - k.mulai) / LAMA_TERBANG
		local tujuan = k.tujuan
		if t >= 1 or not tujuan or not tujuan.Parent then
			k.aktif = false
			k.part.CFrame = JAUH
			continue
		end
		-- Melengkung ke atas, lalu tersedot makin cepat ke tujuan.
		local laju = t * t
		local posisi = k.dari:Lerp(tujuan.Position, laju) + Vector3.new(0, math.sin(t * math.pi) * 4, 0)
		k.part.CFrame = CFrame.new(posisi) * CFrame.Angles(t * 9, t * 6, 0)
	end
end)

local layar: ScreenGui? = nil

function EfekKampus.pasangLayar(gui: ScreenGui)
	layar = gui
end

function EfekKampus.angka(sumber: BasePart, teks: string, warna: Color3)
	local kamera = workspace.CurrentCamera
	if not layar or not kamera then
		return
	end
	local titik = kamera:WorldToScreenPoint(sumber.Position + Vector3.new(math.random(-15, 15) / 10, 3, 0))
	if titik.Z < 0 then
		return
	end
	local label = Instance.new("TextLabel")
	label.Name = "Angka"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromOffset(titik.X, titik.Y)
	label.Size = UDim2.fromOffset(200, 40)
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	label.TextSize = 26
	label.TextColor3 = warna
	label.TextStrokeTransparency = 0.3
	label.Text = teks
	label.ZIndex = 4
	label.Parent = layar
	local info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(label, info, {
		Position = UDim2.fromOffset(titik.X, titik.Y - 70),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	task.delay(1.15, label.Destroy, label)
end

-- Suara bawaan Studio dengan nada berbeda; diganti aset final di Milestone 5.
local keluaran = Instance.new("AudioDeviceOutput")
keluaran.Parent = SoundService

local pemutar: { AudioPlayer } = {}
for i = 1, 6 do
	local p = Instance.new("AudioPlayer")
	p.Name = "SuaraKampus" .. i
	p.Asset = "rbxasset://sounds/volume_slider.ogg"
	p.Parent = SoundService
	local kabel = Instance.new("Wire")
	kabel.SourceInstance = p
	kabel.TargetInstance = keluaran
	kabel.Parent = p
	table.insert(pemutar, p)
end

local giliranSuara = 0

function EfekKampus.suara(nada: number, volume: number)
	giliranSuara = giliranSuara % #pemutar + 1
	local p = pemutar[giliranSuara]
	p.PlaybackSpeed = nada
	p.Volume = volume
	p.TimePosition = 0
	p:Play()
end

return EfekKampus
