--!strict
-- ============================================================================
-- GameManager.server.luau (ServerScriptService.Server)
-- Turnos (incluindo Turno 0 Tutorial), Economia Calibrada, Loja e Brechas
-- Corrigido: NM-02, NM-03, S-N2, SV-C3, SV-C4, SV-C6, SV-N1..N9, SV-L1..L3
-- ============================================================================

local MarketplaceService = game:GetService("MarketplaceService") local Players = game:GetService("Players") local ReplicatedStorage = game:GetService("ReplicatedStorage") local SoundService = game:GetService("SoundService") local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) local GameTypes = require(Shared:WaitForChild("GameTypes")) :: any local RemoteConfig = require(Shared:WaitForChild("RemoteConfig")) :: any local Localization = require(Shared:WaitForChild("Localization")) :: any

local GAMEPASS_IDS = { VIP_SCANNER = 0, DOUBLE_CASH = 0, SQUAD_RADIO = 0, }

-- SV-N1: Tabela centralizada de preços, multiplicadores e níveis máximos
local UPGRADE_CONFIG = { SCANNER_UV = { basePrice = 180, mult = 1.0, maxLevel = 1 }, RADIO_ESQUADRAO = { basePrice = 240, mult = 1.8, maxLevel = 3 }, GRATIFICACAO_TURNO = { basePrice = 260, mult = 1.8, maxLevel = 3 }, DETETOR_VOZ = { basePrice = 320, mult = 1.0, maxLevel = 1 }, LENTE_BIOMETRICA = { basePrice = 460, mult = 1.0, maxLevel = 1 }, REFORCO_BLINDAGEM = { basePrice = 380, mult = 1.8, maxLevel = 2 }, SEGURO_PREDIO = { basePrice = 220, perDay = 60, maxLevel = 1 }, }

-- S-N2 + SV-L2: Criação centralizada de TODOS os RemoteEvents via RemoteConfig
local Remotes = ReplicatedStorage:FindFirstChild(RemoteConfig.REMOTES_FOLDER or "Remotes") if not Remotes then Remotes = Instance.new("Folder") Remotes.Name = RemoteConfig.REMOTES_FOLDER Remotes.Parent = ReplicatedStorage end

local function getOrCreateEvent(name: string): RemoteEvent local existing = Remotes:FindFirstChild(name) if existing and existing:IsA("RemoteEvent") then return existing :: RemoteEvent end local ev = Instance.new("RemoteEvent") ev.Name = name ev.Parent = Remotes return ev end

local evtVisitorArrived = getOrCreateEvent(RemoteConfig.Events.VISITOR_ARRIVED) local evtPlayerDecision = getOrCreateEvent(RemoteConfig.Events.PLAYER_DECISION) local evtTurnResult = getOrCreateEvent(RemoteConfig.Events.TURN_RESULT) local evtTriggerAlarm = getOrCreateEvent(RemoteConfig.Events.TRIGGER_ALARM) local evtUpdateHUD = getOrCreateEvent(RemoteConfig.Events.UPDATE_HUD) local evtVisitorLeft = getOrCreateEvent(RemoteConfig.Events.VISITOR_LEFT)

local evtStartShift = getOrCreateEvent(RemoteConfig.Events.START_SHIFT or "StartShift") local evtShiftSummary = getOrCreateEvent(RemoteConfig.Events.SHIFT_SUMMARY or "ShiftSummary") local evtBuyUpgrade = getOrCreateEvent(RemoteConfig.Events.BUY_UPGRADE or "BuyUpgrade") local evtPromptPass = getOrCreateEvent(RemoteConfig.Events.PROMPT_GAMEPASS or "PromptGamePass") local evtOpenGate = getOrCreateEvent(RemoteConfig.Events.OPEN_GATE or "OpenGate") local evtGateState = getOrCreateEvent(RemoteConfig.Events.GATE_STATE or "GateState") local evtSetLanguage = getOrCreateEvent(RemoteConfig.Events.SET_LANGUAGE or "SetLanguage") local evtShiftAlert = getOrCreateEvent(RemoteConfig.Events.SHIFT_ALERT or "ShiftAlert") local evtSkipTutorial = getOrCreateEvent(RemoteConfig.Events.SKIP_TUTORIAL or "SkipTutorial")

-- SV-L1: Acesso seguro ao VisitorSystem sem depender da ordem de arranque
local function getVisitorSystem(): any return _G.VisitorSystem end

type ShopEntry = GameTypes.ShopEntry

type DaySnapshot = { score: number, money: number, moneyQuota: number, maxIntegrity: number, upgrades: { [string]: boolean }, upgradeLevels: { [string]: number }, }

type PlayerState = { score: number, money: number, day: number, shiftVisitors: number, shiftQuota: number, moneyQuota: number, integrity: number, maxIntegrity: number, correctDecisions: number, tutorialCompleted: boolean, lang: GameTypes.LangCode, lastShiftPassed: boolean?, dayStart: DaySnapshot?, upgrades: { [string]: boolean }, upgradeLevels: { [string]: number }, passes: { [string]: boolean }, }

local playerStates: { [Player]: PlayerState } = {} local activeShiftPlayer: Player? = nil

local function getUpgradePrice(upgradeId: string, st: PlayerState): number local cfg = UPGRADE_CONFIG[upgradeId] if not cfg then return 0 end local effectiveDay = math.max(1, st.day) if upgradeId == "SEGURO_PREDIO" then return cfg.basePrice + (effectiveDay - 1) * (cfg.perDay or 60) end local lvl = st.upgradeLevels[upgradeId] or 0 if (cfg.mult or 1.0) > 1.0 then return math.round(cfg.basePrice * ((cfg.mult :: number) ^ lvl)) end return cfg.basePrice end

-- ============================================================================
-- CATÁLOGO DINÂMICO DA LOJA (SV-C4 + NM-03: aliases cost/isMax + texto localizado)
-- ============================================================================
local function buildShopCatalog(st: PlayerState): { ShopEntry } local lang = st.lang or "PT"

local uvPrice = getUpgradePrice("SCANNER_UV", st)
local uvOwned = st.upgrades.SCANNER_UV == true

local squadLvl = st.upgradeLevels.RADIO_ESQUADRAO or 0
local squadMax = UPGRADE_CONFIG.RADIO_ESQUADRAO.maxLevel
local squadPrice = getUpgradePrice("RADIO_ESQUADRAO", st)
local squadOwned = squadLvl >= squadMax

local payLvl = st.upgradeLevels.GRATIFICACAO_TURNO or 0
local payMax = UPGRADE_CONFIG.GRATIFICACAO_TURNO.maxLevel
local payPrice = getUpgradePrice("GRATIFICACAO_TURNO", st)
local payOwned = payLvl >= payMax

local voicePrice = getUpgradePrice("DETETOR_VOZ", st)
local voiceOwned = st.upgrades.DETETOR_VOZ == true

local lensPrice = getUpgradePrice("LENTE_BIOMETRICA", st)
local lensOwned = st.upgrades.LENTE_BIOMETRICA == true

local armorLvl = st.upgradeLevels.REFORCO_BLINDAGEM or 0
local armorMax = UPGRADE_CONFIG.REFORCO_BLINDAGEM.maxLevel
local armorPrice = getUpgradePrice("REFORCO_BLINDAGEM", st)
local armorOwned = armorLvl >= armorMax

local repairPrice = getUpgradePrice("SEGURO_PREDIO", st)
local needsRepair = st.integrity < st.maxIntegrity
local repairOwned = not needsRepair

local items: { ShopEntry } = {
	{
		id = "SCANNER_UV",
		name = Localization.get(lang, "UPG_SCANNER_UV_NAME"),
		desc = Localization.get(lang, "UPG_SCANNER_UV_DESC"),
		price = uvPrice,
		cost = uvPrice,
		level = uvOwned and 1 or 0,
		maxLevel = 1,
		owned = uvOwned,
		isMax = uvOwned,
		canBuy = (not uvOwned) and (st.money >= uvPrice),
		statusText = uvOwned and Localization.get(lang, "STATUS_EQUIPPED") or ("$" .. uvPrice),
	},
	{
		id = "RADIO_ESQUADRAO",
		name = Localization.get(lang, "UPG_RADIO_ESQUADRAO_NAME", squadLvl, squadMax),
		desc = Localization.get(lang, "UPG_RADIO_ESQUADRAO_DESC"),
		price = squadPrice,
		cost = squadPrice,
		level = squadLvl,
		maxLevel = squadMax,
		owned = squadOwned,
		isMax = squadOwned,
		canBuy = (not squadOwned) and (st.money >= squadPrice),
		statusText = squadOwned and Localization.get(lang, "STATUS_MAX") or ("$" .. squadPrice),
	},
	{
		id = "GRATIFICACAO_TURNO",
		name = Localization.get(lang, "UPG_GRATIFICACAO_TURNO_NAME", payLvl, payMax),
		desc = Localization.get(lang, "UPG_GRATIFICACAO_TURNO_DESC"),
		price = payPrice,
		cost = payPrice,
		level = payLvl,
		maxLevel = payMax,
		owned = payOwned,
		isMax = payOwned,
		canBuy = (not payOwned) and (st.money >= payPrice),
		statusText = payOwned and Localization.get(lang, "STATUS_MAX") or ("$" .. payPrice),
	},
	{
		id = "DETETOR_VOZ",
		name = Localization.get(lang, "UPG_DETETOR_VOZ_NAME"),
		desc = Localization.get(lang, "UPG_DETETOR_VOZ_DESC"),
		price = voicePrice,
		cost = voicePrice,
		level = voiceOwned and 1 or 0,
		maxLevel = 1,
		owned = voiceOwned,
		isMax = voiceOwned,
		canBuy = (not voiceOwned) and (st.money >= voicePrice),
		statusText = voiceOwned and Localization.get(lang, "STATUS_EQUIPPED") or ("$" .. voicePrice),
	},
	{
		id = "LENTE_BIOMETRICA",
		name = Localization.get(lang, "UPG_LENTE_BIOMETRICA_NAME"),
		desc = Localization.get(lang, "UPG_LENTE_BIOMETRICA_DESC"),
		price = lensPrice,
		cost = lensPrice,
		level = lensOwned and 1 or 0,
		maxLevel = 1,
		owned = lensOwned,
		isMax = lensOwned,
		canBuy = (not lensOwned) and (st.money >= lensPrice),
		statusText = lensOwned and Localization.get(lang, "STATUS_EQUIPPED") or ("$" .. lensPrice),
	},
	{
		id = "REFORCO_BLINDAGEM",
		name = Localization.get(lang, "UPG_REFORCO_BLINDAGEM_NAME", armorLvl, armorMax),
		desc = Localization.get(lang, "UPG_REFORCO_BLINDAGEM_DESC"),
		price = armorPrice,
		cost = armorPrice,
		level = armorLvl,
		maxLevel = armorMax,
		owned = armorOwned,
		isMax = armorOwned,
		canBuy = (not armorOwned) and (st.money >= armorPrice),
		statusText = armorOwned and Localization.get(lang, "STATUS_MAX") or ("$" .. armorPrice),
	},
	{
		id = "SEGURO_PREDIO",
		name = Localization.get(lang, "UPG_SEGURO_PREDIO_NAME"),
		desc = Localization.get(lang, "UPG_SEGURO_PREDIO_DESC"),
		price = repairPrice,
		cost = repairPrice,
		level = repairOwned and 1 or 0,
		maxLevel = 1,
		owned = repairOwned,
		isMax = repairOwned,
		canBuy = needsRepair and (st.money >= repairPrice),
		statusText = repairOwned and Localization.get(lang, "STATUS_FULL_HP") or ("$" .. repairPrice),
	},
}

return items

end

local function syncHUD(player: Player, clearHistory: boolean?) local st = playerStates[player] if not st then return end Workspace:SetAttribute("CurrentDay", st.day) Workspace:SetAttribute("ShiftProgress", st.shiftQuota > 0 and math.clamp(st.shiftVisitors / st.shiftQuota, 0, 1) or 0) evtUpdateHUD:FireClient(player, { score = st.score, money = st.money, turn = st.shiftVisitors, day = st.day, shiftVisitors = st.shiftVisitors, shiftQuota = st.shiftQuota, moneyQuota = st.moneyQuota, integrity = st.integrity, maxIntegrity = st.maxIntegrity, tutorialCompleted = st.tutorialCompleted, upgrades = st.upgrades, upgradeLevels = st.upgradeLevels, shopCatalog = buildShopCatalog(st), passes = st.passes, clearHistory = clearHistory == true, }) end

local function checkGamePasses(player: Player) local st = playerStates[player] if not st then return end for passKey, passId in GAMEPASS_IDS do if passId > 0 then local ok, owns = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId) end) if ok and owns then st.passes[passKey] = true if passKey == "VIP_SCANNER" then st.upgrades.SCANNER_UV = true st.upgradeLevels.SCANNER_UV = 1 end end end end end

local function initPlayer(player: Player) if playerStates[player] then return end playerStates[player] = { score = 0, money = 30, day = 0, shiftVisitors = 0, shiftQuota = 2, moneyQuota = 0, integrity = 3, maxIntegrity = 3, correctDecisions = 0, tutorialCompleted = false, lang = "PT", upgrades = {}, upgradeLevels = {}, passes = {}, } checkGamePasses(player) task.delay(0.5, function() syncHUD(player) end) end

Players.PlayerAdded:Connect(initPlayer) for _, plr in Players:GetPlayers() do initPlayer(plr) end

evtSetLanguage.OnServerEvent:Connect(function(player: Player, lang: unknown) local st = playerStates[player] if not st then return end if type(Localization.normalize) == "function" then st.lang = Localization.normalize(lang) elseif type(lang) == "string" then local u = string.upper(lang) if string.sub(u, 1, 2) == "EN" then st.lang = "EN" elseif string.sub(u, 1, 2) == "ES" then st.lang = "ES" else st.lang = "PT" end end syncHUD(player) end)

-- SV-C3: Limpa activeShiftPlayer e para o turno se o jogador ativo sair
Players.PlayerRemoving:Connect(function(player: Player) if activeShiftPlayer == player then activeShiftPlayer = nil local vs = getVisitorSystem() if vs and type(vs.stopShift) == "function" then vs.stopShift() end end playerStates[player] = nil end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, wasPurchased: boolean) if not wasPurchased then return end local st = playerStates[player] if not st then return end for passKey, id in GAMEPASS_IDS do if id == passId then st.passes[passKey] = true if passKey == "VIP_SCANNER" then st.upgrades.SCANNER_UV = true st.upgradeLevels.SCANNER_UV = 1 end end end syncHUD(player) end)

evtPromptPass.OnServerEvent:Connect(function(player: Player, passKey: string) local passId = GAMEPASS_IDS[passKey] if passId and passId > 0 then pcall(function() MarketplaceService:PromptGamePassPurchase(player, passId) end) end end)

evtOpenGate.OnServerEvent:Connect(function(player: Player) if not player or not player:IsA("Player") then return end if activeShiftPlayer and player ~= activeShiftPlayer then return end local vs = getVisitorSystem() if vs and type(vs.openGateForCar) == "function" then vs.openGateForCar() end end)

local alarmSound = Instance.new("Sound") alarmSound.Name = "Alarme" alarmSound.SoundId = "rbxasset://sounds/electronicpingshort.wav" alarmSound.PlaybackSpeed = 0.75 alarmSound.Volume = 0.2 alarmSound.Parent = SoundService

local function triggerAlarm(active: boolean) local room = Workspace:FindFirstChild("SalaSegurança") if not room then return end local lamp = room:FindFirstChild("LuzAlarme") :: BasePart? if not lamp then return end local pl = lamp:FindFirstChildOfClass("PointLight")

if active then
	lamp.Transparency = 0
	if pl then pl.Enabled = true end
	if not alarmSound.IsPlaying then alarmSound:Play() end
	evtTriggerAlarm:FireAllClients(true)
else
	lamp.Transparency = 1
	if pl then pl.Enabled = false end
	alarmSound:Stop()
	evtTriggerAlarm:FireAllClients(false)
end

end

local function buildSummaryPayload(st: PlayerState, preservePassed: boolean?) local isTutorial = (st.day == 0) local computedPassed: boolean if isTutorial then computedPassed = true st.lastShiftPassed = true st.tutorialCompleted = true else computedPassed = (st.integrity > 0) and (st.money >= st.moneyQuota) if preservePassed and st.lastShiftPassed ~= nil then computedPassed = (st.integrity > 0) and st.lastShiftPassed else st.lastShiftPassed = computedPassed end end

return {
	passed = computedPassed,
	gameOver = (not isTutorial) and (st.integrity <= 0),
	isTutorialSummary = isTutorial,
	day = st.day,
	score = st.score,
	money = st.money,
	moneyQuota = st.moneyQuota,
	integrity = st.integrity,
	maxIntegrity = st.maxIntegrity,
	shiftVisitors = st.shiftVisitors,
	shiftQuota = st.shiftQuota,
	upgrades = st.upgrades,
	upgradeLevels = st.upgradeLevels,
	shopCatalog = buildShopCatalog(st),
	passes = st.passes,
}

end

local function saveDaySnapshot(st: PlayerState) st.dayStart = { score = st.score, money = st.money, moneyQuota = st.moneyQuota, maxIntegrity = st.maxIntegrity, upgrades = table.clone(st.upgrades), upgradeLevels = table.clone(st.upgradeLevels), } end

local function setupDayOneFresh(st: PlayerState) st.day = 1 st.score = 0 st.money = 30 st.integrity = st.maxIntegrity st.shiftVisitors = 0 st.lastShiftPassed = nil st.shiftQuota = 6 st.moneyQuota = 150 saveDaySnapshot(st) end

evtStartShift.OnServerEvent:Connect(function(player: Player, mode: string?) initPlayer(player) local st = playerStates[player] if not st then return end

local vs = getVisitorSystem()
if vs and type(vs.isShiftActive) == "function" and vs.isShiftActive() then
	return
end

-- Impede outro jogador de assumir se activeShiftPlayer ainda estiver ligado e ativo
if activeShiftPlayer and activeShiftPlayer ~= player and activeShiftPlayer.Parent == Players then
	return
end

if mode == "TUTORIAL" then
	st.day = 0
	st.shiftVisitors = 0
	st.shiftQuota = 2
	st.moneyQuota = 0
	st.lastShiftPassed = nil
	st.integrity = math.max(1, st.integrity)
elseif mode == "NEXT_DAY" then
	if st.lastShiftPassed ~= true then
		return
	end
	if st.day == 0 then
		setupDayOneFresh(st)
	else
		st.day += 1
		st.shiftVisitors = 0
		st.lastShiftPassed = nil
		st.shiftQuota = 6 + (st.day - 1) * 2
		st.moneyQuota = st.money + 140 + (st.day - 1) * 45
		saveDaySnapshot(st)
	end
elseif mode == "RETRY" then
	if st.lastShiftPassed == true and st.integrity > 0 then
		return
	end
	local snap = st.dayStart
	st.score = snap and snap.score or 0
	st.money = snap and snap.money or 30
	st.moneyQuota = snap and snap.moneyQuota or 150
	st.maxIntegrity = snap and snap.maxIntegrity or 3
	st.upgrades = snap and snap.upgrades and table.clone(snap.upgrades) or {}
	st.upgradeLevels = snap and snap.upgradeLevels and table.clone(snap.upgradeLevels) or {}
	st.shiftVisitors = 0
	st.lastShiftPassed = nil
	st.shiftQuota = st.day == 0 and 2 or (6 + (st.day - 1) * 2)
	st.integrity = st.maxIntegrity
else
	if st.lastShiftPassed ~= nil and st.shiftVisitors > 0 then
		return
	end
	st.shiftVisitors = 0
	st.lastShiftPassed = nil
	st.integrity = math.max(1, st.integrity)
	if st.day == 0 then
		st.shiftQuota = 2
		st.moneyQuota = 0
	else
		saveDaySnapshot(st)
	end
end

activeShiftPlayer = player
syncHUD(player, true)
if vs and type(vs.startShift) == "function" then
	vs.startShift(st.day, st.shiftQuota)
end

end)

evtSkipTutorial.OnServerEvent:Connect(function(player: Player) initPlayer(player) local st = playerStates[player] if not st then return end

if activeShiftPlayer and activeShiftPlayer ~= player and activeShiftPlayer.Parent == Players then
	return
end

st.tutorialCompleted = true
local vs = getVisitorSystem()

if st.day == 0 then
	if vs and type(vs.stopShift) == "function" then
		vs.stopShift()
	end
	setupDayOneFresh(st)
	activeShiftPlayer = player
	syncHUD(player, true)
	if vs and type(vs.startShift) == "function" then
		vs.startShift(1, st.shiftQuota)
	end
end

end)

evtBuyUpgrade.OnServerEvent:Connect(function(player: Player, upgradeId: string) local st = playerStates[player] if not st then return end local cfg = UPGRADE_CONFIG[upgradeId] if not cfg then evtShiftAlert:FireClient(player, "ALERT_SHOP_UNAVAILABLE") return end

local price = getUpgradePrice(upgradeId, st)
local purchased = false
local failureKey: string = "ALERT_SHOP_UNAVAILABLE"

local isFailedShift = (st.lastShiftPassed == false or st.integrity <= 0)

if upgradeId == "SCANNER_UV" then
	if st.upgrades.SCANNER_UV then
		failureKey = "ALERT_SHOP_MAXED"
	elseif st.money < price then
		failureKey = "ALERT_SHOP_NO_MONEY"
	else
		st.money -= price
		st.upgrades.SCANNER_UV = true
		st.upgradeLevels.SCANNER_UV = 1
		purchased = true
	end

elseif upgradeId == "DETETOR_VOZ" then
	if st.upgrades.DETETOR_VOZ then
		failureKey = "ALERT_SHOP_MAXED"
	elseif st.money < price then
		failureKey = "ALERT_SHOP_NO_MONEY"
	else
		st.money -= price
		st.upgrades.DETETOR_VOZ = true
		st.upgradeLevels.DETETOR_VOZ = 1
		purchased = true
	end

elseif upgradeId == "LENTE_BIOMETRICA" then
	if st.upgrades.LENTE_BIOMETRICA then
		failureKey = "ALERT_SHOP_MAXED"
	elseif st.money < price then
		failureKey = "ALERT_SHOP_NO_MONEY"
	else
		st.money -= price
		st.upgrades.LENTE_BIOMETRICA = true
		st.upgradeLevels.LENTE_BIOMETRICA = 1
		purchased = true
	end

elseif upgradeId == "RADIO_ESQUADRAO" then
	local lvl = st.upgradeLevels.RADIO_ESQUADRAO or 0
	if lvl >= cfg.maxLevel then
		failureKey = "ALERT_SHOP_MAXED"
	elseif st.money < price then
		failureKey = "ALERT_SHOP_NO_MONEY"
	else
		st.money -= price
		st.upgradeLevels.RADIO_ESQUADRAO = lvl + 1
		st.upgrades.RADIO_ESQUADRAO = true
		purchased = true
	end

elseif upgradeId == "GRATIFICACAO_TURNO" then
	local lvl = st.upgradeLevels.GRATIFICACAO_TURNO or 0
	if lvl >= cfg.maxLevel then
		failureKey = "ALERT_SHOP_MAXED"
	elseif st.money < price then
		failureKey = "ALERT_SHOP_NO_MONEY"
	else
		st.money -= price
		st.upgradeLevels.GRATIFICACAO_TURNO = lvl + 1
		st.upgrades.GRATIFICACAO_TURNO = true
		purchased = true
	end

elseif upgradeId == "REFORCO_BLINDAGEM" then
	local lvl = st.upgradeLevels.REFORCO_BLINDAGEM or 0
	if lvl >= cfg.maxLevel then
		failureKey = "ALERT_SHOP_MAXED"
	elseif st.money < price then
		failureKey = "ALERT_SHOP_NO_MONEY"
	else
		st.money -= price
		st.upgradeLevels.REFORCO_BLINDAGEM = lvl + 1
		st.upgrades.REFORCO_BLINDAGEM = true
		st.maxIntegrity += 1
		st.integrity = math.min(st.maxIntegrity, st.integrity + 1)
		purchased = true
	end

elseif upgradeId == "SEGURO_PREDIO" then
	if isFailedShift then
		failureKey = "ALERT_SHOP_UNAVAILABLE"
	elseif st.integrity >= st.maxIntegrity then
		failureKey = "ALERT_SHOP_MAXED"
	elseif st.money < price then
		failureKey = "ALERT_SHOP_NO_MONEY"
	else
		st.money -= price
		st.integrity += 1
		purchased = true
	end
end

if purchased then
	-- SV-N5 + NM-02: Preserva melhorias permanentes compradas no ecrã de derrota,
	-- descontando o custo diretamente de dayStart.money para evitar exploit no RETRY
	if isFailedShift and st.dayStart then
		st.dayStart.upgrades = table.clone(st.upgrades)
		st.dayStart.upgradeLevels = table.clone(st.upgradeLevels)
		st.dayStart.maxIntegrity = st.maxIntegrity
		st.dayStart.money = math.max(0, st.dayStart.money - price)
	end

	evtShiftAlert:FireClient(player, "ALERT_SHOP_SUCCESS")
	syncHUD(player)
	if st.shiftVisitors >= st.shiftQuota or st.integrity <= 0 then
		evtShiftSummary:FireClient(player, buildSummaryPayload(st, true))
	end
else
	evtShiftAlert:FireClient(player, failureKey)
end

end)

-- ============================================================================
-- ECONOMIA CALIBRADA POR DECISÃO
-- ============================================================================
local SCORE_CORRECT_REAL = 10 local SCORE_CORRECT_DENY = 15 local SCORE_CORRECT_SQUAD = 25

local MONEY_ALLOW_REAL = 25 local MONEY_DENY_MIMIC = 35 local MONEY_SQUAD_MIMIC = 45

evtPlayerDecision.OnServerEvent:Connect(function(player: Player, decision: string) if decision ~= "ALLOW" and decision ~= "DENY" and decision ~= "SQUAD" then return end

if activeShiftPlayer and player ~= activeShiftPlayer then
	return
end

if Workspace:GetAttribute("PowerDown") == true then
	evtShiftAlert:FireClient(player, "ALERT_POWER_NO_DECIDE")
	return
end

local state = playerStates[player]
if not state then return end

local vs = getVisitorSystem()
if not vs or type(vs.isWaitingForDecision) ~= "function" or not vs.isWaitingForDecision() then
	return
end

local vData: any = vs.getCurrentData()
if not vData then return end

state.shiftVisitors += 1
local d = decision :: GameTypes.Decision
local isMimic = vData.isMimic
local isTutorial = (state.day == 0)
local correct = false
local scoreGain = 0
local moneyGain = 0

local cashMult = state.passes.DOUBLE_CASH and 2 or 1
local passSquad = state.passes.SQUAD_RADIO and 20 or 0
local upgradeSquad = (state.upgradeLevels.RADIO_ESQUADRAO or 0) * 20
local upgradePay = (state.upgradeLevels.GRATIFICACAO_TURNO or 0) * 10

if d == "ALLOW" then
	if not isMimic then
		correct = true
		scoreGain = SCORE_CORRECT_REAL
		moneyGain = (MONEY_ALLOW_REAL + upgradePay) * cashMult
	else
		correct = false
		scoreGain = -25
		moneyGain = -45
		if isTutorial then
			state.integrity = math.max(1, state.integrity)
		else
			state.integrity = math.max(0, state.integrity - 1)
		end
		triggerAlarm(true)
		task.delay(3, function() triggerAlarm(false) end)
	end
elseif d == "DENY" then
	if isMimic then
		correct = true
		scoreGain = SCORE_CORRECT_DENY
		moneyGain = (MONEY_DENY_MIMIC + upgradePay) * cashMult
	else
		correct = false
		scoreGain = -10
		moneyGain = -25
	end
elseif d == "SQUAD" then
	if isMimic then
		correct = true
		scoreGain = SCORE_CORRECT_SQUAD
		moneyGain = (MONEY_SQUAD_MIMIC + upgradePay + upgradeSquad + passSquad) * cashMult
	else
		correct = false
		scoreGain = -30
		moneyGain = -55
	end
end

if correct then
	state.correctDecisions += 1
end

state.score = math.max(0, state.score + scoreGain)
state.money = math.max(0, state.money + moneyGain)

local shiftEnded = (not isTutorial and state.integrity <= 0) or (state.shiftVisitors >= state.shiftQuota)

evtTurnResult:FireClient(player, {
	correct = correct,
	wasMimic = isMimic,
	decision = d,
	scoreGained = scoreGain,
	moneyGained = moneyGain,
	newTotal = state.score,
	newMoney = state.money,
	historyRecord = {
		claimedName = vData.appearance.claimedName,
		claimedHouseNumber = vData.appearance.claimedHouseNumber,
		officialName = vData.officialRecord.name,
		officialHouse = vData.officialRecord.houseNumber,
		hasBadge = vData.appearance.hasBadge,
		isMimic = isMimic,
		anomalyDescription = vData.anomalyDescription,
		anomalyArgs = vData.anomalyArgs,
		decision = d,
		correct = correct,
	},
})

syncHUD(player)

local function sendSummary()
	evtShiftSummary:FireClient(player, buildSummaryPayload(state))
end

vs.onDecisionMade(d, isMimic, shiftEnded, sendSummary)

end)

-- ============================================================================
-- API GLOBAL PARA VERIFICAÇÃO DE MELHORIAS E PENALIZAÇÃO DE BRECHA
-- ============================================================================
local GameManagerAPI = {}

function GameManagerAPI.anyPlayerHasUpgrade(upgradeId: string): boolean if activeShiftPlayer then local st = playerStates[activeShiftPlayer] if st and st.upgrades and st.upgrades[upgradeId] then return true end end for _, st in playerStates do if st.upgrades and st.upgrades[upgradeId] then return true end end return false end

function GameManagerAPI.anyPlayerHasPass(passKey: string): boolean if activeShiftPlayer then local st = playerStates[activeShiftPlayer] if st and st.passes and st.passes[passKey] then return true end end for _, st in playerStates do if st.passes and st.passes[passKey] then return true end end return false end

-- SV-C6: Penaliza apenas o activeShiftPlayer (não espectadores)
function GameManagerAPI.applyMimicBreachPenalty() local targetPlayer = activeShiftPlayer if not targetPlayer then return end local st = playerStates[targetPlayer] if not st or st.day == 0 then return end

st.money = math.max(0, st.money - 50)
st.score = math.max(0, st.score - 20)
st.integrity = math.max(0, st.integrity - 1)
syncHUD(targetPlayer)

if st.integrity <= 0 then
	local vs = getVisitorSystem()
	if vs and type(vs.stopShift) == "function" then
		vs.stopShift()
	end
	evtShiftSummary:FireClient(targetPlayer, buildSummaryPayload(st))
end

end

_G.GameManager = GameManagerAPI

print("[GameManager] ✅ Economia calibrada, Turno 0 Tutorial, loja sincronizada e consequências de Mímico ativas.")
