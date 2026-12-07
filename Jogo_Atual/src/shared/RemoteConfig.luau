--!strict
-- ============================================================================
-- RemoteConfig.luau (ReplicatedStorage.Shared.RemoteConfig)
-- Nomes centralizados dos RemoteEvents e RemoteFunctions (15 eventos + 1 função)
-- ============================================================================

local RemoteConfig = {}

-- Pasta de Remotes em ReplicatedStorage
RemoteConfig.REMOTES_FOLDER = "Remotes"

-- RemoteEvents (Server <-> Client)
RemoteConfig.Events = {
	-- Servidor notifica clientes: novo visitante na porta
	VISITOR_ARRIVED = "VisitorArrived",

-- Cliente envia decisão ao servidor
PLAYER_DECISION = "PlayerDecision",

-- Servidor envia resultado da decisão ao cliente
TURN_RESULT = "TurnResult",

-- Servidor pede ao cliente para mostrar UI de alerta/jumpscare
TRIGGER_ALARM = "TriggerAlarm",

-- Servidor atualiza pontuação, dinheiro e estado na UI
UPDATE_HUD = "UpdateHUD",

-- Servidor notifica que não há visitante na porta
VISITOR_LEFT = "VisitorLeft",

-- Cliente pede início ou repetição do turno
START_SHIFT = "StartShift",

-- Servidor envia resumo de fim de turno ao cliente
SHIFT_SUMMARY = "ShiftSummary",

-- Cliente pede compra de melhoria na loja
BUY_UPGRADE = "BuyUpgrade",

-- Cliente pede compra de GamePass VIP
PROMPT_GAMEPASS = "PromptGamePass",

-- Cliente pede abertura da cancela [G]
OPEN_GATE = "OpenGate",

-- Servidor notifica estado da cancela (pronta/bloqueada)
GATE_STATE = "GateState",

-- Cliente sincroniza o idioma selecionado com o servidor
SET_LANGUAGE = "SetLanguage",

-- Servidor envia alertas dinâmicos do turno (chaves ALERT_*)
SHIFT_ALERT = "ShiftAlert",

-- Cliente pede para saltar o tutorial guiado (Turno 0)
SKIP_TUTORIAL = "SkipTutorial",

}

-- RemoteFunctions (Client <-> Server request/response)
RemoteConfig.Functions = {
	-- Cliente pede o registo oficial de um morador
	REQUEST_DOCUMENT = "RequestDocument", }

return RemoteConfig
