# Dosen Simulator

Simulator kampus + tycoon untuk Roblox, sesuai `GDD Dosen Simulator.docx`.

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
```

## Sebelum rilis

1. Game Settings > Security: aktifkan *Studio Access to API Services* untuk menguji penyimpanan.
2. Buat gamepass dan produk di Creator Dashboard, isi `id` di `game/shared/Config/Shop.lua`. Selama `id = 0`, toko menampilkan "Segera hadir".
