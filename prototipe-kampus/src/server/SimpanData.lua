--!strict
-- Simpan dan muat data pemain. Satu server memegang data seorang pemain pada satu waktu
-- (kunci sesi), dan data yang gagal dimuat tidak pernah ditimpa dengan data baru.
--
-- Isi tiap kunci: { versi, data, sesi = { id, waktu }?, terakhir }

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local VERSI = 1
local PERCOBAAN = 5 -- jeda 1, 2, 4, 8 detik; muat di batas waktu penutupan server
local KEDALUWARSA = 150 -- detik; kunci dari server yang mati boleh diambil alih
local PERCOBAAN_KUNCI = 6
local JEDA_KUNCI = 5

-- Isi saat bentuk data berubah: MIGRASI[1] mengubah data versi 1 menjadi versi 2, dan seterusnya.
local MIGRASI: { [number]: (any) -> any } = {}

export type Toko = { UpdateAsync: (self: any, kunci: string, ubah: (any) -> (any, { number }?)) -> any }
export type Profil = { kunci: string, userId: number, id: string }
export type StatusMuat = "ok" | "terkunci" | "gagal" | "rusak" | "versi"
export type StatusSimpan = "ok" | "hilang" | "gagal"
export type Penyimpan = {
	muat: (userId: number) -> (StatusMuat, Profil?, any),
	simpan: (profil: Profil, data: any, lepas: boolean) -> StatusSimpan,
}

local Simpan = {}

-- Penyimpanan di memori untuk Studio. Isinya hilang saat Play berhenti.
function Simpan.tokoTiruan(): Toko
	local isi: { [string]: string } = {}
	return {
		isi = isi,
		UpdateAsync = function(_self: any, kunci: string, ubah: (any) -> (any, { number }?)): any
			local lama = isi[kunci]
			local baru = ubah(if lama then HttpService:JSONDecode(lama) else nil)
			if baru ~= nil then
				isi[kunci] = HttpService:JSONEncode(baru)
			end
			return baru
		end,
	} :: any
end

-- `kini` dan `tunggu` bisa diganti saat pengujian.
function Simpan.buat(toko: Toko, kini: (() -> number)?, tunggu: ((number) -> ())?): Penyimpan
	local jam = kini or os.time
	local jeda = tunggu or function(detik: number)
		task.wait(detik)
	end

	local function perbarui(kunci: string, ubah: (any) -> (any, { number }?)): boolean
		for percobaan = 1, PERCOBAAN do
			local ok, galat = pcall(toko.UpdateAsync, toko, kunci, ubah)
			if ok then
				return true
			end
			warn(`[SimpanData] {kunci} percobaan {percobaan}/{PERCOBAAN} gagal: {galat}`)
			if percobaan < PERCOBAAN then
				jeda(2 ^ (percobaan - 1))
			end
		end
		return false
	end

	local function klaim(profil: Profil): (StatusMuat, any)
		local status: StatusMuat = "gagal"
		local data: any = nil
		local ok = perbarui(profil.kunci, function(isi: any): (any, { number }?)
			data = nil
			if isi == nil then
				isi = { versi = VERSI }
			elseif type(isi) ~= "table" or type(isi.versi) ~= "number" then
				status = "rusak"
				return nil
			elseif isi.versi > VERSI then
				status = "versi" -- ditulis server yang lebih baru; jangan diturunkan
				return nil
			end
			local sesi = isi.sesi
			if sesi and sesi.id ~= profil.id and jam() - sesi.waktu < KEDALUWARSA then
				status = "terkunci"
				return nil
			end
			while isi.versi < VERSI do
				if isi.data ~= nil then
					isi.data = MIGRASI[isi.versi](isi.data)
				end
				isi.versi += 1
			end
			isi.sesi = { id = profil.id, waktu = jam() }
			status = "ok"
			data = isi.data
			return isi, { profil.userId }
		end)
		return if ok then status else "gagal", data
	end

	local penyimpan = {}

	-- data nil dengan status "ok" berarti pemain baru.
	function penyimpan.muat(userId: number): (StatusMuat, Profil?, any)
		local profil: Profil = { kunci = "Pemain_" .. userId, userId = userId, id = HttpService:GenerateGUID(false) }
		for percobaan = 1, PERCOBAAN_KUNCI do
			local status, data = klaim(profil)
			if status == "ok" then
				return status, profil, data
			elseif status ~= "terkunci" then
				return status, nil, nil
			end
			if percobaan < PERCOBAAN_KUNCI then
				jeda(JEDA_KUNCI) -- server lama mungkin masih menyimpan
			end
		end
		return "terkunci", nil, nil
	end

	-- "hilang" berarti server lain sudah memegang data ini, jadi tidak ada yang ditulis.
	function penyimpan.simpan(profil: Profil, data: any, lepas: boolean): StatusSimpan
		local status: StatusSimpan = "hilang"
		local ok = perbarui(profil.kunci, function(isi: any): (any, { number }?)
			if type(isi) ~= "table" or not isi.sesi or isi.sesi.id ~= profil.id then
				-- Percobaan sebelumnya bisa saja berhasil walau jawabannya galat.
				status = if lepas and type(isi) == "table" and isi.terakhir == profil.id then "ok" else "hilang"
				return nil
			end
			isi.data = data
			if lepas then
				isi.sesi = nil
				isi.terakhir = profil.id
			else
				isi.sesi.waktu = jam()
			end
			status = "ok"
			return isi, { profil.userId }
		end)
		return if ok then status else "gagal"
	end

	return penyimpan
end

-- Studio memakai toko terpisah supaya uji coba tidak menyentuh data pemain sungguhan,
-- dan turun ke toko tiruan bila place belum terbit atau akses API Studio mati.
function Simpan.tokoUtama(): Toko
	if not RunService:IsStudio() then
		return DataStoreService:GetDataStore("DataPemain") :: any
	end
	local ok, hasil = pcall(function()
		local toko = DataStoreService:GetDataStore("DataPemain_Studio")
		toko:GetAsync("cek")
		return toko
	end)
	if ok then
		return hasil :: any
	end
	warn(`[SimpanData] Memakai penyimpanan sementara di Studio, data hilang saat Play berhenti. Sebab: {hasil}`)
	return Simpan.tokoTiruan()
end

return Simpan
