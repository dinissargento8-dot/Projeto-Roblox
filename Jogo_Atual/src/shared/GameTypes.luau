--!strict
-- ============================================================================
-- GameTypes.luau (ReplicatedStorage.Shared.GameTypes)
-- Tipos partilhados de Vizinho Estranho: Quarentena Suburbana
-- ============================================================================

local GameTypes = {}

export type LangCode = "PT" | "EN" | "ES"

-- Registo oficial de um morador legítimo (fonte única de verdade)
export type Resident = {
	id: number,
	name: string,
	houseNumber: string,
	skinColor: Color3,
	eyeColor: Color3,
	hairColor: Color3,
	headScale: number,
	bodyScale: number,
	hasBadge: boolean,
}

-- Tipos de anomalia que um Mímico pode apresentar
export type AnomalyType =
	"WRONG_NAME"
	| "WRONG_EYE_COLOR"
	| "WRONG_SKIN_COLOR"
	| "BIG_HEAD"
	| "SMALL_HEAD"
	| "NO_BADGE"
	| "WRONG_HOUSE_NUMBER"
	| "PESCOCO_LONGO"
	| "BRACOS_LONGOS"
	| "CABECA_INCLINADA"
	| "OLHOS_PRETOS"
	| "SORRISO_ESTICADO"

-- Aparência e declaração do visitante (pode ser forjada pelo Mímico)
export type VisitorAppearance = {
	claimedName: string,
	claimedHouseNumber: string,
	skinColor: Color3,
	eyeColor: Color3,
	hairColor: Color3,
	headScale: number,
	bodyScale: number,
	hasBadge: boolean,
	visualAnomaly: AnomalyType?,
}

-- Registo oficial (base de dados da portaria)
export type OfficialRecord = {
	name: string,
	houseNumber: string,
	skinColor: Color3,
	eyeColor: Color3,
	hairColor: Color3,
	headScale: number,
	bodyScale: number,
	hasBadge: boolean,
}

-- Dados completos do visitante no servidor
export type VisitorData = {
	isMimic: boolean,
	anomaly: AnomalyType?,
	anomalyDescription: string,
	appearance: VisitorAppearance,
	officialRecord: OfficialRecord,
	residentId: number,
}

-- Cor serializada RGB { r, g, b } enviada via RemoteEvent
export type SerializedColor = { number }

export type SerializedVisitorAppearance = {
	claimedName: string,
	claimedHouseNumber: string,
	skinColor: SerializedColor,
	eyeColor: SerializedColor,
	hairColor: SerializedColor,
	headScale: number,
	bodyScale: number,
	hasBadge: boolean,
	visualAnomaly: AnomalyType?,
}

export type SerializedOfficialRecord = {
	name: string,
	houseNumber: string,
	skinColor: SerializedColor,
	eyeColor: SerializedColor,
	hairColor: SerializedColor,
	headScale: number,
	bodyScale: number,
	hasBadge: boolean,
}

-- Payload serializado do visitante enviado ao cliente (VisitorArrived)
export type VisitorNetworkPayload = {
	residentId: number,
	scanNote: string?,
	scanNoteArgs: { any }?,
	biometricLensActive: boolean?,
	voiceGlitch: boolean,
	intercomLines: { any },
	intercomLinesPT: { any }?,
	intercomLinesEN: { any }?,
	intercomLinesES: { any }?,
	appearance: SerializedVisitorAppearance,
	officialRecord: SerializedOfficialRecord,
}

-- Decisão do jogador
export type Decision = "ALLOW" | "DENY" | "SQUAD"

-- Entrada no histórico de visitantes processados
export type HistoryRecord = {
	claimedName: string,
	claimedHouseNumber: string,
	officialName: string,
	officialHouse: string,
	hasBadge: boolean,
	isMimic: boolean,
	anomalyDescription: string,
	anomalyArgs: { any }?,
	decision: Decision,
	correct: boolean,
}

-- Resultado da decisão enviado ao cliente (TurnResult)
export type TurnResult = {
	correct: boolean,
	wasMimic: boolean,
	decision: Decision,
	scoreGained: number,
	moneyGained: number,
	message: string?,
	newTotal: number,
	newMoney: number,
	historyRecord: HistoryRecord?,
}

-- Item do catálogo dinâmico da loja
export type ShopEntry = {
	id: string,
	name: string,
	desc: string,
	price: number,
	cost: number,
	level: number,
	maxLevel: number,
	owned: boolean,
	isMax: boolean,
	canBuy: boolean,
	statusText: string,
}

-- Resumo de fim de turno enviado ao cliente (ShiftSummary)
export type ShiftSummary = {
	passed: boolean,
	gameOver: boolean,
	day: number,
	score: number,
	money: number,
	moneyQuota: number,
	integrity: number,
	maxIntegrity: number,
	shiftVisitors: number,
	shiftQuota: number,
	upgrades: { [string]: boolean },
	upgradeLevels: { [string]: number },
	shopCatalog: { ShopEntry },
	passes: { [string]: boolean },
}

-- Estado sincronizado do HUD enviado ao cliente (UpdateHUD)
export type HudPayload = {
	score: number,
	money: number,
	turn: number,
	day: number,
	shiftVisitors: number,
	shiftQuota: number,
	moneyQuota: number,
	integrity: number,
	maxIntegrity: number,
	clearHistory: boolean?,
	upgrades: { [string]: boolean },
	upgradeLevels: { [string]: number },
	shopCatalog: { ShopEntry },
	passes: { [string]: boolean },
}

return GameTypes
