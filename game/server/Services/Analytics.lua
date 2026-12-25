--!strict
local AS = game:GetService("AnalyticsService")
local M = {}
function M.funnel(p: Player, step: number, name: string)
	pcall(function()
		AS:LogOnboardingFunnelStepEvent(p, step, name)
	end)
end
function M.event(p: Player, name: string, value: number?, a: string?, b: string?)
	pcall(function()
		AS:LogCustomEvent(p, name, value or 1, { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = a or "-", [Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = b or "-" })
	end)
end
function M.economy(p: Player, source: boolean, amount: number, balance: number, sku: string)
	pcall(function()
		AS:LogEconomyEvent(p, if source then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink, "Rupiah", amount, balance, Enum.AnalyticsEconomyTransactionType.Gameplay.Name, sku)
	end)
end
return M
