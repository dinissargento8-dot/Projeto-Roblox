--!strict
-- ============================================================================
-- CharacterBuilder.luau (ReplicatedStorage.Shared.CharacterBuilder)
-- Sistema Determinístico de Construção, Vestuário, Crachá e Anomalias 3D
-- ============================================================================

local Workspace = game:GetService("Workspace")

local Shared = script.Parent
local GameTypes = require(Shared.GameTypes)
local ResidentData = require(Shared.ResidentData)
local AnomalyConfig = require(Shared.AnomalyConfig)
local Localization = require(Shared.Localization)

local CharacterBuilder = {}

export type VisualExtras = {
	shirtColor: Color3,
	sleeveColor: Color3,
	pantsColor: Color3,
	shoeColor: Color3,
	hairStyle: string,
	hasGlasses: boolean,
}

export type ResidentPreset = {
	id: number,
	name: string,
	houseNumber: string,
	skinColor: Color3,
	eyeColor: Color3,
	hairColor: Color3,
	shirtColor: Color3,
	sleeveColor: Color3,
	pantsColor: Color3,
	shoeColor: Color3,
	hairStyle: string,
	hasGlasses: boolean,
	headScale: number,
	bodyScale: number,
	hasBadge: boolean,
	roleDescription: string,
}

export type AnimationController = {
	Stop: () -> (),
	SetLookingAtPeephole: (enabled: boolean) -> (),
	SetLookTarget: (target: Vector3 | BasePart) -> (),
	IsRunning: () -> boolean,
}

export type AnimationOptions = {
	lookTarget: (Vector3 | BasePart)?,
	respirationSpeed: number?,
	shiverIntensity: number?,
	enableTwitch: boolean?,
	fastBreathing: boolean?,
}

type VisitorInput = {
	id: number?,
	residentId: number?,
	name: string?,
	houseNumber: string?,
	skinColor: Color3?,
	eyeColor: Color3?,
	hairColor: Color3?,
	headScale: number?,
	bodyScale: number?,
	hasBadge: boolean?,
}

local VISUAL_EXTRAS: { [number]: VisualExtras } = {
	[1] = {
		shirtColor = Color3.fromRGB(46, 74, 112),
		sleeveColor = Color3.fromRGB(46, 74, 112),
		pantsColor = Color3.fromRGB(34, 38, 46),
		shoeColor = Color3.fromRGB(24, 24, 28),
		hairStyle = "SHORT",
		hasGlasses = false,
	},
	[2] = {
		shirtColor = Color3.fromRGB(148, 56, 72),
		sleeveColor = Color3.fromRGB(148, 56, 72),
		pantsColor = Color3.fromRGB(42, 46, 58),
		shoeColor = Color3.fromRGB(35, 28, 28),
		hairStyle = "LONG",
		hasGlasses = false,
	},
	[3] = {
		shirtColor = Color3.fromRGB(54, 86, 66),
		sleeveColor = Color3.fromRGB(168, 118, 84),
		pantsColor = Color3.fromRGB(48, 52, 60),
		shoeColor = Color3.fromRGB(28, 28, 30),
		hairStyle = "FADE",
		hasGlasses = false,
	},
	[4] = {
		shirtColor = Color3.fromRGB(212, 206, 194),
		sleeveColor = Color3.fromRGB(212, 206, 194),
		pantsColor = Color3.fromRGB(56, 78, 112),
		shoeColor = Color3.fromRGB(220, 220, 225),
		hairStyle = "BOB",
		hasGlasses = true,
	},
	[5] = {
		shirtColor = Color3.fromRGB(68, 64, 60),
		sleeveColor = Color3.fromRGB(68, 64, 60),
		pantsColor = Color3.fromRGB(32, 34, 40),
		shoeColor = Color3.fromRGB(22, 22, 25),
		hairStyle = "SHORT",
		hasGlasses = false,
	},
	[6] = {
		shirtColor = Color3.fromRGB(185, 134, 54),
		sleeveColor = Color3.fromRGB(185, 134, 54),
		pantsColor = Color3.fromRGB(36, 38, 44),
		shoeColor = Color3.fromRGB(28, 24, 22),
		hairStyle = "BUN",
		hasGlasses = false,
	},
	[7] = {
		shirtColor = Color3.fromRGB(44, 52, 66),
		sleeveColor = Color3.fromRGB(44, 52, 66),
		pantsColor = Color3.fromRGB(82, 74, 62),
		shoeColor = Color3.fromRGB(46, 34, 26),
		hairStyle = "SHORT",
		hasGlasses = false,
	},
	[8] = {
		shirtColor = Color3.fromRGB(76, 58, 98),
		sleeveColor = Color3.fromRGB(76, 58, 98),
		pantsColor = Color3.fromRGB(34, 36, 42),
		shoeColor = Color3.fromRGB(24, 24, 28),
		hairStyle = "LONG",
		hasGlasses = false,
	},
	[9] = {
		shirtColor = Color3.fromRGB(224, 228, 234),
		sleeveColor = Color3.fromRGB(224, 228, 234),
		pantsColor = Color3.fromRGB(42, 46, 54),
		shoeColor = Color3.fromRGB(24, 24, 26),
		hairStyle = "SHORT",
		hasGlasses = true,
	},
	[10] = {
		shirtColor = Color3.fromRGB(48, 92, 88),
		sleeveColor = Color3.fromRGB(48, 92, 88),
		pantsColor = Color3.fromRGB(38, 42, 48),
		shoeColor = Color3.fromRGB(28, 26, 26),
		hairStyle = "BOB",
		hasGlasses = false,
	},
	[11] = {
		shirtColor = Color3.fromRGB(132, 52, 46),
		sleeveColor = Color3.fromRGB(234, 196, 166),
		pantsColor = Color3.fromRGB(44, 58, 82),
		shoeColor = Color3.fromRGB(32, 32, 36),
		hairStyle = "FADE",
		hasGlasses = false,
	},
	[12] = {
		shirtColor = Color3.fromRGB(64, 98, 72),
		sleeveColor = Color3.fromRGB(64, 98, 72),
		pantsColor = Color3.fromRGB(46, 46, 52),
		shoeColor = Color3.fromRGB(34, 30, 28),
		hairStyle = "LONG",
		hasGlasses = false,
	},
	[13] = {
		shirtColor = Color3.fromRGB(38, 42, 50),
		sleeveColor = Color3.fromRGB(38, 42, 50),
		pantsColor = Color3.fromRGB(28, 30, 36),
		shoeColor = Color3.fromRGB(20, 20, 22),
		hairStyle = "FADE",
		hasGlasses = false,
	},
	[14] = {
		shirtColor = Color3.fromRGB(166, 94, 62),
		sleeveColor = Color3.fromRGB(166, 94, 62),
		pantsColor = Color3.fromRGB(40, 44, 52),
		shoeColor = Color3.fromRGB(32, 26, 24),
		hairStyle = "BUN",
		hasGlasses = true,
	},
	[15] = {
		shirtColor = Color3.fromRGB(58, 76, 96),
		sleeveColor = Color3.fromRGB(58, 76, 96),
		pantsColor = Color3.fromRGB(36, 38, 44),
		shoeColor = Color3.fromRGB(24, 24, 28),
		hairStyle = "SHORT",
		hasGlasses = false,
	},
	[16] = {
		shirtColor = Color3.fromRGB(88, 66, 84),
		sleeveColor = Color3.fromRGB(88, 66, 84),
		pantsColor = Color3.fromRGB(44, 46, 54),
		shoeColor = Color3.fromRGB(30, 28, 30),
		hairStyle = "BOB",
		hasGlasses = false,
	},
}

local function getPreset(residentOrId: number | VisitorInput | GameTypes.Resident, lang: string?): ResidentPreset
	local targetId = 1
	if type(residentOrId) == "number" then
		targetId = residentOrId
	elseif type(residentOrId) == "table" then
		targetId = residentOrId.id or residentOrId.residentId or 1
	end

	local normalizedId = ((targetId - 1) % #ResidentData.residents) + 1
	local baseRes = ResidentData.getById(targetId) or ResidentData.residents[normalizedId] or ResidentData.residents[1]
	local extras = VISUAL_EXTRAS[baseRes.id] or VISUAL_EXTRAS[1]
	local roleKey = (baseRes.id == 9) and "ROLE_DOCTOR" or "ROLE_RESIDENT"

	-- headScale mantém sempre o valor base do ResidentData para evitar dupla escala
	-- quando ApplyHeadScaleOverride for chamado nas anomalias BIG_HEAD / SMALL_HEAD.
	local copy: ResidentPreset = {
		id = baseRes.id,
		name = baseRes.name,
		houseNumber = baseRes.houseNumber,
		skinColor = baseRes.skinColor,
		eyeColor = baseRes.eyeColor,
		hairColor = baseRes.hairColor,
		shirtColor = extras.shirtColor,
		sleeveColor = extras.sleeveColor,
		pantsColor = extras.pantsColor,
		shoeColor = extras.shoeColor,
		hairStyle = extras.hairStyle,
		hasGlasses = extras.hasGlasses,
		headScale = baseRes.headScale,
		bodyScale = baseRes.bodyScale,
		hasBadge = baseRes.hasBadge,
		roleDescription = Localization.get(lang, roleKey, baseRes.houseNumber),
	}

	if type(residentOrId) == "table" then
		if residentOrId.name then copy.name = residentOrId.name end
		if residentOrId.houseNumber then copy.houseNumber = residentOrId.houseNumber end
		if residentOrId.skinColor then copy.skinColor = residentOrId.skinColor end
		if residentOrId.eyeColor then copy.eyeColor = residentOrId.eyeColor end
		if residentOrId.hairColor then copy.hairColor = residentOrId.hairColor end
		if residentOrId.bodyScale then copy.bodyScale = residentOrId.bodyScale end
		if residentOrId.hasBadge ~= nil then copy.hasBadge = residentOrId.hasBadge end
	end

	return copy
end

function CharacterBuilder.GetResidentPreset(idOrResident: number | VisitorInput | GameTypes.Resident, lang: string?): ResidentPreset
	return getPreset(idOrResident, lang)
end

local function weldParts(part0: BasePart, part1: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = part0
	w.Part1 = part1
	w.Parent = part1
end

-- Desativa temporariamente os WeldConstraints ligados à cabeça antes de alterar
-- CFrame/Size das partes filhas para que o motor de física recalcule o offset relativo.
local function transformHeadWeldedParts(
	npcModel: Model,
	head: BasePart,
	upperTorso: BasePart?,
	transformFn: (part: BasePart) -> ()
)
	local processed: { [BasePart]: boolean } = { [head] = true }
	if upperTorso then
		processed[upperTorso] = true
	end

	for _, desc in npcModel:GetDescendants() do
		if desc:IsA("WeldConstraint") and (desc.Part0 == head or desc.Part1 == head) then
			local other = (desc.Part0 == head) and desc.Part1 or desc.Part0
			if other and other:IsA("BasePart") and not processed[other] then
				processed[other] = true
				local wasEnabled = desc.Enabled
				desc.Enabled = false
				transformFn(other)
				desc.Enabled = wasEnabled
			end
		end
	end
end

-- Mantém apenas o crachá 3D no peito (essencial para detetar NO_BADGE no Olho Mágico),
-- sem SurfaceGui (que não renderiza dentro de ViewportFrame).
local function createOfficialChestBadge(npcModel: Model, upperTorso: BasePart, bs: number)
	local badgeCard = Instance.new("Part")
	badgeCard.Name = "Cracha"
	badgeCard.Size = Vector3.new(0.46, 0.60, 0.05) * bs
	badgeCard.Color = Color3.fromRGB(242, 244, 248)
	badgeCard.Material = Enum.Material.SmoothPlastic
	badgeCard.CanCollide = false
	badgeCard.Massless = true
	badgeCard.CastShadow = false
	badgeCard.CFrame = upperTorso.CFrame * CFrame.new(0.50 * bs, 0.28 * bs, -0.53 * bs)
	badgeCard.Parent = npcModel
	weldParts(upperTorso, badgeCard)

	local clip = Instance.new("Part")
	clip.Name = "ClipCracha"
	clip.Size = Vector3.new(0.18, 0.12, 0.07) * bs
	clip.Color = Color3.fromRGB(165, 172, 182)
	clip.Material = Enum.Material.Metal
	clip.CanCollide = false
	clip.Massless = true
	clip.CastShadow = false
	clip.CFrame = badgeCard.CFrame * CFrame.new(0, 0.31 * bs, 0)
	clip.Parent = npcModel
	weldParts(badgeCard, clip)
end

local function createR15Rig(preset: ResidentPreset): Model
	local npcModel = Instance.new("Model")
	npcModel.Name = "NPC_" .. string.gsub(preset.name, "%s+", "_")

	local bs = preset.bodyScale
	local hs = preset.headScale

	local function createPart(name: string, size: Vector3, color: Color3, worldCF: CFrame, mat: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = worldCF
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.Anchored = false
		p.Massless = true
		p.CastShadow = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = npcModel
		return p
	end

	local function createMotor6D(name: string, part0: BasePart, part1: BasePart, c0: CFrame, c1: CFrame): Motor6D
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0 = part0
		m.Part1 = part1
		m.C0 = c0
		m.C1 = c1
		m.Parent = part0
		return m
	end

	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 1) * bs
	hrp.CFrame = CFrame.new(0, 0, 0)
	hrp.Transparency = 1
	hrp.CanCollide = false
	hrp.Anchored = true
	hrp.Parent = npcModel
	npcModel.PrimaryPart = hrp

	local lowerTorsoCF = CFrame.new(0, 0, 0)
	local upperTorsoCF = CFrame.new(0, 1.2 * bs, 0)

	local lowerTorso = createPart("LowerTorso", Vector3.new(2.0, 0.8, 1.0) * bs, preset.pantsColor, lowerTorsoCF, Enum.Material.Fabric)
	local upperTorso = createPart("UpperTorso", Vector3.new(2.0, 1.6, 1.0) * bs, preset.shirtColor, upperTorsoCF, Enum.Material.Fabric)

	local collar = createPart("GolaCamisa", Vector3.new(0.85, 0.16, 0.85) * bs, Color3.fromRGB(232, 236, 242), upperTorsoCF * CFrame.new(0, 0.82 * bs, 0), Enum.Material.Fabric)
	weldParts(upperTorso, collar)

	local headSize = Vector3.new(1.22, 1.24, 1.22) * hs * bs
	local headY = (2.0 * bs) + (headSize.Y * 0.5)
	local headCF = CFrame.new(0, headY, 0)
	local head = createPart("Head", headSize, preset.skinColor, headCF, Enum.Material.SmoothPlastic)

	local headMesh = Instance.new("SpecialMesh")
	headMesh.MeshType = Enum.MeshType.Head
	headMesh.Scale = Vector3.new(1.16, 1.16, 1.16)
	headMesh.Parent = head

	local frontZ = -(headSize.Z * 1.16 * 0.5)

	local function createDetailedEye(sideName: string, xFactor: number)
		local eyeX = xFactor * headSize.X
		local eyeY = 0.10 * headSize.Y

		local sclera = createPart(
			sideName .. "_Sclera",
			Vector3.new(0.24 * hs * bs, 0.18 * hs * bs, 0.05 * hs * bs),
			Color3.fromRGB(246, 248, 250),
			headCF * CFrame.new(eyeX, eyeY, frontZ + 0.01),
			Enum.Material.SmoothPlastic
		)
		weldParts(head, sclera)

		local iris = createPart(
			sideName,
			Vector3.new(0.14 * hs * bs, 0.15 * hs * bs, 0.06 * hs * bs),
			preset.eyeColor,
			headCF * CFrame.new(eyeX, eyeY, frontZ),
			Enum.Material.SmoothPlastic
		)
		weldParts(head, iris)

		local brow = createPart(
			sideName .. "_Sobrancelha",
			Vector3.new(0.26 * hs * bs, 0.05 * hs * bs, 0.06 * hs * bs),
			preset.hairColor,
			headCF * CFrame.new(eyeX, eyeY + (0.14 * headSize.Y), frontZ),
			Enum.Material.SmoothPlastic
		)
		weldParts(head, brow)
	end

	createDetailedEye("OlhoEsq", -0.22)
	createDetailedEye("OlhoDir", 0.22)

	local nose = createPart(
		"Nariz",
		Vector3.new(0.11 * hs * bs, 0.16 * hs * bs, 0.10 * hs * bs),
		preset.skinColor:Lerp(Color3.fromRGB(160, 110, 90), 0.18),
		headCF * CFrame.new(0, -0.04 * headSize.Y, frontZ - 0.02),
		Enum.Material.SmoothPlastic
	)
	weldParts(head, nose)

	local mouth = createPart(
		"BocaNormal",
		Vector3.new(0.32 * hs * bs, 0.05 * hs * bs, 0.05 * hs * bs),
		Color3.fromRGB(145, 78, 78),
		headCF * CFrame.new(0, -0.24 * headSize.Y, frontZ + 0.005),
		Enum.Material.SmoothPlastic
	)
	weldParts(head, mouth)

	if preset.hasGlasses then
		for _, xG in { -0.22, 0.22 } do
			local frameG = createPart(
				"ArmacaoOculos",
				Vector3.new(0.32 * hs * bs, 0.22 * hs * bs, 0.05 * hs * bs),
				Color3.fromRGB(28, 30, 36),
				headCF * CFrame.new(xG * headSize.X, 0.10 * headSize.Y, frontZ - 0.025),
				Enum.Material.Metal
			)
			weldParts(head, frameG)
		end
		local bridge = createPart(
			"PonteOculos",
			Vector3.new(0.16 * hs * bs, 0.04 * hs * bs, 0.05 * hs * bs),
			Color3.fromRGB(28, 30, 36),
			headCF * CFrame.new(0, 0.12 * headSize.Y, frontZ - 0.025),
			Enum.Material.Metal
		)
		weldParts(head, bridge)
	end

	local topHair = createPart(
		"CabeloTopo",
		Vector3.new(1.38 * hs * bs, 0.34 * hs * bs, 1.38 * hs * bs),
		preset.hairColor,
		headCF * CFrame.new(0, 0.56 * headSize.Y, 0.03 * headSize.Z),
		Enum.Material.SmoothPlastic
	)
	weldParts(head, topHair)

	local backHairH = (preset.hairStyle == "LONG") and (1.35 * hs * bs) or ((preset.hairStyle == "BOB") and (0.85 * hs * bs) or (0.62 * hs * bs))
	local backHairY = (preset.hairStyle == "LONG") and (-0.12 * headSize.Y) or ((preset.hairStyle == "BOB") and (0.04 * headSize.Y) or (0.14 * headSize.Y))
	local backHair = createPart(
		"CabeloTras",
		Vector3.new(1.36 * hs * bs, backHairH, 0.42 * hs * bs),
		preset.hairColor,
		headCF * CFrame.new(0, backHairY, 0.52 * headSize.Z),
		Enum.Material.SmoothPlastic
	)
	weldParts(head, backHair)

	if preset.hairStyle == "BUN" then
		local bun = createPart(
			"CoqueCabelo",
			Vector3.new(0.56 * hs * bs, 0.56 * hs * bs, 0.56 * hs * bs),
			preset.hairColor,
			headCF * CFrame.new(0, 0.72 * headSize.Y, 0.42 * headSize.Z),
			Enum.Material.SmoothPlastic
		)
		bun.Shape = Enum.PartType.Ball
		weldParts(head, bun)
	end

	local leftUpperArm = createPart("LeftUpperArm", Vector3.new(0.75, 1.15, 0.75) * bs, preset.sleeveColor, CFrame.new(-1.38 * bs, 1.42 * bs, 0), Enum.Material.Fabric)
	local leftLowerArm = createPart("LeftLowerArm", Vector3.new(0.72, 1.10, 0.72) * bs, preset.skinColor, CFrame.new(-1.38 * bs, 0.30 * bs, 0), Enum.Material.SmoothPlastic)
	local leftHand = createPart("LeftHand", Vector3.new(0.70, 0.52, 0.70) * bs, preset.skinColor, CFrame.new(-1.38 * bs, -0.50 * bs, 0), Enum.Material.SmoothPlastic)

	local rightUpperArm = createPart("RightUpperArm", Vector3.new(0.75, 1.15, 0.75) * bs, preset.sleeveColor, CFrame.new(1.38 * bs, 1.42 * bs, 0), Enum.Material.Fabric)
	local rightLowerArm = createPart("RightLowerArm", Vector3.new(0.72, 1.10, 0.72) * bs, preset.skinColor, CFrame.new(1.38 * bs, 0.30 * bs, 0), Enum.Material.SmoothPlastic)
	local rightHand = createPart("RightHand", Vector3.new(0.70, 0.52, 0.70) * bs, preset.skinColor, CFrame.new(1.38 * bs, -0.50 * bs, 0), Enum.Material.SmoothPlastic)

	local leftUpperLeg = createPart("LeftUpperLeg", Vector3.new(0.88, 1.20, 0.88) * bs, preset.pantsColor, CFrame.new(-0.50 * bs, -1.00 * bs, 0), Enum.Material.Fabric)
	local leftLowerLeg = createPart("LeftLowerLeg", Vector3.new(0.84, 1.20, 0.84) * bs, preset.pantsColor, CFrame.new(-0.50 * bs, -2.20 * bs, 0), Enum.Material.Fabric)
	local leftFoot = createPart("LeftFoot", Vector3.new(0.88, 0.52, 1.18) * bs, preset.shoeColor, CFrame.new(-0.50 * bs, -3.06 * bs, -0.12 * bs), Enum.Material.SmoothPlastic)

	local rightUpperLeg = createPart("RightUpperLeg", Vector3.new(0.88, 1.20, 0.88) * bs, preset.pantsColor, CFrame.new(0.50 * bs, -1.00 * bs, 0), Enum.Material.Fabric)
	local rightLowerLeg = createPart("RightLowerLeg", Vector3.new(0.84, 1.20, 0.84) * bs, preset.pantsColor, CFrame.new(0.50 * bs, -2.20 * bs, 0), Enum.Material.Fabric)
	local rightFoot = createPart("RightFoot", Vector3.new(0.88, 0.52, 1.18) * bs, preset.shoeColor, CFrame.new(0.50 * bs, -3.06 * bs, -0.12 * bs), Enum.Material.SmoothPlastic)

	createMotor6D("Root", hrp, lowerTorso, CFrame.new(0, 0, 0), CFrame.new(0, 0, 0))
	createMotor6D("Waist", lowerTorso, upperTorso, CFrame.new(0, 0.4 * bs, 0), CFrame.new(0, -0.8 * bs, 0))
	createMotor6D("Neck", upperTorso, head, CFrame.new(0, 0.8 * bs, 0), CFrame.new(0, -headSize.Y * 0.5, 0))

	createMotor6D("LeftShoulder", upperTorso, leftUpperArm, CFrame.new(-1.38 * bs, 0.60 * bs, 0), CFrame.new(0, 0.38 * bs, 0))
	createMotor6D("LeftElbow", leftUpperArm, leftLowerArm, CFrame.new(0, -0.57 * bs, 0), CFrame.new(0, 0.55 * bs, 0))
	createMotor6D("LeftWrist", leftLowerArm, leftHand, CFrame.new(0, -0.55 * bs, 0), CFrame.new(0, 0.25 * bs, 0))

	createMotor6D("RightShoulder", upperTorso, rightUpperArm, CFrame.new(1.38 * bs, 0.60 * bs, 0), CFrame.new(0, 0.38 * bs, 0))
	createMotor6D("RightElbow", rightUpperArm, rightLowerArm, CFrame.new(0, -0.57 * bs, 0), CFrame.new(0, 0.55 * bs, 0))
	createMotor6D("RightWrist", rightLowerArm, rightHand, CFrame.new(0, -0.55 * bs, 0), CFrame.new(0, 0.25 * bs, 0))

	createMotor6D("LeftHip", lowerTorso, leftUpperLeg, CFrame.new(-0.50 * bs, -0.40 * bs, 0), CFrame.new(0, 0.60 * bs, 0))
	createMotor6D("LeftKnee", leftUpperLeg, leftLowerLeg, CFrame.new(0, -0.60 * bs, 0), CFrame.new(0, 0.60 * bs, 0))
	createMotor6D("LeftAnkle", leftLowerLeg, leftFoot, CFrame.new(0, -0.60 * bs, 0), CFrame.new(0, 0.26 * bs, 0.12 * bs))

	createMotor6D("RightHip", lowerTorso, rightUpperLeg, CFrame.new(0.50 * bs, -0.40 * bs, 0), CFrame.new(0, 0.60 * bs, 0))
	createMotor6D("RightKnee", rightUpperLeg, rightLowerLeg, CFrame.new(0, -0.60 * bs, 0), CFrame.new(0, 0.60 * bs, 0))
	createMotor6D("RightAnkle", rightLowerLeg, rightFoot, CFrame.new(0, -0.60 * bs, 0), CFrame.new(0, 0.26 * bs, 0.12 * bs))

	if preset.hasBadge then
		createOfficialChestBadge(npcModel, upperTorso, bs)
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.MaxHealth = 100
	humanoid.Health = 100
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.Parent = npcModel

	return npcModel
end

function CharacterBuilder.ApplyElongatedNeck(npcModel: Model, extraHeight: number?)
	local height = extraHeight or AnomalyConfig.VALUES.NECK_EXTRA_HEIGHT
	local upperTorso = npcModel:FindFirstChild("UpperTorso") :: BasePart?
	local head = npcModel:FindFirstChild("Head") :: BasePart?
	if not upperTorso or not head then
		return
	end

	local neck = upperTorso:FindFirstChild("Neck") :: Motor6D?
	if neck then
		neck.C0 = neck.C0 * CFrame.new(0, height, 0)
	end

	local delta = Vector3.new(0, height, 0)
	head.CFrame = head.CFrame + delta
	transformHeadWeldedParts(npcModel, head, upperTorso, function(other)
		other.CFrame = other.CFrame + delta
	end)

	local neckFlesh = Instance.new("Part")
	neckFlesh.Name = "PescocoAlongadoFlesh"
	neckFlesh.Shape = Enum.PartType.Cylinder
	neckFlesh.Size = Vector3.new(height + 0.55, 0.56, 0.56)
	neckFlesh.Color = head.Color
	neckFlesh.Material = Enum.Material.SmoothPlastic
	neckFlesh.CanCollide = false
	neckFlesh.Massless = true
	neckFlesh.CastShadow = true
	neckFlesh.CFrame = upperTorso.CFrame * CFrame.new(0, 0.8 + height * 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2)
	neckFlesh.Parent = npcModel
	weldParts(upperTorso, neckFlesh)
end

function CharacterBuilder.ApplyElongatedArms(npcModel: Model, lengthMultiplier: number?)
	local mult = lengthMultiplier or AnomalyConfig.VALUES.ARM_LENGTH_MULT
	local upperTorso = npcModel:FindFirstChild("UpperTorso") :: BasePart?
	if not upperTorso then
		return
	end

	local bs = upperTorso.Size.X / 2.0

	for _, side in { "Left", "Right" } do
		local xSign = (side == "Left") and -1 or 1
		local upper = npcModel:FindFirstChild(side .. "UpperArm") :: BasePart?
		local lower = npcModel:FindFirstChild(side .. "LowerArm") :: BasePart?
		local hand = npcModel:FindFirstChild(side .. "Hand") :: BasePart?

		if upper and lower and hand then
			local origUpperY = upper.Size.Y
			local origLowerY = lower.Size.Y
			local newUpperY = origUpperY * mult
			local newLowerY = origLowerY * mult

			upper.Size = Vector3.new(upper.Size.X * 0.9, newUpperY, upper.Size.Z * 0.9)
			lower.Size = Vector3.new(lower.Size.X * 0.9, newLowerY, lower.Size.Z * 0.9)

			local shoulderOffset = CFrame.new(xSign * 1.38 * bs, 0.78 * bs, 0)
			local shoulderPos = upperTorso.CFrame * shoulderOffset
			upper.CFrame = shoulderPos * CFrame.new(0, -newUpperY * 0.5, 0)
			lower.CFrame = shoulderPos * CFrame.new(0, -newUpperY - newLowerY * 0.5, 0)
			hand.CFrame = shoulderPos * CFrame.new(0, -newUpperY - newLowerY - hand.Size.Y * 0.45, 0)

			local shoulder = upperTorso:FindFirstChild(side .. "Shoulder") :: Motor6D?
			local elbow = upper:FindFirstChild(side .. "Elbow") :: Motor6D?
			local wrist = lower:FindFirstChild(side .. "Wrist") :: Motor6D?
			if shoulder then
				shoulder.C0 = shoulderOffset
				shoulder.C1 = CFrame.new(0, newUpperY * 0.5, 0)
			end
			if elbow then
				elbow.C0 = CFrame.new(0, -newUpperY * 0.5, 0)
				elbow.C1 = CFrame.new(0, newLowerY * 0.5, 0)
			end
			if wrist then
				wrist.C0 = CFrame.new(0, -newLowerY * 0.5, 0)
			end
		end
	end
end

function CharacterBuilder.ApplyUnnaturalHeadTilt(npcModel: Model, angleZDeg: number?, angleXDeg: number?)
	local tiltZ = math.rad(angleZDeg or AnomalyConfig.VALUES.HEAD_TILT_Z_DEG)
	local tiltX = math.rad(angleXDeg or AnomalyConfig.VALUES.HEAD_TILT_X_DEG)
	local upperTorso = npcModel:FindFirstChild("UpperTorso") :: BasePart?
	local head = npcModel:FindFirstChild("Head") :: BasePart?
	local neck = upperTorso and upperTorso:FindFirstChild("Neck") :: Motor6D?

	npcModel:SetAttribute("HeadTiltZ", tiltZ)
	npcModel:SetAttribute("HeadTiltX", tiltX)

	if neck then
		neck.C0 = neck.C0 * CFrame.Angles(tiltX, math.rad(6), tiltZ)
	end

	if head and upperTorso then
		local pivotCF = upperTorso.CFrame * CFrame.new(0, 0.85, 0)
		local rotCF = pivotCF * CFrame.Angles(tiltX, math.rad(6), tiltZ) * pivotCF:Inverse()

		head.CFrame = rotCF * head.CFrame
		transformHeadWeldedParts(npcModel, head, upperTorso, function(other)
			other.CFrame = rotCF * other.CFrame
		end)
	end
end

function CharacterBuilder.ApplyVoidOrPaleEyes(npcModel: Model, isPaleGlow: boolean?, customColor: Color3?)
	local leftEye = npcModel:FindFirstChild("OlhoEsq") :: BasePart?
	local rightEye = npcModel:FindFirstChild("OlhoDir") :: BasePart?
	local leftSclera = npcModel:FindFirstChild("OlhoEsq_Sclera") :: BasePart?
	local rightSclera = npcModel:FindFirstChild("OlhoDir_Sclera") :: BasePart?

	if isPaleGlow then
		local glowCol = customColor or Color3.fromRGB(235, 30, 30)
		for _, eye in { leftEye, rightEye } do
			if eye then
				eye.Color = glowCol
				eye.Material = Enum.Material.Neon
				eye.Size = eye.Size * 1.25
			end
		end
	else
		local voidColor = Color3.fromRGB(5, 5, 8)
		for _, part in { leftEye, rightEye, leftSclera, rightSclera } do
			if part then
				part.Color = voidColor
				part.Material = Enum.Material.SmoothPlastic
				part.Size = Vector3.new(part.Size.X * 1.25, part.Size.Y * 1.45, part.Size.Z * 1.2)
			end
		end
	end
end

function CharacterBuilder.ApplyStretchedSmile(npcModel: Model)
	local head = npcModel:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end

	local oldMouth = npcModel:FindFirstChild("BocaNormal")
	if oldMouth then
		oldMouth:Destroy()
	end

	local frontZ = -(head.Size.Z * 1.16 * 0.5)

	local mouthCreep = Instance.new("Part")
	mouthCreep.Name = "StretchedSmilePart"
	mouthCreep.Size = Vector3.new(head.Size.X * 0.86, head.Size.Y * 0.22, 0.08)
	mouthCreep.Color = Color3.fromRGB(16, 4, 4)
	mouthCreep.Material = Enum.Material.SmoothPlastic
	mouthCreep.CanCollide = false
	mouthCreep.Massless = true
	mouthCreep.CastShadow = false
	mouthCreep.CFrame = head.CFrame * CFrame.new(0, -0.22 * head.Size.Y, frontZ - 0.01)
	mouthCreep.Parent = npcModel
	weldParts(head, mouthCreep)

	local teeth = Instance.new("Part")
	teeth.Name = "StretchedTeethPart"
	teeth.Size = Vector3.new(head.Size.X * 0.78, head.Size.Y * 0.11, 0.09)
	teeth.Color = Color3.fromRGB(246, 242, 224)
	teeth.Material = Enum.Material.Neon
	teeth.CanCollide = false
	teeth.Massless = true
	teeth.CastShadow = false
	teeth.CFrame = mouthCreep.CFrame * CFrame.new(0, 0, -0.005)
	teeth.Parent = npcModel
	weldParts(mouthCreep, teeth)
end

function CharacterBuilder.ApplySkinColorOverride(npcModel: Model, newSkin: Color3)
	for _, partName in { "Head", "Nariz", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand" } do
		local p = npcModel:FindFirstChild(partName) :: BasePart?
		if p then
			p.Color = newSkin
		end
	end
end

function CharacterBuilder.ApplyHeadScaleOverride(npcModel: Model, factor: number)
	local head = npcModel:FindFirstChild("Head") :: BasePart?
	local upperTorso = npcModel:FindFirstChild("UpperTorso") :: BasePart?
	if not head or not upperTorso then
		return
	end

	local oldSize = head.Size
	local newSize = oldSize * factor
	local deltaY = (newSize.Y - oldSize.Y) * 0.5
	local oldCenter = head.Position

	head.Size = newSize
	head.CFrame = head.CFrame + Vector3.new(0, deltaY, 0)

	local neck = upperTorso:FindFirstChild("Neck") :: Motor6D?
	if neck then
		neck.C1 = CFrame.new(0, -newSize.Y * 0.5, 0)
	end

	transformHeadWeldedParts(npcModel, head, upperTorso, function(other)
		local rel = other.Position - oldCenter
		other.Size = other.Size * factor
		other.CFrame = CFrame.new(head.Position + rel * factor) * other.CFrame.Rotation
	end)
end

function CharacterBuilder.ApplyNoShadow(npcModel: Model)
	for _, desc in npcModel:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.CastShadow = false
		end
	end
end

function CharacterBuilder.ApplyMimicAnomalies(npcModel: Model, anomalyType: string?, preset: ResidentPreset?)
	local at = string.upper(anomalyType or "")

	if at == "NO_BADGE" then
		for _, name in { "Cracha", "ClipCracha" } do
			local b = npcModel:FindFirstChild(name)
			if b then
				b:Destroy()
			end
		end
	elseif at == "PESCOCO_LONGO" or at == "GIRAFFE_NECK" then
		CharacterBuilder.ApplyElongatedNeck(npcModel, AnomalyConfig.VALUES.NECK_EXTRA_HEIGHT)
	elseif at == "BRACOS_LONGOS" or at == "LONG_ARMS" then
		CharacterBuilder.ApplyElongatedArms(npcModel, AnomalyConfig.VALUES.ARM_LENGTH_MULT)
	elseif at == "CABECA_INCLINADA" or at == "HEAD_TILT" then
		CharacterBuilder.ApplyUnnaturalHeadTilt(npcModel, AnomalyConfig.VALUES.HEAD_TILT_Z_DEG, AnomalyConfig.VALUES.HEAD_TILT_X_DEG)
	elseif at == "OLHOS_PRETOS" or at == "VOID_EYES" then
		CharacterBuilder.ApplyVoidOrPaleEyes(npcModel, false)
	elseif at == "BRILHO_PALIDO" or at == "PALE_GLOW" or at == "WRONG_EYE_COLOR" then
		local eyeCol = (preset and preset.eyeColor) or Color3.fromRGB(235, 25, 25)
		CharacterBuilder.ApplyVoidOrPaleEyes(npcModel, true, eyeCol)
	elseif at == "WRONG_SKIN_COLOR" then
		local skinCol = (preset and preset.skinColor) or Color3.fromRGB(152, 182, 148)
		CharacterBuilder.ApplySkinColorOverride(npcModel, skinCol)
	elseif at == "SORRISO_ESTICADO" or at == "STRETCHED_SMILE" then
		CharacterBuilder.ApplyStretchedSmile(npcModel)
	elseif at == "BIG_HEAD" then
		CharacterBuilder.ApplyHeadScaleOverride(npcModel, AnomalyConfig.VALUES.BIG_HEAD_SCALE)
	elseif at == "SMALL_HEAD" then
		CharacterBuilder.ApplyHeadScaleOverride(npcModel, AnomalyConfig.VALUES.SMALL_HEAD_SCALE)
	elseif at == "SEM_SOMBRA" or at == "NO_SHADOW" then
		CharacterBuilder.ApplyNoShadow(npcModel)
	end
end

local function scaledC0(c0: CFrame, scale: number): CFrame
	return CFrame.new(c0.Position * scale) * c0.Rotation
end

function CharacterBuilder.StartProceduralAnimations(
	npcModel: Model,
	isMimic: boolean,
	options: AnimationOptions?
): AnimationController
	local opt = options or {}
	local running = true
	local lookingAtPeephole = true

	local upperTorso = npcModel:FindFirstChild("UpperTorso") :: BasePart?
	local lowerTorso = npcModel:FindFirstChild("LowerTorso") :: BasePart?
	local head = npcModel:FindFirstChild("Head") :: BasePart?

	if not upperTorso or not head then
		return {
			Stop = function()
				running = false
			end,
			SetLookingAtPeephole = function(_) end,
			SetLookTarget = function(_) end,
			IsRunning = function()
				return false
			end,
		}
	end

	local waist = lowerTorso and lowerTorso:FindFirstChild("Waist") :: Motor6D?
	local neck = upperTorso:FindFirstChild("Neck") :: Motor6D?
	local leftLowerArm = npcModel:FindFirstChild("LeftLowerArm") :: BasePart?
	local leftWrist = leftLowerArm and leftLowerArm:FindFirstChild("LeftWrist") :: Motor6D?

	local origWaistC0 = waist and waist.C0 or CFrame.new()
	local origNeckC0 = neck and neck.C0 or CFrame.new()
	local origWristC0 = leftWrist and leftWrist.C0 or CFrame.new()

	local explicitTarget: (Vector3 | BasePart)? = opt.lookTarget
	local function resolvePeepholePosition(): Vector3
		if explicitTarget then
			if typeof(explicitTarget) == "Vector3" then
				return explicitTarget
			elseif typeof(explicitTarget) == "Instance" and explicitTarget:IsA("BasePart") then
				return explicitTarget.Position
			end
		end

		local room = Workspace:FindFirstChild("SalaSegurança")
		if room then
			local peep = room:FindFirstChild("OlhoMagico", true)
			if peep and peep:IsA("BasePart") then
				return peep.Position
			end
		end

		return Vector3.new(0, 5.4, -10)
	end

	local respSpeed = opt.respirationSpeed or (opt.fastBreathing and 7.5 or 2.2)
	local respAmp = 0.025
	local shiverAmp = opt.shiverIntensity or (isMimic and 0.012 or 0)
	local enableTwitch = if opt.enableTwitch ~= nil then opt.enableTwitch else isMimic

	local twitchTimer = math.random(2, 4)
	local isTwitching = false

	task.spawn(function()
		local waitedParent = 0
		while running and not npcModel:IsDescendantOf(game) and waitedParent < 5.0 do
			waitedParent += task.wait(0.05)
		end
		if not running or not npcModel:IsDescendantOf(game) then
			return
		end

		local elapsed = 0

		while running and npcModel:IsDescendantOf(game) do
			local dt = task.wait(1 / 30)
			elapsed += dt

			local s = npcModel:GetScale()
			local sWaist = scaledC0(origWaistC0, s)
			local sNeck = scaledC0(origNeckC0, s)
			local sWrist = scaledC0(origWristC0, s)

			local breathCycle = math.sin(elapsed * respSpeed)
			local breathOffset = breathCycle * respAmp * s
			local breathTilt = math.rad(breathCycle * 0.6)

			if waist then
				waist.C0 = sWaist
					* CFrame.new(0, breathOffset, 0)
					* CFrame.Angles(breathTilt, 0, 0)
			end

			if neck and lookingAtPeephole then
				local peepholePos = resolvePeepholePosition()
				local headPos = head.Position
				local diff = peepholePos - headPos

				local lookCFrame = CFrame.new()
				if diff.Magnitude > 0.05 then
					local lookVector = diff.Unit
					local localLook = upperTorso.CFrame:VectorToObjectSpace(lookVector)
					local targetYaw = math.clamp(-math.atan2(localLook.X, -localLook.Z), -math.rad(35), math.rad(35))
					local targetPitch = math.clamp(math.asin(math.clamp(localLook.Y, -0.85, 0.85)), -math.rad(25), math.rad(25))
					lookCFrame = CFrame.Angles(targetPitch, targetYaw, 0)
				end

				local shiverCF = CFrame.new()
				if isMimic and shiverAmp > 0 then
					local noiseX = (math.noise(elapsed * 26, 0, 0) - 0.5) * shiverAmp
					local noiseY = (math.noise(0, elapsed * 26, 0) - 0.5) * shiverAmp
					local noiseZ = (math.noise(0, 0, elapsed * 26) - 0.5) * shiverAmp
					shiverCF = CFrame.Angles(noiseX, noiseY, noiseZ)
				end

				local twitchCF = CFrame.new()
				if enableTwitch then
					twitchTimer -= dt
					if twitchTimer <= 0 then
						isTwitching = true
						twitchCF = CFrame.Angles(math.rad(math.random(-12, 12)), 0, math.rad(math.random(-18, 18)))
						if leftWrist then
							leftWrist.C0 = sWrist * CFrame.Angles(math.rad(45), 0, math.rad(15))
						end
						task.delay(0.08, function()
							isTwitching = false
							if leftWrist and npcModel:IsDescendantOf(game) then
								leftWrist.C0 = scaledC0(origWristC0, npcModel:GetScale())
							end
						end)
						twitchTimer = math.random(3, 5)
					end
				end

				neck.C0 = sNeck * lookCFrame * shiverCF * (isTwitching and twitchCF or CFrame.new())
			end
		end

		if npcModel:IsDescendantOf(game) then
			local finalS = npcModel:GetScale()
			if waist then
				waist.C0 = scaledC0(origWaistC0, finalS)
			end
			if neck then
				neck.C0 = scaledC0(origNeckC0, finalS)
			end
			if leftWrist then
				leftWrist.C0 = scaledC0(origWristC0, finalS)
			end
		end
	end)

	return {
		Stop = function()
			running = false
		end,
		SetLookingAtPeephole = function(enabled: boolean)
			lookingAtPeephole = enabled
		end,
		SetLookTarget = function(target: Vector3 | BasePart)
			explicitTarget = target
		end,
		IsRunning = function(): boolean
			return running
		end,
	}
end

function CharacterBuilder.CreateVisitor(
	moradorData: number | VisitorInput | GameTypes.Resident,
	isMimic: boolean?,
	anomalyType: string?,
	options: AnimationOptions?,
	lang: string?
): (Model, AnimationController)
	local mimicFlag = isMimic == true
	local preset = getPreset(moradorData, lang)

	if mimicFlag and string.upper(anomalyType or "") == "NO_BADGE" then
		preset.hasBadge = false
	end

	local npcModel = createR15Rig(preset)

	if mimicFlag then
		CharacterBuilder.ApplyMimicAnomalies(npcModel, anomalyType, preset)
	end

	local animController = CharacterBuilder.StartProceduralAnimations(npcModel, mimicFlag, options)

	npcModel:SetAttribute("ResidentId", preset.id)
	npcModel:SetAttribute("ResidentName", preset.name)
	npcModel:SetAttribute("HouseNumber", preset.houseNumber)

	return npcModel, animController
end

return CharacterBuilder
