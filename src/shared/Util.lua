--!strict
local Util = {}

function Util.deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in pairs(value :: any) do
		copy[k] = Util.deepCopy(v)
	end
	return copy :: any
end

function Util.shuffle<T>(list: { T }): { T }
	local out = table.clone(list)
	for i = #out, 2, -1 do
		local j = math.random(1, i)
		out[i], out[j] = out[j], out[i]
	end
	return out
end

function Util.formatNumber(n: number): string
	local negative = n < 0
	local s = tostring(math.floor(math.abs(n) + 0.5))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	if negative then
		return "-" .. formatted
	end
	return formatted
end

function Util.formatMoney(n: number): string
	return "Rp" .. Util.formatNumber(n)
end

function Util.comma(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return formatted
end

function Util.clamp(n: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, n))
end

function Util.round(n: number): number
	return math.floor(n + 0.5)
end

function Util.uid(): string
	return string.format("%d_%d", os.time(), math.random(100000, 999999))
end

return Util
