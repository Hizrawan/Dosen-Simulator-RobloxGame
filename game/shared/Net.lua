--!strict
-- Satu pintu untuk semua remote. Server membuat, client menunggu.
local RunService = game:GetService("RunService")
local Net = {}
Net.Functions = {
	"RecruitStudent", "HoldRecruit", "StartClass", "ResolveEvent", "BuyUpgrade", "Graduate", "GraduateAll", "Accredit", "JoinClass",
	"PlaceItem", "StoreItem", "LikeCampus", "BuyDecor", "SetStyle", "BuyStaff", "SetAdminFilter", "SetFavorite", "SetSubject", "ClaimDaily",
	"ClaimMission", "RedeemCode", "Emote", "Vehicle", "Setting", "Ready", "DropStudent", "TutorialStep", "Rebirth",
	"Fetch", "Serve", "Research", "Quiz", "Promote", "Village", "Job", "ClaimBkd",
}
Net.Events = { "Data", "Tick", "Campus", "Street", "Class", "Fx", "World", "Layanan" }
local folder: Folder
if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, n in Net.Functions do
		local f = Instance.new("RemoteFunction")
		f.Name = n
		f.Parent = folder
	end
	for _, n in Net.Events do
		local e = Instance.new("RemoteEvent")
		e.Name = n
		e.Parent = folder
	end
	folder.Parent = script.Parent
else
	folder = script.Parent:WaitForChild("Remotes") :: Folder
end
function Net.fn(name: string): RemoteFunction
	return folder:WaitForChild(name) :: RemoteFunction
end
function Net.ev(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end
return Net
