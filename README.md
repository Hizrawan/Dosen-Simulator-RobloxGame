# 🎓 Dosen Simulator — Kampus Nusantara

Game Roblox bergaya **simulator + tycoon** hasil adaptasi dari GDD *Dosen Simulator*.
Pemain berperan sebagai dosen baru: mengajar, konsultasi mahasiswa, rapat, riset,
lalu membangun kampus pribadi dari Akademi hingga Universitas.

- **Experience (Studio cloud):** place `100199362691612` · universe `10792691763`
- **Repo:** https://github.com/Hizrawan/Dosen-Simulator-RobloxGame

## Fitur

| Sistem | Keterangan |
| --- | --- |
| **Mengajar** | 12 studi kasus kelas, 4 soal acak per sesi, timer 15 detik/soal, gaji + XP + reputasi sesuai akurasi. |
| **Konsultasi & Rapat** | Skenario pilihan ganda dengan reward berbeda sesuai jawaban. |
| **Riset** | 3 topik (Literasi Digital, AI untuk UMKM, Ketahanan Pangan): kumpul data → analisis → tulis → review 15 detik → publikasi. |
| **Perpustakaan** | Baca referensi untuk XP + Poin Riset (RP). |
| **Kantin** | Kopi, Gorengan, Nasi Padang untuk memulihkan energi. |
| **Karier** | 5 skill (Teaching, Research, Communication, Administration, Leadership), 8 pangkat dosen, poin skill dari naik level. |
| **Misi** | 10 quest berurutan dengan reward uang, XP, reputasi, RP. |
| **Tycoon Kampus** | Beli lahan (Rp500), bangun 8 jenis fasilitas di 8 petak, upgrade hingga Level 3, rekrut Dosen/Staf Admin, buka 3 program studi, promosi kampus, naik jenjang Akademi → Sekolah Tinggi → Institut → Universitas. |
| **Siklus ekonomi** | Pendapatan kuliah + biaya operasional tiap 12 detik, mahasiswa baru masuk otomatis. |
| **Papan peringkat** | Leaderboard global (OrderedDataStore) di dunia + HUD. |
| **Penyimpanan** | DataStore `DosenSimulator_Data_v1` dengan skema berversi, validasi, `pcall`, dan fallback in-memory saat API Studio tidak aktif. |

Semua reward, ekonomi, penempatan bangunan, dan progres **otoritatif di server**
(`RemoteFunction` `ReplicatedStorage.Remotes.DoAction`). UI dibuat responsif untuk
**PC dan mobile** (layout kompak di layar < 760×480, target sentuh besar, dukungan safe area).

## Kontrol

- **PC:** `WASD` bergerak · `Spasi` lompat · `E` berinteraksi dengan prompt dunia
- **Mobile:** joystick kiri + tombol lompat + tombol prompt interaksi
- **HUD:** tombol Kampus / Karier / Riset / Misi (kanan atas), `❔` membuka panduan + Toko, kartu misi kiri bawah dengan tombol klaim.
- **Lokasi prompt di dunia:** Ruang Kelas A (mengajar), Kantor Dosen (konsultasi), Ruang Rapat (rapat), Lab Riset (riset), Perpustakaan (baca), Kantin Nusantara (beli makanan), Portal Kampus (ke lahan pribadi), Papan Peringkat, Bu Rina (panduan).

## Struktur Proyek

```
default.project.json          # Mapping Rojo
src/
  shared/
    Config.lua                # Semua data game: soal, skenario, riset, toko, quest, fasilitas, tier
    CampusMath.lua            # Perhitungan ekonomi kampus & syarat naik jenjang
    Util.lua                  # Helper umum
  server/
    Main.server.lua           # Remote, aksi, siklus 1 detik, autosave, prompt dunia
    DataService.lua           # DataStore + validasi + fallback
    CampusService.lua         # Lahan pemain, teleport, pembangunan visual
    LeaderboardService.lua    # OrderedDataStore leaderboard
    WorldBuilder.lua          # Kampus utama statis + builder lahan/fasilitas
  client/
    Main.client.lua           # Entry UI, remote handler, ticker, modal
    Hud.lua / Panel.lua       # HUD & kerangka panel responsif
    CampusTab.lua / Panels.lua# Isi tab Kampus/Karier/Riset/Misi/Toko/Panduan
    Modals.lua                # Welcome, aktivitas mengajar/konsultasi/rapat, konfirmasi
    Theme.lua / Widgets.lua / Ctx.lua
```

## Menjalankan / Mengembangkan

1. Install [Rojo](https://rojo.space) 7.8+ dan Roblox Studio.
2. Dari root repo:
   ```bash
   rojo serve default.project.json --port 34872
   ```
3. Buka place `100199362691612` di Studio, buka plugin Rojo → Connect (localhost:34872).
4. Untuk mengubah dunia statis (kampus utama), jalankan di Command Bar (Edit mode):
   ```lua
   local clone = game.ServerScriptService.WorldBuilder:Clone()
   clone.Parent = game.ServerScriptService
   require(clone).BuildStaticWorld()
   clone:Destroy()
   ```
5. Simpan & publish. Untuk DataStore/leaderboard di Studio: *Game Settings → Security → Enable Studio Access to API Services* (di production publish otomatis aktif).

> Jika aset di `StarterPlayerScripts` / `ServerScriptService` terduplikasi setelah sync ulang, hapus duplikat tersebut; struktur yang benar: `StarterPlayerScripts` berisi `Main, Theme, Widgets, Ctx, CampusTab, Panels, Modals, Hud, Panel`.

## Catatan Balance

- Biaya lahan kampus: **Rp500** (diturunkan dari 600 agar pemain bisa langsung membangun Ruang Kelas Rp800 setelah misi awal).
- Mengajar membutuhkan 20 energi, konsultasi 10, rapat 15; energi pulih otomatis +1 tiap 5 detik.
