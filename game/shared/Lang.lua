--!strict
-- Indonesia bahasa utama, Inggris tersedia sejak rilis.
local L = { en = false }
function L.t(id: string, en: string): string
	return if L.en then en else id
end
function L.pick(pair: { string }): string
	return if L.en then pair[2] else pair[1]
end
local SUF_ID = { { 1e15, " Kd" }, { 1e12, " T" }, { 1e9, " M" }, { 1e6, " jt" }, { 1e3, " rb" } }
local SUF_EN = { { 1e15, "Q" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
function L.num(n: number): string
	for _, s in if L.en then SUF_EN else SUF_ID do
		if n >= (s[1] :: number) * (if s[1] == 1e3 then 10 else 1) then
			local v = n / (s[1] :: number)
			local str = if v >= 100 then string.format("%d", v) elseif v >= 10 then string.format("%.1f", v) else string.format("%.2f", v)
			if string.find(str, "%.") then
				str = (string.gsub((string.gsub(str, "0+$", "")), "%.$", ""))
			end
			return (if L.en then str else (string.gsub(str, "%.", ","))) .. (s[2] :: string)
		end
	end
	if n < 10 and n % 1 > 0.05 then
		local str = string.format("%.1f", n)
		return if L.en then str else (string.gsub(str, "%.", ","))
	end
	local str = string.format("%d", n)
	if n >= 1000 then
		str = string.sub(str, 1, -4) .. (if L.en then "," else ".") .. string.sub(str, -3)
	end
	return str
end
function L.rp(n: number): string
	return "Rp" .. L.num(n)
end
function L.time(s: number): string
	s = math.max(0, math.floor(s))
	return string.format("%d:%02d", s // 60, s % 60)
end
return L
