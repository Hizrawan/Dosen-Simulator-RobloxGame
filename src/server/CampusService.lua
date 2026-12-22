--!strict
-- Personal campus plots: visuals, teleporting and the passive economy cycle.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local CampusMath = require(ReplicatedStorage.Shared.CampusMath)
local WorldBuilder = require(script.Parent.WorldBuilder)
local Util = require(ReplicatedStorage.Shared.Util)

local CampusService = {}

local function plotsFolder(): Folder
	local folder = workspace:FindFirstChild("Plots")
	if folder and folder:IsA("Folder") then
		return folder
	end
	if folder then
		folder:Destroy()
	end
	local newFolder = Instance.new("Folder")
	newFolder.Name = "Plots"
	newFolder.Parent = workspace
	return newFolder
end

local function shortName(name: string): string
	name = string.gsub(name, "[%c]", "")
	if #name > 16 then
		return string.sub(name, 1, 15) .. "…"
	end
	return name
end

function CampusService.plotOriginFor(data: any): Vector3
	return Config.plotOrigin(data.campus.slot or 1)
end

-- Build/rebuild the full plot (base, sign, facilities, prompts) for a player.
function CampusService.refreshPlot(player: Player, data: any)
	local folder = plotsFolder()
	local plotName = "Plot_" .. tostring(player.UserId)
	local old = folder:FindFirstChild(plotName)
	if old then
		old:Destroy()
	end
	if not data.campus.owned then
		return nil
	end
	local origin = CampusService.plotOriginFor(data)
	local plot = WorldBuilder.BuildPlotBase(shortName(player.DisplayName), true, origin)
	plot.Name = plotName
	plot:SetAttribute("OwnerUserId", player.UserId)

	for _, b in ipairs(data.campus.buildings) do
		local cfg = Config.BUILDINGS[b.type]
		if cfg then
			local pos = Config.plotPadPosition(data.campus.slot, b.pad)
			local facility = WorldBuilder.BuildFacility(b.type, b.level or 1, pos)
			facility.Name = "Facility_" .. tostring(b.pad)
			facility.Parent = plot
			-- Update the pad label
			local padPart = plot:FindFirstChild("Pad" .. tostring(b.pad))
			if padPart then
				local bb = padPart:FindFirstChild("PadLabel")
				if bb then
					local label = bb:FindFirstChildWhichIsA("TextLabel")
					if label then
						label.Text = cfg.icon .. " " .. cfg.name .. " • Lv " .. tostring(b.level or 1)
						label.TextColor3 = Color3.fromRGB(19, 39, 68)
					end
				end
			end
		end
	end
	plot.Parent = folder
	CampusService.updateSign(player, data)
	return plot
end

function CampusService.updateSign(player: Player, data: any)
	if not data.campus.owned then
		return
	end
	local folder = plotsFolder()
	local plot = folder:FindFirstChild("Plot_" .. tostring(player.UserId))
	if not plot then
		return
	end
	local math = CampusMath.compute(data.campus, data.skills.leadership, data.rep)
	local status = "BELUM DIMILIKI • " .. string.upper(Util.formatMoney(Config.PLOT.landCost))
	if data.campus.owned then
		status = string.upper(math.tierName) .. " • " .. tostring(data.campus.students) .. "/" .. tostring(math.capacity) .. " MHS"
	end
	WorldBuilder.UpdatePlotSign(plot, shortName(player.DisplayName), true, status)
end

function CampusService.removePlot(player: Player)
	local folder = workspace:FindFirstChild("Plots")
	if not folder then
		return
	end
	local plot = folder:FindFirstChild("Plot_" .. tostring(player.UserId))
	if plot then
		plot:Destroy()
	end
end

function CampusService.teleport(player: Player, pos: Vector3, yaw: number?): boolean
	local char = player.Character
	if not char then
		return false
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return false
	end
	local ok = pcall(function()
		char:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw or 0, 0))
	end)
	return ok
end

function CampusService.teleportToPlot(player: Player, data: any): boolean
	if not data.campus.owned then
		return false
	end
	-- Make sure the plot actually exists before teleporting
	local folder = plotsFolder()
	if not folder:FindFirstChild("Plot_" .. tostring(player.UserId)) then
		CampusService.refreshPlot(player, data)
	end
	local origin = CampusService.plotOriginFor(data)
	return CampusService.teleport(player, origin + Vector3.new(0, 3.6, 44), 0)
end

function CampusService.teleportToMain(player: Player): boolean
	return CampusService.teleport(player, Vector3.new(-40, 4, 61), 0)
end

-- Runs one passive income cycle if enough time has elapsed.
-- Returns nil when no cycle ran, or a summary table when it did.
function CampusService.tick(player: Player, data: any)
	if not data.campus.owned then
		return nil
	end
	local now = os.time()
	if data.campus.lastCycle <= 0 then
		data.campus.lastCycle = now
		return nil
	end
	if now - data.campus.lastCycle < Config.CAMPUS.cycle then
		return nil
	end
	-- If nobody was online for a long time, only run a single cycle instead of a flood.
	data.campus.lastCycle = now

	local math = CampusMath.compute(data.campus, data.skills.leadership, data.rep)
	local before = data.money
	data.money = math.max(0, data.money + math.net)
	local earned = data.money - before
	if earned > 0 then
		data.stats.totalEarned += earned
		data.campus.lifetimeIncome += earned
	end

	local enrolled = 0
	if math.enrollBatch > 0 then
		enrolled = math.enrollBatch
		data.campus.students += enrolled
	end
	local lost = 0
	if math.satisfaction < 30 and data.campus.students > 0 and enrolled == 0 then
		lost = 1
		data.campus.students -= 1
	end
	data.campus.cycleCount += 1

	CampusService.updateSign(player, data)

	return {
		net = math.net,
		revenue = math.revenue,
		upkeep = math.upkeep,
		satisfaction = math.satisfaction,
		enrolled = enrolled,
		lost = lost,
		students = data.campus.students,
		cycle = data.campus.cycleCount,
	}
end

return CampusService
