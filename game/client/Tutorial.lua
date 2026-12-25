--!strict
-- 10 menit pertama: hanya panah dan maksimal lima kata per langkah.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local L = require(Shared.Lang)
local W = require(Shared.Config.World)
local Map = require(Shared.Config.Campus)
local Net = require(Shared.Net)
local U = require(script.Parent.UI)
local State = require(script.Parent.State)
local Class = require(script.Parent.Class)
local Activity = require(script.Parent.Activity)
local Career = require(script.Parent.Career)
local Street = require(script.Parent.Street)
local M = {}
local label = U.text("", 24, { Size = UDim2.fromOffset(340, 46), Position = UDim2.new(0.5, 0, 0.24, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0, BackgroundColor3 = U.C.yellow, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 25, Parent = U.Gui })
U.corner(16).Parent = label
U.stroke(4).Parent = label
local arrowPart = Instance.new("Part")
arrowPart.Anchored, arrowPart.CanCollide, arrowPart.CanQuery, arrowPart.Transparency, arrowPart.Size = true, false, false, 1, Vector3.one
arrowPart.Parent = workspace
local arrow = U.pin(Vector2.new(80, 80), function()
	return arrowPart.Position
end)
arrow:SetAttribute("Off", true)
U.text("⬇️", 60, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Parent = arrow })
local uiArrow = U.text("⬇️", 54, { Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(0.5, 1), TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 26, Parent = U.Gui })
local beam = Instance.new("Beam")
beam.Color = ColorSequence.new(U.C.yellow)
beam.Width0, beam.Width1 = 1.2, 1.2
beam.FaceCamera = true
beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
beam.TextureLength, beam.TextureSpeed = 3, 2
beam.LightEmission = 0.6
beam.Enabled = false
beam.Parent = arrowPart
local a1 = Instance.new("Attachment")
a1.Parent = arrowPart
beam.Attachment1 = a1
local function menu(i: number): GuiObject?
	local b = U.Gui:FindFirstChild("Menu" .. i, true)
	return if b and U.Open == nil then b :: any else nil
end
local sent = -1
local function advance(n: number)
	if State.data.tutorial == n - 1 and sent ~= n then
		sent = n
		task.spawn(function()
			if not Net.fn("TutorialStep"):InvokeServer(n) then
				sent = -1
			end
		end)
	end
end
function M.init()
	State.on("classSpawn", function()
		advance(1)
	end)
	State.on("classEnd", function()
		task.wait(0.2)
		advance(2)
	end)
	local autoAt = 0
	local wasText = ""
	RunService.Heartbeat:Connect(function()
		local d = State.data
		if not d then
			return
		end
		local step = d.tutorial
		local text, world, gui_ = "", nil :: Vector3?, nil :: GuiObject?
		local idle = step >= 8 or State.building or State.cutscene or State.photo or (State.inClass and step >= 2)
		if not idle and step < 2 then
			if State.inClass then
				text = L.t("Ketuk yang bermasalah!", "Tap the troublemakers!")
			else
				text = L.t("Kelasmu dimulai!", "Your class begins!")
				if autoAt == 0 then
					autoAt = os.clock() + 1.6
				elseif os.clock() > autoAt then
					autoAt = os.clock() + 5
					task.spawn(Class.request)
				end
			end
		elseif not idle and step == 2 then
			if d.served >= 2 or d.acc > 0 then
				advance(3)
			end
			world = Activity.serveGuide()
			text = if not world then L.t("Mahasiswa segera datang…", "A student is coming…") elseif d.carry then L.t("Antarkan ke mahasiswa!", "Bring it to the student!") else L.t("Ambil barang pesanannya", "Pick up what they need")
		elseif not idle and step == 3 then
			if d.campusLevel >= 2 or d.acc > 0 then
				advance(4)
			end
			local cheap = math.huge
			for _, n in Map.available(d.built, d.acc) do
				cheap = math.min(cheap, Map.cost(n))
			end
			if State.cash >= cheap then
				text = L.t("Bangun kampusmu!", "Build your campus!")
				gui_ = menu(1)
			else
				text = L.t("Layani untuk dapat uang", "Serve students for cash")
				world = Activity.serveGuide()
			end
		elseif not idle and step == 4 then
			if #d.students >= 3 or d.total > 0 then
				advance(5)
			end
			text = L.t("Rekrut mahasiswa di jalan", "Recruit a student outside")
			local char = Players.LocalPlayer.Character
			local pos = if char and char.PrimaryPart then char.PrimaryPart.Position else Vector3.zero
			local bd = 1e9
			for _, w in Street.Walkers do
				if w.rig and (w.rig.root.Position - pos).Magnitude < bd then
					bd = (w.rig.root.Position - pos).Magnitude
					world = w.rig.root.Position
				end
			end
		elseif not idle and step == 5 then
			if d.pubs >= 1 then
				advance(6)
			end
			if #d.riset == 0 then
				text = L.t("Mulai penelitian pertamamu", "Start your first study")
				world = (W.Plots[d.plot] * CFrame.new(W.Research)).Position
			elseif Career.ready() then
				text = L.t("Riset selesai, kirim artikelnya!", "Study done, submit it!")
				world = (W.Plots[d.plot] * CFrame.new(W.Research)).Position
			end
		elseif not idle and step == 6 then
			if d.abdi >= 1 then
				advance(7)
			end
			if not Activity.busy() then
				text = L.t("Coba Pengabdian di Kegiatan", "Try Community in Activities")
			end
		elseif not idle and step == 7 then
			if d.jab >= 2 or d.acc >= 1 then
				advance(8)
			elseif Career.canPromote() then
				text = L.t("Maju sidang Asisten Ahli!", "Go for your promotion!")
				gui_ = menu(2)
			end
		end
		-- kurir dan pengabdian memakai panah yang sama
		if not State.inClass and not State.cutscene then
			local _, at = Activity.guide()
			if at then
				world, text = at, ""
			end
		end
		if U.Open and step >= 2 then
			text = ""
		end
		label.Visible = text ~= ""
		if text ~= wasText then
			wasText = text
			label.Text = text
			if text ~= "" then
				U.pop(label, 0.6)
			end
		end
		label.Position = if State.inClass then UDim2.new(0.5, 0, 0, 108) else UDim2.new(0.5, 0, 1, -134)
		arrow:SetAttribute("Off", if world then nil else true)
		local char = Players.LocalPlayer.Character
		local root = char and char.PrimaryPart
		beam.Enabled = world ~= nil and root ~= nil
		if world then
			arrowPart.Position = world + Vector3.new(0, 7.4 + math.sin(os.clock() * 6) * 0.7, 0)
			a1.Position = Vector3.new(0, -6.5, 0)
			if root then
				beam.Attachment0 = root:FindFirstChild("RootAttachment") :: Attachment? or root:FindFirstChildOfClass("Attachment")
			end
		end
		uiArrow.Visible = gui_ ~= nil
		if gui_ then
			local p = gui_.AbsolutePosition - U.Gui.AbsolutePosition
			uiArrow.Text = "➡️"
			uiArrow.Position = UDim2.fromOffset(p.X - 40 + math.sin(os.clock() * 6) * 8, p.Y + gui_.AbsoluteSize.Y)
		end
	end)
end
return M
