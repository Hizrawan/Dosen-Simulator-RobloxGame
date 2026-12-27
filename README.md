# Dosen Simulator

Prototipe balok polos dengan loop bergaya Warung Simulator: mahasiswa datang, minta mata kuliah, pemain mencetak dan mengantar materi, dibayar, lalu membeli upgrade.

Versi sebelumnya (kelas, riset, pengabdian, jabatan) ada di riwayat git, commit `57070cb`. Jangan sinkronkan proyek ini ke place versi lama (`100199362691612`), karena skrip dan datanya berbeda.

## Menjalankan

```sh
rojo build -o build/DosenSimulatorKampus.rbxlx   # lalu buka di Roblox Studio
```

`rojo serve` memakai port 34898. Sambungkan hanya ke place kosong atau place game ini.

## Isi

- `src/shared/KonfigurasiKampus.lua`: semua angka penyetelan
- `src/server/LogikaKampus.lua`: aturan permainan, tanpa Instance
- `src/server/SimpanData.lua`: simpan data dengan kunci sesi
- `src/server/KampusServer.server.lua`: petak per pemain, prompt, dan pembelian
- `src/client`: HUD, penanda, petunjuk, dan efek
- `models`: petak kampus dan lantai dunia, hasil ekspor dari Studio

## Status

- Sudah diuji di Studio: loop utama, tampilan HP, 3 pemain sekaligus, simpan data dengan penyimpanan tiruan.
- Belum diuji: DataStore asli, server penuh 8 pemain, HP sungguhan.
- Data disimpan di DataStore `DataPemain` (`DataPemain_Studio` saat di Studio).
- Batas pemain yang dirancang: 8. Atur di pengaturan place saat menerbitkan.
