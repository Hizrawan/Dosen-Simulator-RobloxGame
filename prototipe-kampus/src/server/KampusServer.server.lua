--!strict
-- Setiap pemain mendapat satu petak kampus. Semua hasil dihitung di sini; klien hanya
-- mengirim niat beli, sedangkan prompt dan jarak diperiksa server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local K = require(ReplicatedStorage.Shared.KonfigurasiKampus)
local Logika = require(script.Parent.LogikaKampus)
local SimpanData = require(script.Parent.SimpanData)

local remoteBeli = ReplicatedStorage.Remotes.Beli
local remoteKejadian = ReplicatedStorage.Remotes.Kejadian
local templat = ServerStorage.TemplatKampus

local LANGKAH = 0.1
local JARAK_PETAK = 64
local JARAK_AMBIL = 7.5
local JARAK_KURSI = 6
local BATAS_BELI = 10 -- per detik
local LAMA_PULANG = 2.5
local JEDA_SIMPAN = 60 -- detik; harus jauh di bawah KEDALUWARSA di SimpanData
local BATAS_TUTUP = 25 -- Roblox memberi sekitar 30 detik saat server ditutup

local PESAN_MUAT: { [string]: string } = {
	terkunci = "Datamu masih disimpan di server lain. Coba masuk lagi sebentar lagi.",
	versi = "Server ini versi lama. Coba masuk lagi.",
	gagal = "Datamu gagal dimuat. Kemajuanmu aman, coba masuk lagi sebentar lagi.",
	rusak = "Datamu tidak terbaca. Kemajuanmu tidak ditimpa, hubungi pembuat game.",
}

type Petak = {
	nomor: number,
	model: Model,
	s: Logika.Keadaan,
	profil: SimpanData.Profil,
	simpanBerikut: number,
	tamu: { [number]: Model }, -- per kursi
	asisten: { Model },
	bersih: { [number]: number }, -- lama pemain berdiri di dekat kursi berantakan
	kuota: number,
	mulai: number?,
	bayarPertama: boolean,
	upgradePertama: boolean,
}

local petak: { [Player]: Petak } = {}
local terpakai: { [number]: boolean } = {}
local acak = Random.new()
local penyimpan = SimpanData.buat(SimpanData.tokoUtama())
local memuat: { [Player]: boolean } = {}
local menyimpan = 0 -- simpanan terakhir yang belum selesai

local kampus = Instance.new("Folder")
kampus.Name = "Kampus"
kampus.Parent = workspace

local function kini(): number
	return workspace:GetServerTimeNow()
end

local function catat(player: Player, p: Petak, pesan: string)
	local lama = if p.mulai then os.clock() - p.mulai else 0
	print(string.format("[Playtest] %s, detik %.0f: %s", player.Name, lama, pesan))
end

local function bagian(induk: Instance, nama: string, ukuran: Vector3, posisi: Vector3, warna: Color3): Part
	local b = Instance.new("Part")
	b.Name = nama
	b.Size = ukuran
	b.Position = posisi
	b.Color = warna
	b.Material = Enum.Material.SmoothPlastic
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.Parent = induk
	return b
end

local KULIT = { Color3.fromRGB(141, 85, 36), Color3.fromRGB(198, 134, 66), Color3.fromRGB(224, 172, 105), Color3.fromRGB(241, 194, 125) }

-- Orang balok. Klien menganimasikan jalannya dari atribut Dari, Ke, Mulai, Lama.
local function orang(p: Petak, nama: string, baju: Color3, topi: Color3?): Model
	local m = Instance.new("Model")
	m.Name = nama
	local badan = bagian(m, "Badan", Vector3.new(1.9, 2.6, 1.2), Vector3.new(0, 1.3, 0), baju)
	bagian(m, "Kepala", Vector3.new(1.3, 1.3, 1.3), Vector3.new(0, 3.3, 0), KULIT[acak:NextInteger(1, #KULIT)])
	if topi then
		bagian(m, "Topi", Vector3.new(1.9, 0.25, 1.9), Vector3.new(0, 4.1, 0), topi)
	end
	m.PrimaryPart = badan
	badan.PivotOffset = CFrame.new(0, -1.3, 0) -- titik pijak di kaki
	return m
end

local function jalan(m: Model, dari: Vector3, ke: Vector3, lama: number)
	m:SetAttribute("Dari", dari)
	m:SetAttribute("Ke", ke)
	m:SetAttribute("Lama", lama)
	m:SetAttribute("Mulai", kini()) -- terakhir: klien memakai ini sebagai tanda jalan baru
	m:PivotTo(CFrame.new(ke))
end

local function dudukan(p: Petak, i: number): Vector3
	local kursi = p.model:FindFirstChild("Kursi") :: Instance
	local d = (kursi:FindFirstChild("Kursi" .. i) :: Instance):FindFirstChild("Dudukan") :: BasePart
	return d.Position + Vector3.new(0, 0.2, 0)
end

local function gerbang(p: Petak): Vector3
	return p.model:GetPivot():PointToWorldSpace(Vector3.new(acak:NextNumber(-22, 22), 0.1, 30))
end

local function depanMesin(p: Petak, m: number, geser: number): Vector3
	local badan = (p.model:FindFirstChild("Mesin") :: any)["Mesin" .. m].Badan :: BasePart
	return Vector3.new(badan.Position.X + geser, 1, badan.Position.Z + 4)
end

local function pulangkan(p: Petak, i: number)
	local m = p.tamu[i]
	if m then
		p.tamu[i] = nil :: any
		jalan(m, dudukan(p, i), gerbang(p), LAMA_PULANG)
		task.delay(LAMA_PULANG + 0.2, m.Destroy, m)
	end
end

local function tampilkanKursi(p: Petak)
	local folder = p.model:FindFirstChild("Kursi") :: Instance
	for _, km in folder:GetChildren() do
		local i = tonumber(km.Name:match("%d+")) :: number
		local k = p.s.kursi[i]
		km:SetAttribute("Status", if k then k.status else "Terkunci")
		if k then
			km:SetAttribute("Matkul", k.matkul)
			km:SetAttribute("Mulai", k.mulai)
			km:SetAttribute("Sampai", k.sampai)
		end
	end
end

local function salin(player: Player, p: Petak)
	local s = p.s
	player:SetAttribute("Dana", s.dana)
	player:SetAttribute("Stok", s.stok)
	player:SetAttribute("Level", s.level)
	player:SetAttribute("Xp", s.xp)
	player:SetAttribute("Combo", s.combo)
	player:SetAttribute("ComboSampai", s.comboSampai)
	player:SetAttribute("Bawa", table.concat(s.bawa, ","))
	player:SetAttribute("Dilayani", s.dilayani)
	player:SetAttribute("Sibuk", Logika.sibuk(s, kini()))
	for jenis, level in s.upgrade do
		player:SetAttribute("Up" .. jenis, level)
	end
	local mesin = p.model:FindFirstChild("Mesin") :: any
	for m, data in s.mesin do
		local model = mesin["Mesin" .. m] :: Model
		model:SetAttribute("Antre", data.antre)
		model:SetAttribute("Siap", data.siap)
		model:SetAttribute("Mulai", data.mulai)
		model:SetAttribute("Selesai", data.selesai)
	end
	tampilkanKursi(p)
end

local function gerakkanAsisten(p: Petak, nomor: number)
	local a = p.s.asisten[nomor]
	local m = p.asisten[nomor]
	if not m then
		m = orang(p, "Asisten" .. nomor, Color3.fromRGB(40, 160, 110), Color3.fromRGB(25, 60, 50))
		m:SetAttribute("Ke", depanMesin(p, 1, nomor * 2))
		CollectionService:AddTag(m, "Pejalan")
		m.Parent = p.model:FindFirstChild("Orang")
		p.asisten[nomor] = m
	end
	local dari = m:GetAttribute("Ke") :: Vector3
	local ke = if a.tugas == "Cetak"
		then depanMesin(p, a.matkul, nomor - 2)
		else dudukan(p, a.kursi) * Vector3.new(1, 0, 1) + Vector3.new(2.4, 1, -1.5)
	jalan(m, dari, ke, 1.5)
end

local function prosesKejadian(player: Player, p: Petak)
	if #p.s.kejadian == 0 then
		return
	end
	for _, k in p.s.kejadian do
		local i = k.kursi
		if k.jenis == "datang" and i then
			local m = orang(p, "Tamu", Color3.fromHSV(acak:NextNumber(), 0.55, 0.9))
			p.tamu[i] = m
			jalan(m, gerbang(p), dudukan(p, i), K.LAMA_JALAN)
			CollectionService:AddTag(m, "Pejalan")
			m.Parent = p.model:FindFirstChild("Orang")
		elseif (k.jenis == "bayar" or k.jenis == "kabur") and i then
			pulangkan(p, i)
			if k.jenis == "bayar" and not p.bayarPertama then
				p.bayarPertama = true
				catat(player, p, "bayaran pertama")
			end
		elseif k.jenis == "asisten" and k.asisten then
			gerakkanAsisten(p, k.asisten)
		elseif k.jenis == "level" then
			catat(player, p, "level " .. tostring(k.jumlah))
		end
	end
	remoteKejadian:FireClient(player, p.s.kejadian)
	p.s.kejadian = {}
end

local function akarKarakter(player: Player): BasePart?
	local karakter = player.Character
	return karakter and karakter:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function jarakDatar(a: Vector3, b: Vector3): number
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end

-- Ambil, layani, dan bersihkan terjadi otomatis saat pemain mendekat.
local function sentuhSekitar(player: Player, p: Petak)
	local akar = akarKarakter(player)
	if not akar then
		return
	end
	local posisi = akar.Position
	for m in p.s.mesin do
		if p.s.mesin[m].siap > 0 and jarakDatar(posisi, depanMesin(p, m, 0)) < JARAK_AMBIL then
			if Logika.ambil(p.s, m) > 0 then
				table.insert(p.s.kejadian, { jenis = "ambil", matkul = m })
			end
		end
	end
	for i, k in p.s.kursi do
		if jarakDatar(posisi, dudukan(p, i)) < JARAK_KURSI then
			if k.status == "Menunggu" then
				Logika.layani(p.s, i, kini())
			elseif k.status == "Berantakan" then
				p.bersih[i] = (p.bersih[i] or 0) + LANGKAH
				if p.bersih[i] >= K.LAMA_BERSIH then
					p.bersih[i] = 0
					Logika.bersihkan(p.s, i)
				end
			end
		else
			p.bersih[i] = 0
		end
	end
end

local function simpanTerakhir(profil: SimpanData.Profil, data: any)
	menyimpan += 1
	local ok, status = pcall(penyimpan.simpan, profil, data, true)
	menyimpan -= 1
	if not ok or status ~= "ok" then
		warn(`[SimpanData] simpanan terakhir {profil.kunci}: {status}`)
	end
end

local function simpanBerkala(player: Player, p: Petak)
	local status = penyimpan.simpan(p.profil, Logika.ekspor(p.s), false)
	if status == "hilang" and petak[player] == p then
		player:Kick("Datamu dibuka di server lain.")
	end
end

local function masuk(player: Player)
	if petak[player] or memuat[player] then
		return
	end
	memuat[player] = true
	local status, profil, data = penyimpan.muat(player.UserId)
	memuat[player] = nil
	if status ~= "ok" or not profil then
		player:Kick(PESAN_MUAT[status])
		return
	end
	if not player:IsDescendantOf(Players) then
		simpanTerakhir(profil, data) -- keluar saat memuat: lepas kunci, data tidak berubah
		return
	end

	local nomor = 1
	while terpakai[nomor] do
		nomor += 1
	end
	terpakai[nomor] = true

	-- Petak berselang-seling ke kanan dan kiri jalan: 0, 1, -1, 2, -2, ...
	local kolom = math.floor(nomor / 2) * (if nomor % 2 == 0 then 1 else -1)
	local model = templat:Clone()
	model.Name = "Petak" .. nomor
	model:PivotTo(templat:GetPivot() + Vector3.new(kolom * JARAK_PETAK, 0, 0))
	local papanNama = (model :: any).PapanNama.SurfaceGui.Nama :: TextLabel
	papanNama.Text = "KAMPUS " .. string.upper(player.DisplayName)
	model.Parent = kampus

	local p: Petak = {
		nomor = nomor,
		model = model,
		s = if data then Logika.impor(kini(), data) else Logika.baru(kini()),
		profil = profil,
		simpanBerikut = os.clock() + acak:NextNumber(0.5, 1) * JEDA_SIMPAN,
		tamu = {},
		asisten = {},
		bersih = {},
		kuota = BATAS_BELI,
		bayarPertama = data ~= nil, -- catatan playtest hanya untuk pemain baru
		upgradePertama = data ~= nil,
	}
	petak[player] = p

	for m in K.MATKUL do
		local prompt = (model :: any).Mesin["Mesin" .. m].Badan.Cetak :: ProximityPrompt
		prompt.Triggered:Connect(function(pemicu)
			if pemicu == player and Logika.cetak(p.s, m, kini()) then
				table.insert(p.s.kejadian, { jenis = "cetak", matkul = m })
			end
		end)
	end
	local isi = (model :: any).RakKertas.Badan.Isi :: ProximityPrompt
	isi.Triggered:Connect(function(pemicu)
		if pemicu == player then
			local jumlah = Logika.isiStok(p.s)
			if jumlah > 0 then
				table.insert(p.s.kejadian, { jenis = "stok", jumlah = jumlah })
			end
		end
	end)

	salin(player, p)
	player:SetAttribute("Petak", model.Name)

	local function tempatkan(karakter: Model)
		karakter:WaitForChild("HumanoidRootPart", 10)
		task.wait() -- biarkan Roblox menaruh karakter di SpawnLocation dulu
		if karakter.Parent and petak[player] == p then
			karakter:PivotTo((model :: any).Muncul.CFrame)
		end
	end
	player.CharacterAdded:Connect(tempatkan)
	if player.Character then
		task.spawn(tempatkan, player.Character)
	end

	-- Kampus baru buka setelah perangkat pemain selesai memuat.
	local function cekSiap()
		if not p.mulai and player.Presence == Enum.PlayerPresence.Connected then
			p.mulai = os.clock()
			p.s.awal = kini()
			p.s.datang = kini() + 1
		end
	end
	player:GetPropertyChangedSignal("Presence"):Connect(cekSiap)
	cekSiap()
end

local function keluar(player: Player)
	local p = petak[player]
	if p then
		catat(player, p, `keluar. Level {p.s.level}, dilayani {p.s.dilayani}, kabur {p.s.kabur}`)
		petak[player] = nil -- hentikan permainan dulu, baru ambil keadaan terakhir
		terpakai[p.nomor] = nil :: any
		p.model:Destroy()
		simpanTerakhir(p.profil, Logika.ekspor(p.s))
	end
end

Players.PlayerAdded:Connect(masuk)
Players.PlayerRemoving:Connect(keluar)
for _, player in Players:GetPlayers() do
	task.spawn(masuk, player)
end

game:BindToClose(function()
	for player in table.clone(petak) do
		task.spawn(keluar, player)
	end
	local batas = os.clock() + BATAS_TUTUP
	while (menyimpan > 0 or next(memuat)) and os.clock() < batas do
		task.wait(0.1)
	end
end)

remoteBeli.OnServerEvent:Connect(function(player: Player, jenis: unknown)
	local p = petak[player]
	if not p or type(jenis) ~= "string" or p.kuota < 1 then
		return
	end
	p.kuota -= 1
	if Logika.beli(p.s, jenis, kini()) and not p.upgradePertama then
		p.upgradePertama = true
		catat(player, p, "upgrade pertama: " .. jenis)
	end
end)

local sisa = 0
RunService.Heartbeat:Connect(function(dt)
	sisa = math.min(sisa + dt, 0.5)
	while sisa >= LANGKAH do
		sisa -= LANGKAH
		for player, p in petak do
			p.kuota = math.min(BATAS_BELI, p.kuota + BATAS_BELI * LANGKAH)
			if os.clock() >= p.simpanBerikut then
				p.simpanBerikut = os.clock() + JEDA_SIMPAN
				task.spawn(simpanBerkala, player, p)
			end
			if p.mulai then
				Logika.langkah(p.s, kini(), acak)
				sentuhSekitar(player, p)
				prosesKejadian(player, p)
				salin(player, p)
			end
		end
	end
end)
