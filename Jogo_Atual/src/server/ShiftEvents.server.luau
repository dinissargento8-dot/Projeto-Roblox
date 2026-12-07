--!strict
-- ============================================================================
-- ShiftEvents.server.luau (ServerScriptService.Server)
-- Eventos dinâmicos do turno: Apagão (Quadro Elétrico) e Boletins da Central
-- Corrigido: CR-01, NM-01, NM-03, S-N2, SV-C1, SV-C2, SV-C8, SV-N7, Turno 0 Tutorial
-- ============================================================================

local Players = game:GetService("Players") local ReplicatedStorage = game:GetService("ReplicatedStorage") local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared", 15) local RemoteConfig = require(Shared:WaitForChild("RemoteConfig")) :: any

local Remotes = ReplicatedStorage:WaitForChild(RemoteConfig.REMOTES_FOLDER or "Remotes", 15) local evtShiftAlert = Remotes:WaitForChild(RemoteConfig.Events.SHIFT_ALERT or "ShiftAlert", 15) :: RemoteEvent

-- SV-N7: Intervalos calibrados para turnos de 6-10 visitantes (~80-120s) + Grace 45s
local FIRST_EVENT_DELAY = 40 local GAP_MIN, GAP_MAX = 65, 110 local GRACE = 45 local REPEAT_EVERY = 30

local blackoutRunning = false

local function alert(keyOrText: string, ...: any) evtShiftAlert:FireAllClients(keyOrText, ...) end

local function visitorSystem(): any return _G.VisitorSystem end

local function isDown(): boolean return Workspace:GetAttribute("PowerDown") == true end

-- SV-C1 + SV-C2 + SV-C8: Usa Workspace:GetServerTimeNow() de forma consistente
-- (compatível com PowerBlackout.client.luau), corre em thread separada e valida _G.VisitorSystem
local function blackout() if blackoutRunning then return end local vs = visitorSystem() if not vs or type(vs.setPowerOutage) ~= "function" then return end

blackoutRunning = true
vs.setPowerOutage(true)

local deadline = Workspace:GetServerTimeNow() + GRACE
Workspace:SetAttribute("PowerBreachAt", deadline)
local warned = false

while isDown() do
	task.wait(0.5)
	if not isDown() then
		break
	end
	local curVs = visitorSystem()
	if not curVs or (type(curVs.isShiftActive) == "function" and not curVs.isShiftActive()) then
		break
	end

	local now = Workspace:GetServerTimeNow()
	if not warned and (deadline - now) <= 12 then
		warned = true
		alert("ALERT_POWER_CRITICAL")
	end

	if now >= deadline then
		alert("ALERT_POWER_BREACH")
		local gm: any = _G.GameManager
		if gm and type(gm.applyMimicBreachPenalty) == "function" then
			pcall(gm.applyMimicBreachPenalty)
		end
		deadline = now + REPEAT_EVERY
		warned = false
		Workspace:SetAttribute("PowerBreachAt", deadline)
	end
end

Workspace:SetAttribute("PowerBreachAt", 0)
blackoutRunning = false

end

local function bulletin() alert("ALERT_BULLETIN") end

task.spawn(function() local room = Workspace:WaitForChild("SalaSegurança", 30) local lever = room and room:WaitForChild("AlavancaDisjuntor", 15) local prompt = lever and lever:FindFirstChildOfClass("ProximityPrompt") if prompt then prompt.HoldDuration = 2 prompt.ActionText = "Religar Energia (manter)" prompt:SetAttribute("LocActionKey", "WORLD_PROMPT_BRK_ACT") prompt:SetAttribute("LocObjectKey", "WORLD_PROMPT_BRK_OBJ") end end)

local wasActive = false local nextEventAt = math.huge

while true do task.wait(1) local vs = visitorSystem() local isTutorialDay = (Workspace:GetAttribute("CurrentDay") == 0) or (vs and type(vs.getCurrentDay) == "function" and vs.getCurrentDay() == 0)

if vs and type(vs.isShiftActive) == "function" and vs.isShiftActive() and not isTutorialDay then
	local now = Workspace:GetServerTimeNow()
	if not wasActive then
		wasActive = true
		nextEventAt = now + FIRST_EVENT_DELAY + math.random(0, 20)
	end
	if now >= nextEventAt and not isDown() and not blackoutRunning and #Players:GetPlayers() > 0 then
		if math.random() < 0.55 then
			task.spawn(blackout)
		else
			bulletin()
		end
		nextEventAt = Workspace:GetServerTimeNow() + math.random(GAP_MIN, GAP_MAX)
	end
else
	wasActive = false
	nextEventAt = math.huge
end

end
