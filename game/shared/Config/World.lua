--!strict
-- Geometri peta: 10 petak mengapit satu Jalan Pendaftaran di sumbu X.
local W = {
	StreetHalf = 110,
	StreetWidth = 28,
	PlotHalfX = 62,
	PlotBack = -126,
	PlotFront = 34,
	Room = { x0 = -24, x1 = 24, z0 = -30, z1 = 8, h = 12 },
	Shell = { x0 = -26, x1 = 26, z0 = -32, z1 = 10 },
	Plots = {} :: { CFrame },
}
for i = 1, 10 do
	local north = i <= 5
	local col = (i - 1) % 5
	local x = -264 + col * 132
	W.Plots[i] = if north then CFrame.new(x, 0, -48) else CFrame.new(x, 0, 48) * CFrame.Angles(0, math.pi, 0)
end
W.Kasir = Vector3.new(-19, 0, 15) -- loket layanan mahasiswa
W.Slots = { Vector3.new(-19.5, 0, 20.5), Vector3.new(-15.5, 0, 20.5), Vector3.new(-23.5, 0, 20.5), Vector3.new(-11.5, 0, 20.5) }
W.Stations = { krs = Vector3.new(-9, 0, 15), modul = Vector3.new(7.5, 0, 15), stempel = Vector3.new(12, 0, 15), kopi = Vector3.new(16.5, 0, 15) } :: { [string]: Vector3 }
W.Research = Vector3.new(13, 0, 24)
W.JobBoard = Vector3.new(20, 0, 31)
W.Village = CFrame.new(446, 0, 0)
W.Drop = Vector3.new(0, 0, 33) -- titik antar paket di gerbang kampus
W.Target = Vector3.new(11, 0, 31)
W.Bench = Vector3.new(-11, 0, 31)
W.Teach = Vector3.new(0, 0, -26)
-- Posisi calon mahasiswa pada waktu t sejak muncul (dipakai server dan client).
-- cx = pusat petak yang dilewati, supaya jalan di depan pemain selalu ramai.
function W.walker(lane: number, dir: number, t: number, total: number, cx: number?): Vector3
	local a = math.clamp(t / total, 0, 1)
	return Vector3.new((cx or 0) + (-W.StreetHalf + 2 * W.StreetHalf * a) * dir, 0, lane)
end
return W
