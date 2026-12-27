--!strict
-- Semua angka penyetelan ada di sini. Ubah di sini, bukan di skrip lain.

export type JenisUpgrade = "Cetak" | "Kursi" | "Tas" | "Asisten"
export type Matkul = { nama: string, harga: number, lama: number, xp: number, level: number, warna: Color3 }
export type Upgrade = { nama: string, hargaAwal: number, pertumbuhan: number, maks: number, level: number }

local K = {}

K.MATKUL = {
	{ nama = "Bahasa", harga = 5000, lama = 3, xp = 10, level = 1, warna = Color3.fromRGB(80, 170, 255) },
	{ nama = "Kalkulus", harga = 9000, lama = 4, xp = 16, level = 2, warna = Color3.fromRGB(255, 150, 60) },
	{ nama = "Fisika", harga = 16000, lama = 6, xp = 26, level = 4, warna = Color3.fromRGB(170, 110, 240) },
} :: { Matkul }

K.UPGRADE = {
	Cetak = { nama = "Mesin Cepat", hargaAwal = 10000, pertumbuhan = 1.6, maks = 10, level = 1 },
	Kursi = { nama = "Tambah Kursi", hargaAwal = 15000, pertumbuhan = 1.8, maks = 5, level = 1 },
	Tas = { nama = "Bawa Lebih", hargaAwal = 20000, pertumbuhan = 2, maks = 4, level = 2 },
	Asisten = { nama = "Rekrut Asisten", hargaAwal = 90000, pertumbuhan = 3, maks = 3, level = 3 },
} :: { [string]: Upgrade }
K.URUTAN_UPGRADE = { "Cetak", "Kursi", "Tas", "Asisten" }

K.KURSI_AWAL = 3
K.BAWA_AWAL = 2
K.STOK_MAKS = 20
K.HARGA_KERTAS = 500
K.KERTAS_SUMBANGAN = 5 -- gratis bila dana dan kertas habis, supaya pemain tidak buntu
K.ISI_MESIN = 4 -- antrean + hasil siap per mesin

K.LAMA_JALAN = 2.5
K.LAMA_SABAR = 35
K.LAMA_BELAJAR = 5
K.LAMA_BERSIH = 0.6

K.BONUS_CEPAT = 0.25 -- bila dilayani sebelum separuh kesabaran habis
K.TAMBAHAN_COMBO = 0.1
K.COMBO_MAKS = 2
K.LAMA_COMBO = 12

K.SIKLUS_SIBUK = 90 -- detik; bagian akhirnya adalah Jam Sibuk
K.LAMA_SIBUK = 25

function K.jumlahKursi(level: number): number
	return K.KURSI_AWAL + level
end

function K.kapasitasBawa(level: number): number
	return K.BAWA_AWAL + level
end

function K.lamaCetak(matkul: number, level: number): number
	return K.MATKUL[matkul].lama * 0.88 ^ level
end

function K.jedaDatang(kursi: number, sibuk: boolean): number
	local jeda = math.max(1.6, 5.2 - 0.45 * kursi)
	return if sibuk then jeda * 0.45 else jeda
end

function K.xpButuh(level: number): number
	return math.floor(30 * 1.45 ^ (level - 1))
end

function K.harga(jenis: string, level: number): number
	local u = K.UPGRADE[jenis]
	return math.floor(u.hargaAwal * u.pertumbuhan ^ level / 500 + 0.5) * 500
end

function K.rupiah(n: number): string
	local function ringkas(nilai: number, satuan: string): string
		return (string.format("%.1f", math.floor(nilai * 10) / 10):gsub("%.0$", ""):gsub("%.", ",")) .. satuan
	end
	if n >= 1e9 then
		return "Rp" .. ringkas(n / 1e9, " M")
	elseif n >= 1e6 then
		return "Rp" .. ringkas(n / 1e6, " jt")
	elseif n >= 1000 then
		return "Rp" .. ringkas(n / 1000, " rb")
	end
	return "Rp" .. math.floor(n)
end

return K
