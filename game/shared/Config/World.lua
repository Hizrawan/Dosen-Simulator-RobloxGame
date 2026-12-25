--!strict
-- Geometri peta: 8 petak mengapit satu Jalan Pendaftaran di sumbu X.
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
for i = 1, 8 do
	local north = i <= 4
	local col = (i - 1) % 4
	local x = -198 + col * 132
	W.Plots[i] = if north then CFrame.new(x, 0, -48) else CFrame.new(x, 0, 48) * CFrame.Angles(0, math.pi, 0)
end
W.SeatPad = Vector3.new(-9, 0, 15)
W.Kasir = Vector3.new(-19, 0, 15) -- loket pembayaran
W.KasirPad = Vector3.new(-19, 0, 21.5)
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
