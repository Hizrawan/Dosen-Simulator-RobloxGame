--!strict
-- Aturan penempatan benda; dipakai client (pratinjau) dan server (validasi).
local Items = require(script.Parent.Config.Items)
local W = require(script.Parent.Config.World)
local E = require(script.Parent.Config.Economy)
local Campus = require(script.Parent.Config.Campus)
export type Placed = { itemId: string, x: number, z: number, rot: number }
type Rect = { x0: number, z0: number, x1: number, z1: number }
local R = {}
R.Reserved = {
	{ x0 = -10, x1 = 10, z0 = -30, z1 = -22 }, -- area mengajar
	{ x0 = -2, x1 = 2, z0 = -22, z1 = 8 }, -- lorong pintu ke kursi
	{ x0 = -4, x1 = 4, z0 = 8, z1 = 34 }, -- jalan masuk
	{ x0 = -12, x1 = 20, z0 = 10, z1 = 18 }, -- meja layanan
	{ x0 = 8, x1 = 18, z0 = 20, z1 = 28 }, -- meja riset
	{ x0 = -18, x1 = 24, z0 = 28, z1 = 34 }, -- papan target & bangku tunggu
	{ x0 = -26, x1 = -9, z0 = 11, z1 = 25 }, -- loket
} :: { Rect }
R.Zones = {} :: { Rect } -- gedung di luar gedung utama
for _, z in Campus.Zones do
	if z.id ~= "utama" then
		table.insert(R.Zones, { x0 = z.x - z.hx - 1, x1 = z.x + z.hx + 1, z0 = z.z - z.hz - 1, z1 = z.z + z.hz + 3 })
	end
end
R.Blocks = {} :: { { rect: Rect, layer: string, id: string } } -- benda tycoon di gedung utama dan halaman
local function hit(a: Rect, b: Rect): boolean
	return a.x0 < b.x1 - 0.01 and b.x0 < a.x1 - 0.01 and a.z0 < b.z1 - 0.01 and b.z0 < a.z1 - 0.01
end
local function inside(a: Rect, b: any): boolean
	return a.x0 >= b.x0 and a.x1 <= b.x1 and a.z0 >= b.z0 and a.z1 <= b.z1
end
function R.rect(item: any, x: number, z: number, rot: number): Rect
	local w, d = item.w, item.d
	if rot % 2 == 1 then
		w, d = d, w
	end
	return { x0 = x - w, x1 = x + w, z0 = z - d, z1 = z + d }
end
for _, n in Campus.Nodes do
	local item = Items.ById[n.model]
	if item and item.layer ~= "fix" and not n.upper then
		for _, a in n.at do
			if (a[4] or 0) > 0 then
				continue -- berdiri di atas panggung atau danau
			end
			local it = { w = item.w * n.scale, d = item.d * n.scale }
			table.insert(R.Blocks, { rect = R.rect(it, a[1], a[2], a[3]), layer = if n.wall then "wall" elseif n.ceil then "ceil" else item.layer, id = n.id })
		end
	end
end
-- Menempelkan titik bebas ke petak 2 stud (dan ke dinding untuk benda dinding).
function R.snap(item: any, x: number, z: number, rot: number): (number, number, number)
	local room = W.Room
	if item.layer == "wall" then
		local dl, dr, db = x - room.x0, room.x1 - x, z - room.z0
		if db <= dl and db <= dr then
			rot, z = 0, room.z0 + item.d
		elseif dl <= dr then
			rot, x = 1, room.x0 + item.d
		else
			rot, x = 3, room.x1 - item.d
		end
	end
	local w, d = item.w, item.d
	if rot % 2 == 1 then
		w, d = d, w
	end
	local sx = math.round((x - w) / 2) * 2 + w
	local sz = math.round((z - d) / 2) * 2 + d
	return sx, sz, rot
end
local function region(item: any, r: Rect): boolean
	if inside(r, W.Room) then
		return true
	end
	if item.kind == "seat" or item.kind == "wall" or item.layer == "ceil" or item.layer == "wall" then
		return false
	end
	local plot = { x0 = -W.PlotHalfX, x1 = W.PlotHalfX, z0 = W.PlotBack, z1 = W.PlotFront }
	return inside(r, plot) and not hit(r, W.Shell :: any)
end
-- skip = indeks benda yang sedang dipindah
function R.check(layout: { Placed }, itemId: string, x: number, z: number, rot: number, skip: number?): (boolean, string)
	local item = Items.ById[itemId]
	if not item or item.layer == "fix" or item.kind == "upgrade" then
		return false, "item"
	end
	if x ~= x or z ~= z or rot % 1 ~= 0 or rot < 0 or rot > 3 then
		return false, "angka"
	end
	local sx, sz, sr = R.snap(item, x, z, rot)
	if sx ~= x or sz ~= z or sr ~= rot then
		return false, "petak"
	end
	local r = R.rect(item, x, z, rot)
	if not region(item, r) then
		return false, "luar"
	end
	if item.layer == "floor" then
		for _, z0 in R.Reserved do
			if hit(r, z0) then
				return false, "jalur"
			end
		end
		for _, z0 in R.Zones do
			if hit(r, z0) then
				return false, "luar"
			end
		end
	elseif item.layer == "wall" and hit(r, { x0 = -8, x1 = 8, z0 = -30, z1 = -28 }) then
		return false, "papan"
	end
	for _, b in R.Blocks do
		if b.layer == item.layer and hit(r, b.rect) then
			return false, "tumpuk"
		end
	end
	if not skip and #layout >= E.MaxPlacedItems then
		return false, "penuh"
	end
	for i, p in layout do
		if i ~= skip then
			local o = Items.ById[p.itemId]
			if o and o.layer == item.layer and hit(r, R.rect(o, p.x, p.z, p.rot)) then
				return false, "tumpuk"
			end
		end
	end
	return true, ""
end
R.SeatSpots = {} :: { { number } }
for _, z in { -20, -16, -12, -8, -4, 0 } do
	for _, x in { -4, 4, -10, 10, -16, 16 } do
		table.insert(R.SeatSpots, { x, z })
	end
end
function R.placeSeat(layout: { Placed }): Placed?
	for _, s in R.SeatSpots do
		if R.check(layout, "seat", s[1], s[2], 0) then
			return { itemId = "seat", x = s[1], z = s[2], rot = 0 }
		end
	end
	for z = -20, 6, 2 do
		for x = -22, 22, 2 do
			if R.check(layout, "seat", x, z, 0) then
				return { itemId = "seat", x = x, z = z, rot = 0 }
			end
		end
	end
	return nil
end
return R
