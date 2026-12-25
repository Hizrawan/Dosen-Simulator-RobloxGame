--!strict
-- Gamepass dan produk; ProcessReceipt idempoten (purchaseId disimpan bersama data pemain).
local MPS = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Shop = require(Shared.Config.Shop)
local Net = require(Shared.Net)
local R = require(script.Parent.Registry)
local Eco = require(script.Parent.EconomyService)
local Social = require(script.Parent.SocialService)
local Students = require(script.Parent.StudentService)
local Data = require(script.Parent.DataService)
local Analytics = require(script.Parent.Analytics)
local M = {}
local function grantOnce(s: R.Session)
	if s.passes.starter and not s.data.cosmetics.starterGiven and #s.data.students < s.data.seats then
		s.data.cosmetics.starterGiven = true
		Eco.add(s, 5000, "starter")
		Students.add(s, "debat")
	end
end
function M.loadPasses(s: R.Session)
	for k, p in Shop.Passes do
		if p.id > 0 then
			local ok, own = pcall(function()
				return MPS:UserOwnsGamePassAsync(s.player.UserId, p.id)
			end)
			if ok and own then
				s.passes[k] = true
			end
		end
	end
	grantOnce(s)
	s.dirty = true
end
M.GrantOnce = grantOnce
function M.init()
	MPS.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
		local s = R.Sessions[player]
		if not s or not bought then
			return
		end
		for k, p in Shop.Passes do
			if p.id == id then
				s.passes[k] = true
				grantOnce(s)
				s.dirty, s.campusDirty = true, true
				Social.dress(s)
				Net.ev("Fx"):FireClient(player, "beli", k)
				Analytics.event(player, "purchase", p.price, k)
			end
		end
	end)
	MPS.ProcessReceipt = function(info)
		local player = Players:GetPlayerByUserId(info.PlayerId)
		local s = if player then R.Sessions[player] else nil
		if not player or not s then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local pid = info.PurchaseId
		if s.data.purchases[pid] then
			return if Data.save(player, s.data, false) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
		end
		for k, p in Shop.Products do
			if p.id > 0 and p.id == info.ProductId then
				s.data.purchases[pid] = true
				if p.minutes then
					Eco.add(s, math.max(p.minutes * 60, Eco.baseIncome(s) * 60 * p.minutes), "robux")
				elseif p.festival then
					Social.festival(true)
				end
				Net.ev("Fx"):FireClient(player, "beli", k)
				Analytics.event(player, "purchase", p.price, k)
				-- hadiah dan catatan pembelian tersimpan dalam satu penulisan
				if Data.save(player, s.data, false) then
					return Enum.ProductPurchaseDecision.PurchaseGranted
				end
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end
return M
