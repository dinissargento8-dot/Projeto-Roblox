--!strict
-- ============================================================================
-- AnomalyConfig.luau (ReplicatedStorage.Shared.AnomalyConfig)
-- Valores reais e chaves de descrição das anomalias (código + manual)
-- ============================================================================

local AnomalyConfig = {}

AnomalyConfig.VALUES = {
	BIG_HEAD_SCALE = 1.62,
	SMALL_HEAD_SCALE = 0.54,
	NECK_EXTRA_HEIGHT = 1.15,
	ARM_LENGTH_MULT = 1.75,
	HEAD_TILT_Z_DEG = 40,
	HEAD_TILT_X_DEG = 12,
}

AnomalyConfig.DESC_KEYS = {
	WRONG_NAME = "ANOM_DESC_WRONG_NAME",
	WRONG_HOUSE_NUMBER = "ANOM_DESC_WRONG_HOUSE",
	NO_BADGE = "ANOM_DESC_NO_BADGE",
	WRONG_EYE_COLOR = "ANOM_DESC_WRONG_EYE",
	WRONG_SKIN_COLOR = "ANOM_DESC_WRONG_SKIN",
	BIG_HEAD = "ANOM_DESC_BIG_HEAD",
	SMALL_HEAD = "ANOM_DESC_SMALL_HEAD",
	PESCOCO_LONGO = "ANOM_DESC_LONG_NECK",
	BRACOS_LONGOS = "ANOM_DESC_LONG_ARMS",
	CABECA_INCLINADA = "ANOM_DESC_HEAD_TILT",
	OLHOS_PRETOS = "ANOM_DESC_VOID_EYES",
	SORRISO_ESTICADO = "ANOM_DESC_STRETCHED_SMILE",
}

return AnomalyConfig
