--!strict
-- ============================================================================
-- ResidentData.luau (ReplicatedStorage.Shared.ResidentData)
-- Base de dados oficial com 16 moradores registados no condomínio
-- ============================================================================

local GameTypes = require(script.Parent.GameTypes)

local ResidentData = {}

export type Resident = GameTypes.Resident

ResidentData.residents = {
	{
		id = 1,
		name = "Henrique Vasconcelos",
		houseNumber = "101A",
		skinColor = Color3.fromRGB(235, 198, 168),
		eyeColor = Color3.fromRGB(65, 48, 30),
		hairColor = Color3.fromRGB(32, 24, 18),
		headScale = 1.0,
		bodyScale = 1.0,
		hasBadge = true,
	},
	{
		id = 2,
		name = "Mariana Albuquerque",
		houseNumber = "102B",
		skinColor = Color3.fromRGB(244, 212, 186),
		eyeColor = Color3.fromRGB(48, 115, 78),
		hairColor = Color3.fromRGB(110, 62, 34),
		headScale = 0.98,
		bodyScale = 0.96,
		hasBadge = true,
	},
	{
		id = 3,
		name = "Tiago Monteiro",
		houseNumber = "104A",
		skinColor = Color3.fromRGB(168, 118, 84),
		eyeColor = Color3.fromRGB(42, 30, 20),
		hairColor = Color3.fromRGB(18, 16, 16),
		headScale = 1.02,
		bodyScale = 1.04,
		hasBadge = true,
	},
	{
		id = 4,
		name = "Sofia Ferreira",
		houseNumber = "105C",
		skinColor = Color3.fromRGB(248, 220, 198),
		eyeColor = Color3.fromRGB(52, 105, 165),
		hairColor = Color3.fromRGB(210, 175, 95),
		headScale = 0.96,
		bodyScale = 0.95,
		hasBadge = true,
	},
	{
		id = 5,
		name = "Gonçalo Henriques",
		houseNumber = "201A",
		skinColor = Color3.fromRGB(218, 176, 142),
		eyeColor = Color3.fromRGB(72, 54, 34),
		hairColor = Color3.fromRGB(48, 34, 24),
		headScale = 1.0,
		bodyScale = 1.02,
		hasBadge = true,
	},
	{
		id = 6,
		name = "Catarina Mendes",
		houseNumber = "202B",
		skinColor = Color3.fromRGB(132, 88, 62),
		eyeColor = Color3.fromRGB(36, 26, 18),
		hairColor = Color3.fromRGB(15, 14, 15),
		headScale = 0.97,
		bodyScale = 0.98,
		hasBadge = true,
	},
	{
		id = 7,
		name = "Diogo Tavares",
		houseNumber = "203A",
		skinColor = Color3.fromRGB(238, 202, 174),
		eyeColor = Color3.fromRGB(85, 95, 72),
		hairColor = Color3.fromRGB(145, 58, 32),
		headScale = 1.03,
		bodyScale = 1.0,
		hasBadge = true,
	},
	{
		id = 8,
		name = "Inês Carvalho",
		houseNumber = "204D",
		skinColor = Color3.fromRGB(245, 214, 190),
		eyeColor = Color3.fromRGB(60, 44, 28),
		hairColor = Color3.fromRGB(28, 22, 20),
		headScale = 0.95,
		bodyScale = 0.94,
		hasBadge = true,
	},
	{
		id = 9,
		name = "Dr. Artur Salgado",
		houseNumber = "301A",
		skinColor = Color3.fromRGB(228, 192, 165),
		eyeColor = Color3.fromRGB(70, 82, 95),
		hairColor = Color3.fromRGB(175, 178, 184),
		headScale = 1.01,
		bodyScale = 0.98,
		hasBadge = true,
	},
	{
		id = 10,
		name = "Leonor Azevedo",
		houseNumber = "302B",
		skinColor = Color3.fromRGB(196, 148, 114),
		eyeColor = Color3.fromRGB(50, 36, 24),
		hairColor = Color3.fromRGB(38, 26, 18),
		headScale = 0.98,
		bodyScale = 0.97,
		hasBadge = true,
	},
	{
		id = 11,
		name = "Rafael Teixeira",
		houseNumber = "303C",
		skinColor = Color3.fromRGB(234, 196, 166),
		eyeColor = Color3.fromRGB(48, 98, 148),
		hairColor = Color3.fromRGB(82, 56, 36),
		headScale = 1.02,
		bodyScale = 1.05,
		hasBadge = true,
	},
	{
		id = 12,
		name = "Mafalda Pinto",
		houseNumber = "304A",
		skinColor = Color3.fromRGB(250, 224, 202),
		eyeColor = Color3.fromRGB(54, 122, 86),
		hairColor = Color3.fromRGB(195, 158, 82),
		headScale = 0.96,
		bodyScale = 0.95,
		hasBadge = true,
	},
	{
		id = 13,
		name = "Nuno Magalhães",
		houseNumber = "401B",
		skinColor = Color3.fromRGB(148, 102, 74),
		eyeColor = Color3.fromRGB(38, 28, 20),
		hairColor = Color3.fromRGB(20, 18, 18),
		headScale = 1.04,
		bodyScale = 1.06,
		hasBadge = true,
	},
	{
		id = 14,
		name = "Filipa Correia",
		houseNumber = "402A",
		skinColor = Color3.fromRGB(240, 205, 178),
		eyeColor = Color3.fromRGB(78, 58, 36),
		hairColor = Color3.fromRGB(96, 42, 28),
		headScale = 0.97,
		bodyScale = 0.96,
		hasBadge = true,
	},
	{
		id = 15,
		name = "Vasco Nogueira",
		houseNumber = "403D",
		skinColor = Color3.fromRGB(222, 182, 150),
		eyeColor = Color3.fromRGB(62, 46, 30),
		hairColor = Color3.fromRGB(30, 24, 20),
		headScale = 1.0,
		bodyScale = 1.01,
		hasBadge = true,
	},
	{
		id = 16,
		name = "Helena Baptista",
		houseNumber = "404B",
		skinColor = Color3.fromRGB(246, 216, 192),
		eyeColor = Color3.fromRGB(58, 110, 155),
		hairColor = Color3.fromRGB(155, 158, 165),
		headScale = 0.98,
		bodyScale = 0.95,
		hasBadge = true,
	},
} :: { Resident }

local function shuffleList(items: { Resident }): { Resident }
	local copy = table.clone(items)
	for i = #copy, 2, -1 do
		local j = math.random(1, i)
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

-- Devolve uma fila baralhada de moradores únicos para o turno (sem estado global partilhado)
function ResidentData.getShuffledPool(count: number?): { Resident }
	local total = #ResidentData.residents
	if total == 0 then
		return {}
	end

	if count == nil then
		return shuffleList(ResidentData.residents)
	end

	if count <= 0 then
		return {}
	end

	local result: { Resident } = {}
	while #result < count do
		local batch = shuffleList(ResidentData.residents)
		if #result > 0 and #batch > 1 and batch[1].id == result[#result].id then
			batch[1], batch[#batch] = batch[#batch], batch[1]
		end
		for _, res in batch do
			table.insert(result, res)
			if #result >= count then
				break
			end
		end
	end

	return result
end

function ResidentData.getRandom(): Resident
	local list = ResidentData.residents
	return list[math.random(1, #list)]
end

function ResidentData.getById(id: number): Resident?
	for _, r in ResidentData.residents do
		if r.id == id then
			return r
		end
	end
	return nil
end

function ResidentData.getAll(): { Resident }
	return ResidentData.residents
end

return ResidentData
