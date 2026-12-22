--!strict
-- Optional global leaderboard using OrderedDataStore. Every remote call is pcall-protected
-- and the board silently keeps its placeholders when the DataStore is unavailable.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local LeaderboardService = {}
local store: OrderedDataStore? = nil
pcall(function()
	store = DataStoreService:GetOrderedDataStore(Config.LEADERBOARD_NAME)
end)

local nameCache: { [string]: string } = {}

local function scoreOf(data: any): number
	local students = if data.campus and data.campus.owned then math.min(data.campus.students or 0, 999) else 0
	local rep = math.min(data.rep or 0, 999)
	return (data.level or 1) * 1000000 + rep * 1000 + students
end

function LeaderboardService.publish(player: Player, data: any)
	if not store then
		return
	end
	local ok, err = pcall(function()
		(store :: OrderedDataStore):SetAsync("User_" .. tostring(player.UserId), scoreOf(data))
	end)
	if not ok then
		warn("[DosenSimulator] Leaderboard publish failed: " .. tostring(err))
	end
end

local function boardGui(): SurfaceGui?
	local world = workspace:FindFirstChild("DosenWorld")
	if not world then
		return nil
	end
	local board = world:FindFirstChild("Board", true)
	if board then
		local gui = board:FindFirstChild("LeaderboardSurface")
		if gui and gui:IsA("SurfaceGui") then
			return gui
		end
	end
	return nil
end

local function setRow(index: number, text: string, color: Color3?)
	local gui = boardGui()
	if not gui then
		return
	end
	local row = gui:FindFirstChild("Row" .. tostring(index))
	if row and row:IsA("TextLabel") then
		row.Text = text
		if color then
			row.TextColor3 = color
		end
	end
end

function LeaderboardService.refresh()
	if not store then
		return
	end
	local ok, pages = pcall(function()
		return (store :: OrderedDataStore):GetSortedAsync(false, 5)
	end)
	if not ok or not pages then
		return
	end
	local okPage, entries = pcall(function()
		return pages:GetCurrentPage()
	end)
	if not okPage or type(entries) ~= "table" then
		return
	end

	local medals = { "🥇", "🥈", "🥉", "4.", "5." }
	local rowColors = {
		Color3.fromRGB(255, 209, 102),
		Color3.fromRGB(214, 222, 234),
		Color3.fromRGB(226, 160, 104),
		Color3.fromRGB(247, 243, 232),
		Color3.fromRGB(247, 243, 232),
	}

	for i = 1, 5 do
		local entry = entries[i]
		if entry == nil then
			setRow(i, medals[i] .. "  —", rowColors[i])
		else
			local key = tostring(entry.key)
			local name = nameCache[key]
			if not name then
				local userId = tonumber(string.match(key, "%d+") or "")
				if userId then
					local okName, fetched = pcall(function()
						return Players:GetNameFromUserIdAsync(userId)
					end)
					name = if okName and type(fetched) == "string" then fetched else "Dosen"
				else
					name = "Dosen"
				end
				nameCache[key] = name
			end
			local value = tonumber(entry.value) or 0
			local lv = math.floor(value / 1000000)
			local rep = math.floor((value % 1000000) / 1000)
			local shown = if #name > 13 then string.sub(name, 1, 12) .. "…" else name
			setRow(i, medals[i] .. " " .. shown .. "  Lv" .. lv .. " • Rep" .. rep, rowColors[i])
		end
	end
end

function LeaderboardService.init()
	task.spawn(function()
		task.wait(2)
		LeaderboardService.refresh()
		while true do
			task.wait(45)
			LeaderboardService.refresh()
		end
	end)
end

return LeaderboardService
