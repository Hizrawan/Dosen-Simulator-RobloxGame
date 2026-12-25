# Dosen Simulator

Simulator karier dosen dan kampus untuk Roblox, dari `GDD Dosen Simulator.docx` dengan arah baru: bangun kampus dari ruko sampai internasional sambil naik jabatan sampai Guru Besar.

## Kegiatan pemain

| Kegiatan | Isi | KUM |
|---|---|---|
| Mengajar | Kelas 45 detik; mempercepat riset | 1-3 |
| Layanan mahasiswa | Ambil barang di meja, antar ke antrean loket | 0,2 |
| Penelitian | Berjalan saat offline, lalu menjawab reviewer | 8-40 |
| Pengabdian | 8 tugas di Desa Binaan + target bersama satu server | 6 |
| Kerja sampingan | Kurir, les privat, narasumber | 2 |

Semua angka karier ada di `game/shared/Config/Academic.lua`, syarat akreditasi di `game/shared/Config/Economy.lua`.

## Penting: jangan tertukar dengan game lain

| | Dosen Simulator |
|---|---|
| Port Rojo | **34899** (bukan 34872, port itu dipakai project Nightfall/RAX) |
| Place ID | **100199362691612** |

`default.project.json` memakai `servePlaceIds`, jadi Rojo menolak sinkron ke place lain.

```sh
cd ~/Documents/project/dosensim
rojo serve            # lalu Connect ke localhost:34899 di plugin Rojo
```

## Isi

- `game/shared` data, rumus, model & animasi hasil Blender
- `game/server` semua keputusan ekonomi; client hanya mengirim niat
- `game/client` HUD, kelas, Mode Tata, efek
- `tools/blender` sumber model (`models.txt`), animasi, audio, dan antrean render satu per satu
- `assets` berkas .blend, .glb, .ogg, dan pratinjau
- `src` versi lama, tidak dipakai lagi

## Tes

```sh
lune run tests/run.luau logika
lune run tests/run.luau aktif
lune run tests/run.luau santai
lune run tests/run.luau karier   # simulasi jabatan per hari
```

## Sebelum rilis

1. Game Settings > Security: aktifkan *Studio Access to API Services* untuk menguji penyimpanan.
2. Buat gamepass dan produk di Creator Dashboard, isi `id` di `game/shared/Config/Shop.lua`. Selama `id = 0`, toko menampilkan "Segera hadir".
3. Game Settings > Places: set jumlah pemain server ke **10** (peta punya 10 petak kampus).
