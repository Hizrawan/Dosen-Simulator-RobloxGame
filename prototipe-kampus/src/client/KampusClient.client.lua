--!strict
-- Menggambar HUD, penanda di atas kursi dan mesin, petunjuk, dan animasi orang.
-- Tidak menghitung hasil apa pun; semuanya dibaca dari atribut yang ditulis server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local K = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("KonfigurasiKampus"))
local Efek = require(script.Parent:WaitForChild("EfekKampus"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local remoteBeli = remotes:WaitForChild("Beli") :: RemoteEvent
local remoteKejadian = remotes:WaitForChild("Kejadian") :: RemoteEvent

local player = Players.LocalPlayer
if not player:GetAttribute("Petak") then
	local tunggu = Instance.new("ScreenGui")
	tunggu.Name = "MemuatData"
	local teks = Instance.new("TextLabel")
	teks.AnchorPoint = Vector2.new(0.5, 0.5)
	teks.Position = UDim2.fromScale(0.5, 0.4)
	teks.Size = UDim2.fromOffset(260, 48)
	teks.BackgroundColor3 = Color3.fromRGB(35, 38, 52)
	teks.TextColor3 = Color3.fromRGB(255, 255, 255)
	teks.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	teks.TextSize = 18
	teks.Text = "Memuat kampusmu..."
	teks.Parent = tunggu
	tunggu.Parent = player:WaitForChild("PlayerGui")
	while not player:GetAttribute("Petak") do
		player:GetAttributeChangedSignal("Petak"):Wait()
	end
	tunggu:Destroy()
end
local petak = workspace:WaitForChild("Kampus"):WaitForChild(player:GetAttribute("Petak") :: string) :: any
local folderKursi = petak:WaitForChild("Kursi")
local folderMesin = petak:WaitForChild("Mesin")
local rak = petak:WaitForChild("RakKertas"):WaitForChild("Badan") :: BasePart

local TINTA = Color3.fromRGB(35, 38, 52)
local PUTIH = Color3.fromRGB(255, 255, 255)
local EMAS = Color3.fromRGB(255, 205, 70)
local HIJAU = Color3.fromRGB(94, 200, 120)
local MERAH = Color3.fromRGB(240, 90, 80)
local ABU = Color3.fromRGB(205, 208, 215)
local TEBAL = Font.fromEnum(Enum.Font.GothamBold)

local function angka(nama: string): number
	local v = player:GetAttribute(nama)
	return if type(v) == "number" then v else 0
end

-- HUD ------------------------------------------------------------------------

local function buat(kelas: string, induk: Instance?, sifat: { [string]: any }): any
	local i = Instance.new(kelas) :: any
	for nama, nilai in sifat do
		i[nama] = nilai
	end
	i.Parent = induk
	return i
end

local function bulat(induk: Instance, radius: number)
	buat("UICorner", induk, { CornerRadius = UDim.new(0, radius) })
end

local function label(induk: Instance?, sifat: { [string]: any }): TextLabel
	local l = buat("TextLabel", nil, {
		BackgroundTransparency = 1,
		FontFace = TEBAL,
		TextSize = 16,
		TextColor3 = PUTIH,
		Text = "",
	})
	for nama, nilai in sifat do
		(l :: any)[nama] = nilai
	end
	l.Parent = induk
	return l
end

local layar = buat("ScreenGui", nil, { Name = "HudKampus", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
Efek.pasangLayar(layar)

local dana = label(layar, {
	Name = "Dana",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 6),
	Size = UDim2.fromOffset(190, 42),
	BackgroundTransparency = 0,
	BackgroundColor3 = EMAS,
	TextColor3 = TINTA,
	TextSize = 24,
})
bulat(dana, 21)
local skalaDana = buat("UIScale", dana, {})

local petunjuk = label(layar, {
	Name = "Petunjuk",
	TextScaled = true,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 54),
	Size = UDim2.fromOffset(330, 30),
	BackgroundTransparency = 0.2,
	BackgroundColor3 = TINTA,
})
bulat(petunjuk, 15)
buat("UIPadding", petunjuk, { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) })
buat("UITextSizeConstraint", petunjuk, { MaxTextSize = 16 })

local kiri = buat("Frame", layar, {
	Name = "Info",
	Position = UDim2.fromOffset(12, 6),
	Size = UDim2.fromOffset(170, 72),
	BackgroundColor3 = TINTA,
	BackgroundTransparency = 0.2,
})
bulat(kiri, 14)
local teksLevel = label(kiri, { Name = "Level", Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Left })
local batangXp = buat("Frame", kiri, { Position = UDim2.fromOffset(12, 29), Size = UDim2.new(1, -24, 0, 8), BackgroundColor3 = Color3.fromRGB(85, 90, 110) })
bulat(batangXp, 4)
local isiXp = buat("Frame", batangXp, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = EMAS })
bulat(isiXp, 4)
local teksStok = label(kiri, { Name = "Stok", Position = UDim2.fromOffset(12, 44), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Left })

local combo = label(layar, {
	Name = "Combo",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -50),
	Size = UDim2.fromOffset(260, 30),
	TextSize = 22,
	TextColor3 = EMAS,
	TextStrokeTransparency = 0.3,
})

local bawaan = buat("Frame", layar, {
	Name = "Bawaan",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10),
	Size = UDim2.fromOffset(0, 36),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
})
buat("UIListLayout", bawaan, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center })
local kotakBawa: { TextLabel } = {}
for i = 1, K.BAWA_AWAL + K.UPGRADE.Tas.maks do
	local kotak = label(bawaan, { Name = "Kotak" .. i, LayoutOrder = i, Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 0.2, BackgroundColor3 = TINTA, TextSize = 18, Visible = false })
	bulat(kotak, 8)
	kotakBawa[i] = kotak
end

local panel = buat("Frame", layar, {
	Name = "Upgrade",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 6),
	Size = UDim2.fromOffset(176, 210),
	BackgroundTransparency = 1,
	ZIndex = 3, -- di atas penanda kursi dan mesin
})
local kisi = buat("UIGridLayout", panel, { SortOrder = Enum.SortOrder.LayoutOrder })

type TombolUpgrade = { tombol: TextButton, judul: TextLabel, harga: TextLabel }
local tombolUpgrade: { [string]: TombolUpgrade } = {}
for urutan, jenis in K.URUTAN_UPGRADE do
	local tombol = buat("TextButton", panel, { Name = jenis, LayoutOrder = urutan, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = ABU, Text = "" })
	bulat(tombol, 10)
	local function baris(y: number, ukuran: number): TextLabel
		return label(tombol, { Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, 18), TextSize = ukuran, TextColor3 = TINTA, TextXAlignment = Enum.TextXAlignment.Left })
	end
	tombolUpgrade[jenis] = { tombol = tombol, judul = baris(5, 15), harga = baris(24, 14) }
	tombol.Activated:Connect(function()
		remoteBeli:FireServer(jenis)
	end)
end

local spanduk = label(layar, {
	Name = "Spanduk",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.36),
	Size = UDim2.fromOffset(440, 52),
	BackgroundTransparency = 0.15,
	BackgroundColor3 = TINTA,
	TextScaled = true,
	TextColor3 = EMAS,
	TextStrokeTransparency = 0.1,
	ZIndex = 6,
	Visible = false,
})
bulat(spanduk, 16)
buat("UIPadding", spanduk, { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) })
buat("UITextSizeConstraint", spanduk, { MaxTextSize = 24 })
local skalaSpanduk = buat("UIScale", spanduk, {})
local nomorSpanduk = 0

local function umumkan(teks: string, warna: Color3)
	nomorSpanduk += 1
	local nomor = nomorSpanduk
	spanduk.Text = teks
	spanduk.TextColor3 = warna
	spanduk.Visible = true
	skalaSpanduk.Scale = 0.4
	TweenService:Create(skalaSpanduk, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(2.2, function()
		if nomor == nomorSpanduk then
			spanduk.Visible = false
		end
	end)
end

-- Tata letak: mendatar memakai kolom upgrade di kanan, tegak memakai kisi 2x2 di bawah petunjuk.
local function tata()
	local lebar, tinggi = layar.AbsoluteSize.X, layar.AbsoluteSize.Y
	if lebar <= 0 or tinggi <= 0 then
		return
	end
	if tinggi > lebar and lebar < 700 then
		local kolom = math.min(190, (lebar - 30) / 2)
		dana.AnchorPoint = Vector2.new(1, 0)
		dana.Position = UDim2.new(1, -12, 0, 6)
		dana.Size = UDim2.fromOffset(math.min(190, lebar - 206), 42)
		petunjuk.Position = UDim2.new(0.5, 0, 0, 86)
		petunjuk.Size = UDim2.fromOffset(math.min(330, lebar - 24), 30)
		panel.AnchorPoint = Vector2.new(0.5, 0)
		panel.Position = UDim2.new(0.5, 0, 0, 124)
		panel.Size = UDim2.fromOffset(kolom * 2 + 6, 98)
		kisi.CellSize = UDim2.fromOffset(kolom, 46)
		kisi.CellPadding = UDim2.fromOffset(6, 6)
		spanduk.Position = UDim2.new(0.5, 0, 0, 262)
		spanduk.Size = UDim2.fromOffset(math.min(440, lebar - 24), 52)
	else
		local rendah = tinggi < 420
		local tengah = lebar - 400 -- ruang di antara panel kiri dan kanan
		dana.AnchorPoint = Vector2.new(0.5, 0)
		dana.Position = UDim2.new(0.5, 0, 0, 6)
		dana.Size = UDim2.fromOffset(190, 42)
		petunjuk.Position = UDim2.new(0.5, 0, 0, 54)
		petunjuk.Size = UDim2.fromOffset(math.min(330, tengah), 30)
		panel.AnchorPoint = Vector2.new(1, 0)
		panel.Position = UDim2.new(1, -12, 0, 6)
		panel.Size = UDim2.fromOffset(176, 210)
		kisi.CellSize = UDim2.fromOffset(176, 46)
		kisi.CellPadding = UDim2.fromOffset(6, if rendah then 4 else 6)
		spanduk.Position = UDim2.fromScale(0.5, 0.36)
		spanduk.Size = UDim2.fromOffset(math.min(440, tengah), 52)
	end
end

layar.Parent = player:WaitForChild("PlayerGui")
layar:GetPropertyChangedSignal("AbsoluteSize"):Connect(tata)
tata()

-- Penanda di atas kursi dan mesin ---------------------------------------------

type Penanda = { bingkai: Frame, teks: TextLabel, isi: Frame, batang: Frame }

local function penanda(nama: string): Penanda
	local bingkai = buat("Frame", layar, { Name = nama, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(92, 34), BackgroundColor3 = PUTIH, ZIndex = -1, Visible = false }) -- di bawah HUD
	bulat(bingkai, 10)
	local teks = label(bingkai, { Size = UDim2.new(1, 0, 1, -8), TextSize = 15, TextColor3 = PUTIH })
	local batang = buat("Frame", bingkai, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -12, 0, 5), BackgroundColor3 = TINTA, BackgroundTransparency = 0.4 })
	bulat(batang, 3)
	local isi = buat("Frame", batang, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = PUTIH })
	bulat(isi, 3)
	return { bingkai = bingkai, teks = teks, isi = isi, batang = batang }
end

local function letakkan(p: Penanda, posisi: Vector3): boolean
	local kamera = workspace.CurrentCamera
	local titik = kamera:WorldToScreenPoint(posisi)
	if titik.Z <= 0 then
		p.bingkai.Visible = false
		return false
	end
	p.bingkai.Position = UDim2.fromOffset(titik.X, titik.Y)
	p.bingkai.Visible = true
	return true
end

type DataKursi = { model: Instance, dudukan: BasePart, bagian: { BasePart }, sampah: { BasePart }, penanda: Penanda }
local kursi: { DataKursi } = {}
for i = 1, K.jumlahKursi(K.UPGRADE.Kursi.maks) do
	local model = folderKursi:WaitForChild("Kursi" .. i)
	local data: DataKursi = { model = model, dudukan = model:WaitForChild("Dudukan"), bagian = {}, sampah = {}, penanda = penanda("PenandaKursi" .. i) }
	for _, b in model:GetChildren() do
		table.insert(if b.Name == "Sampah" then data.sampah else data.bagian, b)
	end
	local function perbarui()
		local status = model:GetAttribute("Status")
		for _, b in data.bagian do
			b.Transparency = if status == "Terkunci" then 0.8 else 0
		end
		for _, b in data.sampah do
			b.Transparency = if status == "Berantakan" then 0 else 1
		end
	end
	model:GetAttributeChangedSignal("Status"):Connect(perbarui)
	perbarui()
	kursi[i] = data
end

type DataMesin = { model: Instance, badan: BasePart, prompt: ProximityPrompt, penanda: Penanda }
local mesin: { DataMesin } = {}
for m in K.MATKUL do
	local model = folderMesin:WaitForChild("Mesin" .. m)
	local badan = model:WaitForChild("Badan") :: BasePart
	mesin[m] = { model = model, badan = badan, prompt = badan:WaitForChild("Cetak") :: ProximityPrompt, penanda = penanda("PenandaMesin" .. m) }
end
local promptRak = rak:WaitForChild("Isi") :: ProximityPrompt
promptRak.Enabled = true -- hanya di klien pemilik; pemain lain melihatnya mati

local function sisaWaktu(model: Instance, awal: string, akhir: string): number
	local a, b = model:GetAttribute(awal), model:GetAttribute(akhir)
	if type(a) ~= "number" or type(b) ~= "number" or b <= a then
		return 0
	end
	return math.clamp((b - workspace:GetServerTimeNow()) / (b - a), 0, 1)
end

local function gambarPenanda()
	for _, k in kursi do
		local p = k.penanda
		local status = k.model:GetAttribute("Status")
		if status == "Menunggu" then
			local matkul = K.MATKUL[k.model:GetAttribute("Matkul") :: number]
			local sisa = sisaWaktu(k.model, "Mulai", "Sampai")
			p.teks.Text = matkul.nama
			p.bingkai.BackgroundColor3 = matkul.warna
			p.batang.Visible = true
			p.isi.Size = UDim2.fromScale(sisa, 1)
			p.isi.BackgroundColor3 = if sisa > 0.5 then HIJAU elseif sisa > 0.25 then EMAS else MERAH
			local goyang = if sisa < 0.25 then math.sin(os.clock() * 25) * 0.15 else 0
			letakkan(p, k.dudukan.Position + Vector3.new(goyang, 5.6, 0))
		elseif status == "Belajar" then
			p.teks.Text = "Belajar..."
			p.bingkai.BackgroundColor3 = HIJAU
			p.batang.Visible = true
			p.isi.Size = UDim2.fromScale(1 - sisaWaktu(k.model, "Mulai", "Sampai"), 1)
			p.isi.BackgroundColor3 = PUTIH
			letakkan(p, k.dudukan.Position + Vector3.new(0, 5.6, 0))
		elseif status == "Berantakan" then
			p.teks.Text = "Bersihkan"
			p.bingkai.BackgroundColor3 = Color3.fromRGB(120, 125, 140)
			p.batang.Visible = false
			letakkan(p, k.dudukan.Position + Vector3.new(0, 3.6, 0))
		else
			p.bingkai.Visible = false
		end
	end

	local level = angka("Level")
	for m, data in mesin do
		local p = data.penanda
		local matkul = K.MATKUL[m]
		local buka = level >= matkul.level
		data.prompt.Enabled = buka
		local antre = (data.model:GetAttribute("Antre") or 0) :: number
		local siap = (data.model:GetAttribute("Siap") or 0) :: number
		local posisi = data.badan.Position + Vector3.new(0, 4.9, 0)
		p.batang.Visible = antre > 0
		if not buka then
			p.teks.Text = "Level " .. matkul.level
			p.bingkai.BackgroundColor3 = TINTA
			letakkan(p, posisi)
		elseif siap > 0 or antre > 0 then
			p.teks.Text = if siap > 0 then `Siap {siap}` else "Mencetak"
			p.bingkai.BackgroundColor3 = if siap > 0 then HIJAU else matkul.warna
			p.isi.Size = UDim2.fromScale(1 - sisaWaktu(data.model, "Mulai", "Selesai"), 1)
			p.isi.BackgroundColor3 = PUTIH
			letakkan(p, posisi)
		else
			p.bingkai.Visible = false
		end
	end
end

-- Orang berjalan --------------------------------------------------------------

type Pejalan = { model: Model, mulai: number, tiba: boolean }
local pejalan: { [Model]: Pejalan } = {}
local function tambahPejalan(m: Instance)
	if m:IsA("Model") then
		pejalan[m] = { model = m, mulai = 0, tiba = false }
	end
end
CollectionService:GetInstanceAddedSignal("Pejalan"):Connect(tambahPejalan)
CollectionService:GetInstanceRemovedSignal("Pejalan"):Connect(function(m)
	pejalan[m :: Model] = nil :: any
end)
for _, m in CollectionService:GetTagged("Pejalan") do
	tambahPejalan(m)
end

local function gerakkanOrang()
	local kini = workspace:GetServerTimeNow()
	for m, p in pejalan do
		local mulai, dari, ke, lama = m:GetAttribute("Mulai"), m:GetAttribute("Dari"), m:GetAttribute("Ke"), m:GetAttribute("Lama")
		if type(mulai) ~= "number" or typeof(dari) ~= "Vector3" or typeof(ke) ~= "Vector3" or type(lama) ~= "number" or not m.PrimaryPart then
			continue
		end
		if mulai ~= p.mulai then
			p.mulai = mulai
			p.tiba = false
		end
		if p.tiba then
			continue
		end
		local t = math.clamp((kini - mulai) / lama, 0, 1)
		if t >= 1 then
			p.tiba = true
			m:PivotTo(CFrame.new(ke))
		else
			local arah = (ke - dari) * Vector3.new(1, 0, 1)
			local posisi = dari:Lerp(ke, t) + Vector3.new(0, math.abs(math.sin(kini * 11)) * 0.35, 0)
			m:PivotTo(if arah.Magnitude > 0.1 then CFrame.lookAt(posisi, posisi + arah) else CFrame.new(posisi))
		end
	end
end

-- Materi yang dibawa, terlihat di tangan ---------------------------------------

local tumpukan: { Part } = {}
for i = 1, #kotakBawa do
	local b = Instance.new("Part")
	b.Name = "MateriDibawa"
	b.Size = Vector3.new(1.6, 0.35, 1.2)
	b.Material = Enum.Material.SmoothPlastic
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.Transparency = 1
	b.Parent = workspace
	tumpukan[i] = b
end

local bawa: { number } = {}
local function bacaBawa()
	table.clear(bawa)
	for v in string.gmatch((player:GetAttribute("Bawa") or "") :: string, "%d+") do
		table.insert(bawa, tonumber(v) :: number)
	end
	local muat = K.kapasitasBawa(angka("UpTas"))
	for i, kotak in kotakBawa do
		local m = bawa[i]
		kotak.Visible = i <= muat
		kotak.Text = if m then K.MATKUL[m].nama:sub(1, 1) else ""
		kotak.BackgroundColor3 = if m then K.MATKUL[m].warna else TINTA
		tumpukan[i].Transparency = if m then 0 else 1
		if m then
			tumpukan[i].Color = K.MATKUL[m].warna
		end
	end
end
player:GetAttributeChangedSignal("Bawa"):Connect(bacaBawa)
player:GetAttributeChangedSignal("UpTas"):Connect(bacaBawa)

local function akarKarakter(): BasePart?
	local karakter = player.Character
	return karakter and karakter:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Kejadian dari server --------------------------------------------------------

type Kejadian = { jenis: string, kursi: number?, jumlah: number?, matkul: number? }
remoteKejadian.OnClientEvent:Connect(function(daftar: { Kejadian })
	local akar = akarKarakter()
	for _, k in daftar do
		local dudukan = if k.kursi then kursi[k.kursi].dudukan else nil
		if k.jenis == "bayar" and dudukan then
			Efek.angka(dudukan, "+" .. K.rupiah(k.jumlah or 0), EMAS)
			Efek.suara(1.5, 0.7)
			if akar then
				for n = 1, 4 do
					task.delay(n * 0.05, Efek.koin, dudukan.Position + Vector3.new(0, 2, 0), akar)
				end
			end
			skalaDana.Scale = 1.15
			TweenService:Create(skalaDana, TweenInfo.new(0.3), { Scale = 1 }):Play()
		elseif k.jenis == "kabur" and dudukan then
			Efek.angka(dudukan, "Kabur!", MERAH)
			Efek.suara(0.5, 0.8)
		elseif k.jenis == "layani" then
			Efek.suara(1 + 0.6 * (angka("Combo") - 1), 0.6)
		elseif k.jenis == "siap" then
			Efek.suara(2, 0.35)
		elseif k.jenis == "cetak" or k.jenis == "ambil" or k.jenis == "bersih" then
			Efek.suara(1.2, 0.3)
		elseif k.jenis == "stok" then
			Efek.angka(rak, `+{k.jumlah} kertas`, PUTIH)
			Efek.suara(1.2, 0.5)
		elseif k.jenis == "upgrade" then
			if akar then
				Efek.angka(akar, "Upgrade!", HIJAU)
			end
			Efek.suara(1.8, 0.8)
		elseif k.jenis == "level" then
			local teks = `LEVEL {k.jumlah}!`
			for _, m in K.MATKUL do
				if m.level == k.jumlah then
					teks = `LEVEL {k.jumlah}! {m.nama} terbuka`
				end
			end
			umumkan(teks, EMAS)
			Efek.suara(1, 1)
			task.delay(0.12, Efek.suara, 1.4, 1)
			task.delay(0.24, Efek.suara, 1.9, 1)
		end
	end
end)

player:GetAttributeChangedSignal("Sibuk"):Connect(function()
	if player:GetAttribute("Sibuk") then
		umumkan("JAM SIBUK! Mahasiswa berdatangan", Color3.fromRGB(255, 140, 80))
		Efek.suara(0.8, 1)
	end
end)

-- Panel -----------------------------------------------------------------------

local function gambarPanel()
	local uang, level = angka("Dana"), angka("Level")
	teksLevel.Text = "Level " .. level
	isiXp.Size = UDim2.fromScale(math.clamp(angka("Xp") / K.xpButuh(math.max(1, level)), 0, 1), 1)
	local stok = angka("Stok")
	teksStok.Text = `Kertas {stok}/{K.STOK_MAKS}`
	teksStok.TextColor3 = if stok <= 5 then MERAH else PUTIH
	for jenis, t in tombolUpgrade do
		local u = K.UPGRADE[jenis]
		local punya = angka("Up" .. jenis)
		t.judul.Text = `{u.nama} {punya}/{u.maks}`
		if punya >= u.maks then
			t.harga.Text = "Maksimal"
			t.tombol.BackgroundColor3 = ABU
		elseif level < u.level then
			t.harga.Text = "Terbuka di level " .. u.level
			t.tombol.BackgroundColor3 = ABU
		else
			local harga = K.harga(jenis, punya)
			t.harga.Text = K.rupiah(harga)
			t.tombol.BackgroundColor3 = if uang >= harga then HIJAU else ABU
		end
	end
end

-- Petunjuk --------------------------------------------------------------------

local ujung = Instance.new("Attachment")
local garis = Instance.new("Beam")
garis.Width0 = 0.9
garis.Width1 = 0.9
garis.FaceCamera = true
garis.LightInfluence = 0
garis.Color = ColorSequence.new(EMAS)
garis.Transparency = NumberSequence.new(0.35)
garis.Attachment1 = ujung
garis.Enabled = false
garis.Parent = workspace
ujung.Parent = rak

local function pasangKarakter(karakter: Model)
	local akar = karakter:WaitForChild("HumanoidRootPart", 15)
	if akar then
		local pangkal = Instance.new("Attachment")
		pangkal.Position = Vector3.new(0, -2.4, 0)
		pangkal.Parent = akar
		garis.Attachment0 = pangkal
	end
end
player.CharacterAdded:Connect(pasangKarakter)
if player.Character then
	task.spawn(pasangKarakter, player.Character)
end

local function arahkan(teks: string, target: BasePart?)
	petunjuk.Text = teks
	petunjuk.Visible = teks ~= ""
	if target then
		ujung.Parent = target
	end
	garis.Enabled = target ~= nil
end

local function perbaruiPetunjuk()
	local menunggu: { [number]: number } = {}
	local antarKe: BasePart? = nil
	local kotor: BasePart? = nil
	local pertama: number? = nil
	local palingMepet = math.huge
	for _, k in kursi do
		local status = k.model:GetAttribute("Status")
		if status == "Menunggu" then
			local m = k.model:GetAttribute("Matkul") :: number
			local sampai = k.model:GetAttribute("Sampai") :: number
			menunggu[m] = (menunggu[m] or 0) + 1
			if table.find(bawa, m) and sampai < palingMepet then
				antarKe = k.dudukan
				palingMepet = sampai
			end
			pertama = pertama or m
		elseif status == "Berantakan" then
			kotor = kotor or k.dudukan
		end
	end

	if antarKe then
		return arahkan("Antar materi ke mahasiswa", antarKe)
	end
	if angka("Stok") == 0 then
		return arahkan("Kertas habis! Isi di rak", rak)
	end
	for m, data in mesin do
		if menunggu[m] and (data.model:GetAttribute("Siap") or 0) :: number > 0 then
			return arahkan("Ambil materi yang sudah jadi", data.badan)
		end
	end
	for m, jumlah in menunggu do
		local model = mesin[m].model
		if jumlah > ((model:GetAttribute("Antre") or 0) :: number) + ((model:GetAttribute("Siap") or 0) :: number) then
			return arahkan(`Cetak materi {K.MATKUL[m].nama}`, mesin[m].badan)
		end
	end
	if angka("Dilayani") > 0 and angka("UpCetak") + angka("UpKursi") == 0 and angka("Dana") >= K.harga("Cetak", 0) then
		return arahkan("Beli upgrade di kanan atas", nil)
	end
	if kotor then
		return arahkan("Dekati meja untuk membersihkan", kotor)
	end
	if pertama then
		return arahkan("Tunggu cetakan selesai", nil)
	end
	return arahkan("", nil)
end

-- Putaran gambar --------------------------------------------------------------

local danaTampil = 0
local jeda = 0
bacaBawa()
RunService.RenderStepped:Connect(function(dt)
	local uang = angka("Dana")
	danaTampil += (uang - danaTampil) * math.min(1, dt * 10)
	if math.abs(uang - danaTampil) < 50 then
		danaTampil = uang
	end
	dana.Text = K.rupiah(danaTampil)

	local sisa = angka("ComboSampai") - workspace:GetServerTimeNow()
	local pengali = angka("Combo")
	combo.Visible = pengali > 1 and sisa > 0
	if combo.Visible then
		combo.Text = string.format("Combo x%.1f  (%d)", pengali, math.ceil(sisa))
	end

	local akar = akarKarakter()
	if akar then
		for i in bawa do
			tumpukan[i].CFrame = akar.CFrame * CFrame.new(0, -0.4 + i * 0.4, -1.5)
		end
	end

	gerakkanOrang()
	gambarPenanda()

	jeda += dt
	if jeda >= 0.15 then
		jeda = 0
		gambarPanel()
		perbaruiPetunjuk()
	end
end)
