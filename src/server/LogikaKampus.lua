--!strict
-- Aturan kampus tanpa ketergantungan ke Instance, supaya bisa diuji dan disimulasikan.
-- Semua waktu memakai detik dari jam yang sama (parameter `kini`).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local K = require(ReplicatedStorage.Shared.KonfigurasiKampus)

export type Kursi = {
	status: string, -- Kosong, Datang, Menunggu, Belajar, Berantakan
	id: number, -- nomor mahasiswa, berganti tiap tamu
	matkul: number,
	mulai: number,
	sampai: number,
	bayar: number,
	dipesan: boolean, -- sudah diambil asisten
}
export type Mesin = { antre: number, siap: number, mulai: number, selesai: number }
export type Asisten = { tugas: string, kursi: number, id: number, matkul: number, sampai: number }
export type Kejadian = { jenis: string, kursi: number?, jumlah: number?, asisten: number?, matkul: number? }
export type Keadaan = {
	awal: number,
	dana: number,
	stok: number,
	level: number,
	xp: number,
	upgrade: { [string]: number },
	combo: number,
	comboSampai: number,
	kursi: { Kursi },
	mesin: { Mesin },
	bawa: { number },
	asisten: { Asisten },
	datang: number,
	nomor: number,
	dilayani: number,
	kabur: number,
	kejadian: { Kejadian }, -- dikosongkan oleh pemanggil setelah dibaca
}

-- Yang disimpan. Mahasiswa, antrean mesin, dan combo sengaja tidak ikut.
export type Data = {
	dana: number,
	stok: number,
	level: number,
	xp: number,
	upgrade: { [string]: number },
	dilayani: number,
	kabur: number,
}

local L = {}

local function kursiBaru(): Kursi
	return { status = "Kosong", id = 0, matkul = 1, mulai = 0, sampai = 0, bayar = 0, dipesan = false }
end

function L.baru(kini: number): Keadaan
	local s: Keadaan = {
		awal = kini,
		dana = 0,
		stok = K.STOK_MAKS,
		level = 1,
		xp = 0,
		upgrade = { Cetak = 0, Kursi = 0, Tas = 0, Asisten = 0 },
		combo = 1,
		comboSampai = 0,
		kursi = {},
		mesin = {},
		bawa = {},
		asisten = {},
		datang = kini + 0.5,
		nomor = 0,
		dilayani = 0,
		kabur = 0,
		kejadian = {},
	}
	for _ = 1, K.KURSI_AWAL do
		table.insert(s.kursi, kursiBaru())
	end
	for _ in K.MATKUL do
		table.insert(s.mesin, { antre = 0, siap = 0, mulai = 0, selesai = 0 })
	end
	return s
end

function L.ekspor(s: Keadaan): Data
	-- Kertas yang sudah dicetak dan bayaran yang sedang berjalan dikembalikan, supaya keluar tidak merugikan.
	local stok, dana = s.stok + #s.bawa, s.dana
	for _, mesin in s.mesin do
		stok += mesin.antre + mesin.siap
	end
	for _, a in s.asisten do
		if a.tugas == "Cetak" or a.tugas == "Antar" then
			stok += 1
		end
	end
	for _, k in s.kursi do
		if k.status == "Belajar" then
			dana += k.bayar
		end
	end
	return {
		dana = dana,
		stok = math.min(K.STOK_MAKS, stok),
		level = s.level,
		xp = s.xp,
		upgrade = table.clone(s.upgrade),
		dilayani = s.dilayani,
		kabur = s.kabur,
	}
end

local function bilangan(nilai: any, bawaan: number, min: number, maks: number): number
	if type(nilai) ~= "number" or nilai ~= nilai then
		return bawaan
	end
	return math.clamp(math.floor(nilai), min, maks)
end

-- Nilai yang hilang atau di luar batas diganti, supaya penyetelan ulang angka tidak merusak data lama.
function L.impor(kini: number, data: any): Keadaan
	local s = L.baru(kini)
	s.dana = bilangan(data.dana, 0, 0, 1e15)
	s.stok = bilangan(data.stok, K.STOK_MAKS, 0, K.STOK_MAKS)
	s.level = bilangan(data.level, 1, 1, 999)
	s.xp = bilangan(data.xp, 0, 0, K.xpButuh(s.level) - 1)
	s.dilayani = bilangan(data.dilayani, 0, 0, 1e15)
	s.kabur = bilangan(data.kabur, 0, 0, 1e15)
	local upgrade = if type(data.upgrade) == "table" then data.upgrade else {}
	for jenis, u in K.UPGRADE do
		s.upgrade[jenis] = bilangan(upgrade[jenis], 0, 0, u.maks)
	end
	for _ = 1, s.upgrade.Kursi do
		table.insert(s.kursi, kursiBaru())
	end
	for _ = 1, s.upgrade.Asisten do
		table.insert(s.asisten, { tugas = "Diam", kursi = 1, id = 0, matkul = 1, sampai = kini + 0.5 })
	end
	return s
end

local function catat(s: Keadaan, k: Kejadian)
	table.insert(s.kejadian, k)
end

function L.sibuk(s: Keadaan, kini: number): boolean
	return (kini - s.awal) % K.SIKLUS_SIBUK >= K.SIKLUS_SIBUK - K.LAMA_SIBUK
end

local function tambahXp(s: Keadaan, jumlah: number)
	s.xp += jumlah
	while s.xp >= K.xpButuh(s.level) do
		s.xp -= K.xpButuh(s.level)
		s.level += 1
		catat(s, { jenis = "level", jumlah = s.level })
	end
end

local function mulaiBelajar(k: Kursi, kini: number, pengali: number)
	local separuh = k.mulai + (k.sampai - k.mulai) / 2
	local bonus = if kini <= separuh then 1 + K.BONUS_CEPAT else 1
	k.bayar = math.floor(K.MATKUL[k.matkul].harga * bonus * pengali)
	k.status = "Belajar"
	k.dipesan = false
	k.mulai = kini
	k.sampai = kini + K.LAMA_BELAJAR
end

local function langkahKursi(s: Keadaan, kini: number, acak: Random)
	if kini >= s.datang then
		local kosong = {}
		for i, k in s.kursi do
			if k.status == "Kosong" then
				table.insert(kosong, i)
			end
		end
		if #kosong > 0 then
			local terbuka = 0
			for _, m in K.MATKUL do
				if s.level >= m.level then
					terbuka += 1
				end
			end
			local i = kosong[acak:NextInteger(1, #kosong)]
			local k = s.kursi[i]
			s.nomor += 1
			k.id = s.nomor
			k.matkul = acak:NextInteger(1, terbuka)
			k.status = "Datang"
			k.dipesan = false
			k.mulai = kini
			k.sampai = kini + K.LAMA_JALAN
			catat(s, { jenis = "datang", kursi = i })
		end
		s.datang = kini + K.jedaDatang(#s.kursi, L.sibuk(s, kini))
	end

	for i, k in s.kursi do
		if kini < k.sampai then
			continue
		end
		if k.status == "Datang" then
			k.status = "Menunggu"
			k.mulai = kini
			k.sampai = kini + K.LAMA_SABAR
		elseif k.status == "Menunggu" then
			k.status = "Kosong"
			s.kabur += 1
			s.combo = 1
			catat(s, { jenis = "kabur", kursi = i })
		elseif k.status == "Belajar" then
			k.status = "Berantakan"
			s.dana += k.bayar
			s.dilayani += 1
			catat(s, { jenis = "bayar", kursi = i, jumlah = k.bayar })
			tambahXp(s, K.MATKUL[k.matkul].xp)
		end
	end
end

local function langkahMesin(s: Keadaan, kini: number)
	for m, mesin in s.mesin do
		if mesin.antre > 0 and kini >= mesin.selesai then
			mesin.antre -= 1
			mesin.siap += 1
			catat(s, { jenis = "siap", matkul = m })
			if mesin.antre > 0 then
				mesin.mulai = kini
				mesin.selesai = kini + K.lamaCetak(m, s.upgrade.Cetak)
			end
		end
	end
end

local function kursiUntukAsisten(s: Keadaan): (number?, string?)
	local terpilih: number? = nil
	if s.stok > 0 then
		for i, k in s.kursi do
			if k.status == "Menunggu" and not k.dipesan and (not terpilih or k.mulai < s.kursi[terpilih].mulai) then
				terpilih = i
			end
		end
	end
	if terpilih then
		return terpilih, "Cetak"
	end
	for i, k in s.kursi do
		if k.status == "Berantakan" and not k.dipesan then
			return i, "Bersih"
		end
	end
	return nil, nil
end

local function langkahAsisten(s: Keadaan, kini: number)
	for nomor, a in s.asisten do
		if kini < a.sampai then
			continue
		end
		local k = s.kursi[a.kursi]
		if a.tugas == "Cetak" then
			a.tugas = "Antar"
			a.sampai = kini + 1.8
			catat(s, { jenis = "asisten", asisten = nomor })
			continue
		elseif a.tugas == "Antar" then
			if k.id == a.id and k.status == "Menunggu" then
				mulaiBelajar(k, kini, 1)
				catat(s, { jenis = "layani", kursi = a.kursi })
			else
				s.stok = math.min(K.STOK_MAKS, s.stok + 1) -- sudah dilayani pemain; kertas kembali
			end
		elseif a.tugas == "Bersih" then
			if k.status == "Berantakan" then
				k.status = "Kosong"
				k.dipesan = false
			end
		end

		local i, tugas = kursiUntukAsisten(s)
		if i and tugas then
			local tujuan = s.kursi[i]
			tujuan.dipesan = true
			a.tugas = tugas
			a.kursi = i
			a.id = tujuan.id
			a.matkul = tujuan.matkul
			if tugas == "Cetak" then
				s.stok -= 1
				a.sampai = kini + 1.5 + K.lamaCetak(tujuan.matkul, s.upgrade.Cetak)
			else
				a.sampai = kini + 1.8 + K.LAMA_BERSIH
			end
			catat(s, { jenis = "asisten", asisten = nomor })
		else
			a.tugas = "Diam"
			a.sampai = kini + 0.4
		end
	end
end

function L.langkah(s: Keadaan, kini: number, acak: Random)
	if s.combo > 1 and kini >= s.comboSampai then
		s.combo = 1
	end
	langkahMesin(s, kini)
	langkahKursi(s, kini, acak)
	langkahAsisten(s, kini)
end

-- Aksi pemain ----------------------------------------------------------------

function L.cetak(s: Keadaan, m: number, kini: number): boolean
	local mesin = s.mesin[m]
	if not mesin or s.level < K.MATKUL[m].level or s.stok < 1 or mesin.antre + mesin.siap >= K.ISI_MESIN then
		return false
	end
	s.stok -= 1
	if mesin.antre == 0 then
		mesin.mulai = kini
		mesin.selesai = kini + K.lamaCetak(m, s.upgrade.Cetak)
	end
	mesin.antre += 1
	return true
end

function L.ambil(s: Keadaan, m: number): number
	local mesin = s.mesin[m]
	local jumlah = math.min(mesin.siap, K.kapasitasBawa(s.upgrade.Tas) - #s.bawa)
	for _ = 1, jumlah do
		mesin.siap -= 1
		table.insert(s.bawa, m)
	end
	return math.max(0, jumlah)
end

function L.layani(s: Keadaan, i: number, kini: number): boolean
	local k = s.kursi[i]
	if not k or k.status ~= "Menunggu" then
		return false
	end
	local posisi = table.find(s.bawa, k.matkul)
	if not posisi then
		return false
	end
	table.remove(s.bawa, posisi)
	if kini < s.comboSampai then
		s.combo = math.min(K.COMBO_MAKS, s.combo + K.TAMBAHAN_COMBO)
	end
	s.comboSampai = kini + K.LAMA_COMBO
	mulaiBelajar(k, kini, s.combo)
	catat(s, { jenis = "layani", kursi = i })
	return true
end

function L.bersihkan(s: Keadaan, i: number): boolean
	local k = s.kursi[i]
	if not k or k.status ~= "Berantakan" then
		return false
	end
	k.status = "Kosong"
	k.dipesan = false
	catat(s, { jenis = "bersih", kursi = i })
	return true
end

function L.isiStok(s: Keadaan): number
	local butuh = K.STOK_MAKS - s.stok
	local jumlah = math.min(butuh, math.floor(s.dana / K.HARGA_KERTAS))
	if jumlah == 0 and s.stok == 0 then
		s.stok = K.KERTAS_SUMBANGAN
		return K.KERTAS_SUMBANGAN
	end
	s.stok += jumlah
	s.dana -= jumlah * K.HARGA_KERTAS
	return jumlah
end

function L.beli(s: Keadaan, jenis: string, kini: number): boolean
	local u = K.UPGRADE[jenis]
	if not u then
		return false
	end
	local level = s.upgrade[jenis]
	local harga = K.harga(jenis, level)
	if level >= u.maks or s.level < u.level or s.dana < harga then
		return false
	end
	s.dana -= harga
	s.upgrade[jenis] = level + 1
	if jenis == "Kursi" then
		table.insert(s.kursi, kursiBaru())
	elseif jenis == "Asisten" then
		table.insert(s.asisten, { tugas = "Diam", kursi = 1, id = 0, matkul = 1, sampai = kini + 0.5 })
	end
	catat(s, { jenis = "upgrade" })
	return true
end

return L
