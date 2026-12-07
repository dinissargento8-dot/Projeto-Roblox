--!strict
-- ============================================================================
-- VisitorSystem.server.luau (ServerScriptService.Server)
-- Carrinha Polícia SWAT, Reboque 6x4 realista, consequências de Mímico, eventos
-- e Suporte ao Turno 0 (Tutorial Guiado com 2 Visitantes)
-- Corrigido: CR-02, S-N1, S-N2, S-N7, NM-01, NM-03, SV-C5, SV-C7, SV-N2..N8
-- ============================================================================

local Debris = game:GetService("Debris") local Players = game:GetService("Players") local ReplicatedStorage = game:GetService("ReplicatedStorage") local SoundService = game:GetService("SoundService") local TweenService = game:GetService("TweenService") local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared", 15) local GameTypes = require(Shared:WaitForChild("GameTypes")) :: any local ResidentData = require(Shared:WaitForChild("ResidentData")) :: any local RemoteConfig = require(Shared:WaitForChild("RemoteConfig")) :: any local CharacterBuilder = require(Shared:WaitForChild("CharacterBuilder")) :: any local AnomalyConfig = require(Shared:WaitForChild("AnomalyConfig")) :: any local CarRiders = require(script.Parent:WaitForChild("CarRiders")) :: any local TowSequence = require(script.Parent:WaitForChild("TowSequence")) :: any

-- S-N2 + SV-L2: Usa os RemoteEvents centralizados definidos em RemoteConfig
local Remotes = ReplicatedStorage:WaitForChild(RemoteConfig.REMOTES_FOLDER or "Remotes", 15) local evtVisitorArrived: RemoteEvent = Remotes:WaitForChild(RemoteConfig.Events.VISITOR_ARRIVED, 15) :: RemoteEvent local evtVisitorLeft: RemoteEvent = Remotes:WaitForChild(RemoteConfig.Events.VISITOR_LEFT, 15) :: RemoteEvent local evtGateState: RemoteEvent = Remotes:WaitForChild(RemoteConfig.Events.GATE_STATE or "GateState", 15) :: RemoteEvent local evtSetLanguage: RemoteEvent = Remotes:WaitForChild(RemoteConfig.Events.SET_LANGUAGE or "SetLanguage", 15) :: RemoteEvent local evtShiftAlert: RemoteEvent = Remotes:WaitForChild(RemoteConfig.Events.SHIFT_ALERT or "ShiftAlert", 15) :: RemoteEvent

type Resident = GameTypes.Resident type AnomalyType = GameTypes.AnomalyType type VisitorData = GameTypes.VisitorData & { anomalyArgs: { any }?, }

local currentNPC: Model? = nil local currentCar: Model? = nil local currentAnimController: any = nil local currentVisitorData: VisitorData? = nil local currentVisitorPayload: any = nil local currentLanguage: string = "PT"

-- S-N1 + S-N7: Fila baralhada de moradores por turno (sem repetições consecutivas)
local residentPool: { Resident } = {} local residentPoolIndex = 0 local lastPickedResidentId = -1 local currentShiftQuota = 6

local waitingForDecision = false local gateUnlocked = false local gateTriggeredByPlayer = false local visitorEnteredCar = false local carDriveStarted = false local shiftActive = false local pendingShiftEnd = false local onShiftFinalizedCallback: (() -> ())? = nil local currentDay = 1 local tutorialVisitorIndex = 0 local moveToken = 0 local powerOutageActive = false

local room = Workspace:WaitForChild("SalaSegurança", 20) local exterior = Workspace:WaitForChild("ExteriorCondominio", 20)

-- SV-L1: Acesso seguro ao GameManager sem depender da ordem de arranque
local function getGameManager(): any return _G.GameManager end

-- S-N1 + S-N7: Obtém o próximo morador da fila baralhada do turno
local function refillResidentPool(quota: number) local targetCount = math.max(1, quota) if type(ResidentData.getShuffledPool) == "function" then local batch = ResidentData.getShuffledPool(targetCount) if #batch > 1 and batch[1].id == lastPickedResidentId then batch[1], batch[#batch] = batch[#batch], batch[1] end residentPool = batch residentPoolIndex = 0 else residentPool = {} residentPoolIndex = 0 end end

local function nextResidentForShift(): Resident residentPoolIndex += 1 if residentPoolIndex > #residentPool then refillResidentPool(currentShiftQuota) residentPoolIndex = 1 end local picked = residentPool[residentPoolIndex] if not picked then picked = ResidentData.getRandom() end lastPickedResidentId = picked.id return picked end

-- SV-N2: Guarda PT, EN e ES corretamente (incluindo acentos como "ESPAÑOL")
evtSetLanguage.OnServerEvent:Connect(function(_player: Player, lang: unknown) if type(lang) == "string" then local upper = string.upper(lang) if upper == "EN" or upper == "ENGLISH" then currentLanguage = "EN" elseif upper == "ES" or string.sub(upper, 1, 2) == "ES" then currentLanguage = "ES" else currentLanguage = "PT" end end end)

local CAR_COLORS = { Color3.fromRGB(32, 56, 94), Color3.fromRGB(138, 32, 38), Color3.fromRGB(46, 50, 58), Color3.fromRGB(175, 180, 188), Color3.fromRGB(28, 84, 58), Color3.fromRGB(152, 98, 36), Color3.fromRGB(24, 26, 32), Color3.fromRGB(72, 44, 96), }

-- SV-N3: Usa chaves de tradução de AnomalyConfig.DESC_KEYS em vez de texto PT hardcoded
local ANOMALY_IDS: { AnomalyType } = { "WRONG_NAME", "WRONG_HOUSE_NUMBER", "NO_BADGE", "WRONG_EYE_COLOR", "WRONG_SKIN_COLOR", "BIG_HEAD", "SMALL_HEAD", "PESCOCO_LONGO", "BRACOS_LONGOS", "CABECA_INCLINADA", "OLHOS_PRETOS", "SORRISO_ESTICADO", }

local DOCUMENT_ANOMALIES: { [AnomalyType]: boolean } = { WRONG_NAME = true, WRONG_HOUSE_NUMBER = true, NO_BADGE = true, }

local PHYSICAL_ANOMALIES: { [AnomalyType]: boolean } = { WRONG_EYE_COLOR = true, WRONG_SKIN_COLOR = true, BIG_HEAD = true, SMALL_HEAD = true, PESCOCO_LONGO = true, BRACOS_LONGOS = true, CABECA_INCLINADA = true, OLHOS_PRETOS = true, SORRISO_ESTICADO = true, }

local ALT_EYE_COLORS: { Color3 } = { Color3.fromRGB(235, 25, 25), Color3.fromRGB(0, 235, 235), Color3.fromRGB(210, 20, 235), Color3.fromRGB(255, 195, 0), }

local FAKE_NAMES: { string } = { "Marco Duarte", "Luísa Faria", "Rui Cardoso", "Beatriz Nunes", "Tomás Alves", "Gabriel Santos", }

local FAKE_HOUSES: { string } = { "99Z", "00X", "13F", "77B", "55A", "404" }

local function weldToRoot(root: BasePart, part: BasePart) local w = Instance.new("WeldConstraint") w.Part0 = root w.Part1 = part w.Parent = part end

-- ============================================================================
-- 1. CONSTRUTORES DE VEÍCULOS 3D (CARRO CIVIL, CARRINHA POLÍCIA SWAT, REBOQUE)
-- ============================================================================
local function add3DWheel(car: Model, root: BasePart, offset: Vector3, diameter: number, width: number) local tire = Instance.new("Part") tire.Name = "Pneu3D" tire.Shape = Enum.PartType.Cylinder tire.Size = Vector3.new(width, diameter, diameter) tire.CFrame = root.CFrame * CFrame.new(offset) * CFrame.Angles(0, math.rad(90), 0) tire.Color = Color3.fromRGB(16, 17, 20) tire.Material = Enum.Material.Rubber tire.Anchored = false tire.CanCollide = false tire.Massless = true tire.Parent = car weldToRoot(root, tire)

local rim = Instance.new("Part")
rim.Name = "Jante3D"
rim.Shape = Enum.PartType.Cylinder
rim.Size = Vector3.new(width + 0.05, diameter * 0.62, diameter * 0.62)
rim.CFrame = tire.CFrame
rim.Color = Color3.fromRGB(190, 196, 206)
rim.Material = Enum.Material.Metal
rim.Anchored = false
rim.CanCollide = false
rim.Massless = true
rim.Parent = car
weldToRoot(root, rim)

local hub = Instance.new("Part")
hub.Name = "CuboCentral"
hub.Shape = Enum.PartType.Cylinder
hub.Size = Vector3.new(width + 0.12, diameter * 0.22, diameter * 0.22)
hub.CFrame = tire.CFrame
hub.Color = Color3.fromRGB(220, 45, 45)
hub.Material = Enum.Material.Metal
hub.Anchored = false
hub.CanCollide = false
hub.Massless = true
hub.Parent = car
weldToRoot(root, hub)

end

local function buildReal3DCar(bodyColor: Color3, modelName: string, styleIndex: number?): Model local style = styleIndex or math.random(1, 3) local car = Instance.new("Model") car.Name = modelName

local isSUV = (style == 2)
local isCoupe = (style == 3)
local length = isSUV and 10.0 or 9.6
local wheelX = 2.95
local wheelDiam = isSUV and 1.72 or 1.52

local baseBody = Instance.new("Part")
baseBody.Name = "CarRoot"
baseBody.Size = Vector3.new(length, 1.12, 4.35)
baseBody.CFrame = CFrame.new(0, 0, 0)
baseBody.Color = bodyColor
baseBody.Material = Enum.Material.SmoothPlastic
baseBody.Anchored = true
baseBody.CanCollide = false
baseBody.CastShadow = false

local cutters: { BasePart } = {}
for _, wx in { -wheelX, wheelX } do
	for _, wz in { -1.9, 1.9 } do
		local archCut = Instance.new("Part")
		archCut.Shape = Enum.PartType.Cylinder
		archCut.Size = Vector3.new(1.5, wheelDiam + 0.34, wheelDiam + 0.34)
		archCut.CFrame = CFrame.new(wx, -0.52, wz) * CFrame.Angles(0, math.rad(90), 0)
		table.insert(cutters, archCut)
	end
end

local okCSG, carvedBody = pcall(function()
	return baseBody:SubtractAsync(cutters, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Precise)
end)
for _, c in cutters do c:Destroy() end

local root: BasePart
if okCSG and carvedBody then
	baseBody:Destroy()
	carvedBody.Name = "CarRoot"
	carvedBody.CFrame = CFrame.new(0, 0, 0)
	carvedBody.Color = bodyColor
	carvedBody.Material = Enum.Material.SmoothPlastic
	carvedBody.Anchored = true
	carvedBody.CanCollide = false
	carvedBody.CastShadow = false
	carvedBody.Parent = car
	root = carvedBody
else
	baseBody.Parent = car
	root = baseBody
end
car.PrimaryPart = root

local function part3D(name: string, size: Vector3, offset: Vector3, rotDeg: Vector3, col: Color3, mat: Enum.Material, transp: number?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then p.Shape = shape end
	p.Size = size
	p.CFrame = CFrame.new(offset) * CFrame.Angles(math.rad(rotDeg.X), math.rad(rotDeg.Y), math.rad(rotDeg.Z))
	p.Color = col
	p.Material = mat
	p.Transparency = transp or 0
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.CastShadow = false
	p.Parent = car
	weldToRoot(root, p)
	return p
end

local function wedge3D(name: string, size: Vector3, offset: Vector3, rotDeg: Vector3, col: Color3, mat: Enum.Material, transp: number?): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = CFrame.new(offset) * CFrame.Angles(math.rad(rotDeg.X), math.rad(rotDeg.Y), math.rad(rotDeg.Z))
	w.Color = col
	w.Material = mat
	w.Transparency = transp or 0
	w.Anchored = false
	w.CanCollide = false
	w.Massless = true
	w.CastShadow = false
	w.Parent = car
	weldToRoot(root, w)
	return w
end

local frontX = length * 0.5
part3D("NarizCurvoFrente", Vector3.new(4.32, 0.72, 0.72), Vector3.new(frontX, -0.12, 0), Vector3.new(0, 90, 0), bodyColor, Enum.Material.SmoothPlastic, 0, Enum.PartType.Cylinder)
wedge3D("CapoAerodinamico", Vector3.new(4.15, 0.34, 2.55), Vector3.new(frontX - 1.32, 0.70, 0), Vector3.new(0, -90, 0), bodyColor, Enum.Material.SmoothPlastic)
part3D("SpoilerInferiorFrente", Vector3.new(0.55, 0.24, 4.42), Vector3.new(frontX + 0.16, -0.46, 0), Vector3.zero, Color3.fromRGB(22, 24, 28), Enum.Material.SmoothPlastic)
part3D("Grelha3D", Vector3.new(0.24, 0.50, 2.25), Vector3.new(frontX + 0.25, -0.02, 0), Vector3.zero, Color3.fromRGB(16, 18, 22), Enum.Material.Metal)
part3D("TraseiraCurva", Vector3.new(4.32, 0.76, 0.72), Vector3.new(-frontX, -0.08, 0), Vector3.new(0, 90, 0), bodyColor, Enum.Material.SmoothPlastic, 0, Enum.PartType.Cylinder)

local cabinH = isSUV and 1.56 or (isCoupe and 1.26 or 1.40)
local roofLen = isSUV and 4.6 or (isCoupe and 2.8 or 3.5)
local roofX = isSUV and -0.85 or -0.45
local roofTopY = 0.56 + cabinH

part3D("Tejadilho", Vector3.new(roofLen, 0.18, 3.48), Vector3.new(roofX, roofTopY, 0), Vector3.zero, bodyColor, Enum.Material.SmoothPlastic)

local fSlope = isSUV and 1.15 or 1.55
local fCenterX = roofX + roofLen * 0.5 + fSlope * 0.5
wedge3D("ParaBrisasVidro", Vector3.new(3.26, cabinH - 0.08, fSlope), Vector3.new(fCenterX, 0.56 + (cabinH - 0.08) * 0.5, 0), Vector3.new(0, -90, 0), Color3.fromRGB(145, 200, 232), Enum.Material.Glass, 0.42)
for _, zPil in { -1.72, 1.72 } do
	wedge3D("PilarA", Vector3.new(0.22, cabinH - 0.04, fSlope), Vector3.new(fCenterX, 0.56 + (cabinH - 0.04) * 0.5, zPil), Vector3.new(0, -90, 0), bodyColor, Enum.Material.SmoothPlastic)
end

local rSlope = isSUV and 0.85 or 1.55
local rCenterX = roofX - roofLen * 0.5 - rSlope * 0.5
wedge3D("VidroTraseiro", Vector3.new(3.26, cabinH - 0.08, rSlope), Vector3.new(rCenterX, 0.56 + (cabinH - 0.08) * 0.5, 0), Vector3.new(0, 90, 0), Color3.fromRGB(145, 200, 232), Enum.Material.Glass, 0.42)
for _, zPil in { -1.72, 1.72 } do
	wedge3D("PilarC", Vector3.new(0.22, cabinH - 0.04, rSlope), Vector3.new(rCenterX, 0.56 + (cabinH - 0.04) * 0.5, zPil), Vector3.new(0, 90, 0), bodyColor, Enum.Material.SmoothPlastic)
end

for _, zWin in { -1.78, 1.78 } do
	part3D("VidroLateral", Vector3.new(roofLen - 0.15, cabinH - 0.16, 0.08), Vector3.new(roofX, 0.56 + (cabinH - 0.12) * 0.5, zWin), Vector3.zero, Color3.fromRGB(145, 200, 232), Enum.Material.Glass, 0.45)
end

for _, zSide in { -1, 1 } do
	local hl = part3D("FarolLED", Vector3.new(0.28, 0.32, 0.85), Vector3.new(frontX + 0.18, 0.16, zSide * 1.52), Vector3.new(0, zSide * -10, 0), Color3.fromRGB(255, 250, 220), Enum.Material.Neon)
	if zSide == -1 then
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Right
		sl.Angle = 80
		sl.Range = 40
		sl.Brightness = 2.6
		sl.Color = Color3.fromRGB(255, 242, 205)
		sl.Shadows = false
		sl.Parent = hl
	end
	part3D("FarolimTraseiro", Vector3.new(0.28, 0.34, 0.92), Vector3.new(-frontX - 0.18, 0.20, zSide * 1.48), Vector3.new(0, zSide * 10, 0), Color3.fromRGB(230, 28, 35), Enum.Material.Neon)
end

for _, wx in { -wheelX, wheelX } do
	for _, wz in { -2.02, 2.02 } do
		add3DWheel(car, root, Vector3.new(wx, -0.52, wz), wheelDiam, 0.66)
	end
end

return car

end

-- ============================================================================
-- 1B. CARRINHA BLINDADA DA POLÍCIA / ESQUADRÃO TÁTICO (SWAT VAN)
-- ============================================================================
local function buildSwatVan(): Model local van = Instance.new("Model") van.Name = "CarrinhaPoliciaSWAT"

local navyArmor = Color3.fromRGB(18, 26, 42)
local stripeCol = Color3.fromRGB(235, 240, 248)
local steelCol = Color3.fromRGB(30, 34, 42)

local root = Instance.new("Part")
root.Name = "VanRoot"
root.Size = Vector3.new(12.2, 1.0, 4.7)
root.CFrame = CFrame.new(0, 0, 0)
root.Color = steelCol
root.Material = Enum.Material.Metal
root.Anchored = true
root.CanCollide = false
root.Parent = van
van.PrimaryPart = root

local function vPart(size: Vector3, offset: Vector3, col: Color3, mat: Enum.Material, transp: number?, rotDeg: Vector3?): Part
	local p = Instance.new("Part")
	p.Size = size
	local r = rotDeg or Vector3.zero
	p.CFrame = CFrame.new(offset) * CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
	p.Color = col
	p.Material = mat
	p.Transparency = transp or 0
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.Parent = van
	weldToRoot(root, p)
	return p
end

vPart(Vector3.new(9.2, 3.4, 4.65), Vector3.new(-1.3, 2.15, 0), navyArmor, Enum.Material.SmoothPlastic)
vPart(Vector3.new(2.8, 2.1, 4.55), Vector3.new(4.5, 1.5, 0), navyArmor, Enum.Material.SmoothPlastic)
vPart(Vector3.new(0.25, 1.55, 4.15), Vector3.new(3.25, 3.05, 0), Color3.fromRGB(115, 175, 215), Enum.Material.Glass, 0.35, Vector3.new(0, 0, -24))

for _, zSide in { -2.35, 2.35 } do
	local stripe = vPart(Vector3.new(8.8, 0.65, 0.08), Vector3.new(-1.3, 1.85, zSide), stripeCol, Enum.Material.SmoothPlastic)
	local sg = Instance.new("SurfaceGui")
	sg.Face = (zSide < 0) and Enum.NormalId.Front or Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(420, 60)
	sg.Parent = stripe
	local lbl = Instance.new("TextLabel")
	lbl.Name = "TextoSWAT"
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = Color3.fromRGB(16, 24, 42)
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextSize = 34
	lbl.Text = "POLÍCIA • ESQUADRÃO TÁTICO"
	lbl.Parent = sg
end

vPart(Vector3.new(0.25, 3.1, 2.1), Vector3.new(-5.95, 2.15, -1.1), navyArmor, Enum.Material.Metal)
vPart(Vector3.new(0.25, 3.1, 2.1), Vector3.new(-5.95, 2.15, 1.1), navyArmor, Enum.Material.Metal)
vPart(Vector3.new(0.65, 0.22, 4.4), Vector3.new(-6.15, 0.45, 0), steelCol, Enum.Material.Metal)

vPart(Vector3.new(0.45, 1.45, 4.1), Vector3.new(6.15, 1.0, 0), steelCol, Enum.Material.Metal)
for _, zH in { -1.65, 1.65 } do
	local hl = vPart(Vector3.new(0.25, 0.4, 0.9), Vector3.new(5.95, 1.1, zH), Color3.fromRGB(245, 250, 255), Enum.Material.Neon)
	if zH < 0 then
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Right
		sl.Angle = 85
		sl.Range = 45
		sl.Brightness = 3.0
		sl.Color = Color3.fromRGB(220, 238, 255)
		sl.Shadows = false
		sl.Parent = hl
	end
end

vPart(Vector3.new(0.85, 0.22, 3.6), Vector3.new(1.5, 3.95, 0), steelCol, Enum.Material.Metal)
local blueBar = vPart(Vector3.new(0.72, 0.34, 1.55), Vector3.new(1.5, 4.18, -0.95), Color3.fromRGB(35, 130, 255), Enum.Material.Neon)
vPart(Vector3.new(0.72, 0.34, 1.55), Vector3.new(1.5, 4.18, 0.95), Color3.fromRGB(255, 40, 45), Enum.Material.Neon)

local pl = Instance.new("PointLight")
pl.Color = Color3.fromRGB(60, 145, 255)
pl.Brightness = 3.4
pl.Range = 34
pl.Shadows = false
pl.Parent = blueBar

for _, wx in { -3.9, 3.9 } do
	for _, wz in { -2.25, 2.25 } do
		add3DWheel(van, root, Vector3.new(wx, -0.45, wz), 1.85, 0.78)
	end
end

return van

end

-- ============================================================================
-- 1C. CAMIÃO DE REBOQUE 6x4 REALISTA
-- ============================================================================
local function buildTowTruck(): Model local truck = Instance.new("Model") truck.Name = "CamiaoReboqueContencao"

local cabYellow = Color3.fromRGB(232, 162, 24)
local darkSteel = Color3.fromRGB(30, 34, 40)
local bedGrey = Color3.fromRGB(58, 63, 72)

local root = Instance.new("Part")
root.Name = "TowRoot"
root.Size = Vector3.new(14.2, 0.85, 4.8)
root.CFrame = CFrame.new(0, 0, 0)
root.Color = darkSteel
root.Material = Enum.Material.Metal
root.Anchored = true
root.CanCollide = false
root.Parent = truck
truck.PrimaryPart = root

local function tPart(size: Vector3, offset: Vector3, col: Color3, mat: Enum.Material, transp: number?, rotDeg: Vector3?): Part
	local p = Instance.new("Part")
	p.Size = size
	local r = rotDeg or Vector3.zero
	p.CFrame = CFrame.new(offset) * CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
	p.Color = col
	p.Material = mat
	p.Transparency = transp or 0
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.Parent = truck
	weldToRoot(root, p)
	return p
end

tPart(Vector3.new(3.6, 3.2, 4.6), Vector3.new(4.9, 2.0, 0), cabYellow, Enum.Material.SmoothPlastic)
tPart(Vector3.new(1.5, 1.8, 4.5), Vector3.new(6.8, 1.3, 0), cabYellow, Enum.Material.SmoothPlastic)
tPart(Vector3.new(0.22, 1.35, 4.1), Vector3.new(6.65, 2.75, 0), Color3.fromRGB(130, 185, 225), Enum.Material.Glass, 0.35, Vector3.new(0, 0, -14))
tPart(Vector3.new(2.2, 1.25, 4.66), Vector3.new(4.8, 2.7, 0), Color3.fromRGB(130, 185, 225), Enum.Material.Glass, 0.4)
tPart(Vector3.new(0.3, 1.1, 3.4), Vector3.new(7.58, 1.15, 0), darkSteel, Enum.Material.Metal)
tPart(Vector3.new(0.55, 0.55, 4.9), Vector3.new(7.6, 0.35, 0), darkSteel, Enum.Material.Metal)

tPart(Vector3.new(9.6, 0.42, 4.85), Vector3.new(-2.0, 0.65, 0), bedGrey, Enum.Material.DiamondPlate)
for _, zRail in { -2.38, 2.38 } do
	tPart(Vector3.new(9.4, 0.55, 0.22), Vector3.new(-2.0, 1.1, zRail), cabYellow, Enum.Material.Metal)
end
tPart(Vector3.new(1.6, 0.28, 4.75), Vector3.new(-7.1, 0.35, 0), darkSteel, Enum.Material.DiamondPlate, 0, Vector3.new(0, 0, 18))

tPart(Vector3.new(1.1, 3.3, 3.8), Vector3.new(2.4, 2.25, 0), darkSteel, Enum.Material.Metal)
tPart(Vector3.new(6.2, 0.48, 0.55), Vector3.new(-3.2, 2.1, 0), cabYellow, Enum.Material.Metal, 0, Vector3.new(0, 0, 16))
tPart(Vector3.new(0.22, 1.85, 0.22), Vector3.new(-6.2, 1.85, 0), Color3.fromRGB(190, 195, 205), Enum.Material.Metal)
tPart(Vector3.new(0.55, 0.55, 0.55), Vector3.new(-6.2, 0.85, 0), Color3.fromRGB(225, 55, 45), Enum.Material.Metal)

local beacon = tPart(Vector3.new(0.85, 0.38, 3.2), Vector3.new(4.9, 3.82, 0), Color3.fromRGB(215, 145, 25), Enum.Material.Neon)
local pl = Instance.new("PointLight")
pl.Color = Color3.fromRGB(255, 175, 35)
pl.Brightness = 1.3
pl.Range = 18
pl.Shadows = false
pl.Parent = beacon

for _, zH in { -1.75, 1.75 } do
	local hl = tPart(Vector3.new(0.25, 0.38, 0.85), Vector3.new(7.55, 1.0, zH), Color3.fromRGB(215, 205, 175), Enum.Material.Neon)
	if zH < 0 then
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Right
		sl.Angle = 65
		sl.Range = 26
		sl.Brightness = 1.35
		sl.Color = Color3.fromRGB(245, 230, 185)
		sl.Shadows = false
		sl.Parent = hl
	end
end

for _, wx in { -5.3, -3.1, 5.1 } do
	for _, wz in { -2.35, 2.35 } do
		add3DWheel(truck, root, Vector3.new(wx, -0.45, wz), 1.92, 0.82)
	end
end

return truck

end

-- ============================================================================
-- 2. GUARDAS TÁTICOS ARTICULADOS
-- ============================================================================
local function createTacticalGuard(basePos: Vector3, index: number): Model local agent = Instance.new("Model") agent.Name = "AgenteContencao_" .. index

local suitColor = Color3.fromRGB(24, 32, 48)
local armorColor = Color3.fromRGB(16, 20, 28)
local accentCol = Color3.fromRGB(55, 155, 255)

local function gPart(name: string, size: Vector3, offset: Vector3, col: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(basePos + offset)
	p.Color = col
	p.Material = mat
	p.Anchored = (name == "HumanoidRootPart")
	p.CanCollide = false
	p.Massless = (name ~= "HumanoidRootPart")
	p.CastShadow = false
	p.Parent = agent
	if name ~= "HumanoidRootPart" then
		weldToRoot(agent.PrimaryPart :: BasePart, p)
	end
	return p
end

local hrp = gPart("HumanoidRootPart", Vector3.new(2.0, 2.0, 1.0), Vector3.new(0, 0, 0), suitColor, Enum.Material.Fabric)
agent.PrimaryPart = hrp

gPart("ColeteTatico", Vector3.new(2.16, 1.65, 1.18), Vector3.new(0, 0.1, 0), armorColor, Enum.Material.Metal)
gPart("FaixaPolicia", Vector3.new(2.20, 0.25, 1.22), Vector3.new(0, 0.45, 0), accentCol, Enum.Material.Neon)
gPart("OmbreiraEsq", Vector3.new(0.65, 0.55, 1.15), Vector3.new(-1.32, 0.72, 0), armorColor, Enum.Material.Metal)
gPart("OmbreiraDir", Vector3.new(0.65, 0.55, 1.15), Vector3.new( 1.32, 0.72, 0), armorColor, Enum.Material.Metal)
gPart("Head", Vector3.new(1.18, 1.18, 1.18), Vector3.new(0, 1.62, 0), Color3.fromRGB(45, 50, 58), Enum.Material.SmoothPlastic)
gPart("Capacete", Vector3.new(1.36, 0.85, 1.38), Vector3.new(0, 1.88, 0.04), armorColor, Enum.Material.Metal)
gPart("VisorTatico", Vector3.new(1.18, 0.42, 0.22), Vector3.new(0, 1.64, -0.62), Color3.fromRGB(65, 195, 255), Enum.Material.Neon)
gPart("LeftArm", Vector3.new(0.55, 1.85, 0.55), Vector3.new(-1.35, 0.05, -0.15), suitColor, Enum.Material.Fabric)
gPart("RightArm", Vector3.new(0.55, 1.85, 0.55), Vector3.new( 1.35, 0.05, -0.25), suitColor, Enum.Material.Fabric)
gPart("RifleContencao", Vector3.new(0.24, 0.36, 2.2), Vector3.new(0.85, -0.15, -0.85), Color3.fromRGB(18, 20, 24), Enum.Material.Metal)
gPart("LeftLeg", Vector3.new(0.68, 1.95, 0.68), Vector3.new(-0.48, -1.95, 0), suitColor, Enum.Material.Fabric)
gPart("RightLeg", Vector3.new(0.68, 1.95, 0.68), Vector3.new( 0.48, -1.95, 0), suitColor, Enum.Material.Fabric)

agent.Parent = Workspace
return agent

end

-- ============================================================================
-- 3. CONTROLO DA CANCELA & ALARME DE INTRUSÃO / QUEDA DE ENERGIA
-- ============================================================================
local gateClosedCFrame: CFrame? = nil

local function setDeskGateConsoleEnabled(unlocked: boolean) if not room then return end local btnPart = room:FindFirstChild("BotaoAbrirCancela") :: BasePart? if btnPart then btnPart.Color = unlocked and Color3.fromRGB(55, 235, 105) or Color3.fromRGB(130, 32, 32) btnPart.Material = unlocked and Enum.Material.Neon or Enum.Material.SmoothPlastic local prompt = btnPart:FindFirstChildOfClass("ProximityPrompt") if prompt then prompt.Enabled = unlocked end end

local statusBoard = room:FindFirstChild("PlacaEstadoCancela") :: BasePart?
local statusGui = statusBoard and statusBoard:FindFirstChild("StatusGui")
local statusLbl = statusGui and (statusGui:FindFirstChild("EstadoCancela") or statusGui:FindFirstChild("StatusLabel")) :: TextLabel?
if statusLbl then
	statusLbl.Text = unlocked and "CANCELA: PRONTA [G]" or "CANCELA: BLOQUEADA"
	statusLbl.TextColor3 = unlocked and Color3.fromRGB(90, 245, 135) or Color3.fromRGB(240, 85, 85)
end

end

local function setBarrierState(open: boolean) if not exterior then return end local pivot = exterior:FindFirstChild("PivotCancela") :: BasePart? local light = exterior:FindFirstChild("SemaforoCancela") :: BasePart? if not pivot then return end

if not gateClosedCFrame then
	gateClosedCFrame = pivot.CFrame
end

local targetCF = open and (gateClosedCFrame * CFrame.Angles(math.rad(85), 0, 0)) or gateClosedCFrame
TweenService:Create(pivot, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
	CFrame = targetCF
}):Play()

if light then
	light.Color = open and Color3.fromRGB(55, 225, 95) or Color3.fromRGB(235, 45, 45)
end

end

local function triggerAlarmFlash(durationSec: number) if not room then return end local alarmLamp = room:FindFirstChild("LuzAlarme") :: BasePart? local alarmPL = alarmLamp and alarmLamp:FindFirstChildOfClass("PointLight")

local siren = Instance.new("Sound")
siren.SoundId = "rbxasset://sounds/electronicpingshort.wav"
siren.PlaybackSpeed = 0.55
siren.Volume = 0.18
siren.Looped = true
siren.Parent = SoundService
pcall(function() siren:Play() end)

task.spawn(function()
	local elapsed = 0
	while elapsed < durationSec do
		if alarmLamp then alarmLamp.Transparency = 0 end
		if alarmPL then alarmPL.Enabled = true end
		siren.PlaybackSpeed = 0.62
		task.wait(0.35)
		if alarmLamp then alarmLamp.Transparency = 0.85 end
		if alarmPL then alarmPL.Enabled = false end
		siren.PlaybackSpeed = 0.48
		task.wait(0.35)
		elapsed += 0.7
	end
	if alarmLamp then alarmLamp.Transparency = 1 end
	if alarmPL then alarmPL.Enabled = false end
	siren:Stop()
	siren:Destroy()
end)

end

-- SV-N8: Desliga também candeeiro da secretária, monitores e LEDs durante o apagão
local function setSecondaryLightsPowered(powered: boolean) if not room then return end

local shade = room:FindFirstChild("CupulaCandeeiro") :: BasePart?
if shade then
	local warmLight = shade:FindFirstChildOfClass("PointLight")
	if warmLight then
		warmLight.Enabled = powered
	end
end

for idx = 1, 2 do
	local mon = (room:FindFirstChild("Monitor_" .. idx) or room:FindFirstChild("Monitor" .. idx)) :: BasePart?
	if mon then
		local sg = mon:FindFirstChildOfClass("SurfaceGui")
		if sg then
			sg.Enabled = powered
		end
	end
end

local visorVHF = room:FindFirstChild("VisorVHF") :: BasePart?
if visorVHF then
	visorVHF.Material = powered and Enum.Material.Neon or Enum.Material.SmoothPlastic
	visorVHF.Color = powered and Color3.fromRGB(85, 225, 130) or Color3.fromRGB(20, 26, 22)
end

local visorVolt = room:FindFirstChild("VisorVoltagem") :: BasePart?
if visorVolt then
	visorVolt.Material = powered and Enum.Material.Neon or Enum.Material.SmoothPlastic
	visorVolt.Color = powered and Color3.fromRGB(16, 36, 26) or Color3.fromRGB(18, 20, 24)
end

local ledPC = room:FindFirstChild("LedTorrePC") :: BasePart?
if ledPC then
	ledPC.Material = powered and Enum.Material.Neon or Enum.Material.SmoothPlastic
	ledPC.Color = powered and Color3.fromRGB(55, 195, 255) or Color3.fromRGB(24, 28, 34)
end

for dIdx = 1, 4 do
	local led = room:FindFirstChild("LedDisjuntor_" .. dIdx) :: BasePart?
	if led then
		led.Color = powered and Color3.fromRGB(65, 235, 115) or Color3.fromRGB(235, 55, 55)
	end
end

end

local function setPowerOutage(active: boolean) if powerOutageActive == active then return end powerOutageActive = active Workspace:SetAttribute("PowerDown", active) if not room then return end

local lamp = room:FindFirstChild("LampadaTecto") :: BasePart?
local ceilingPL = lamp and lamp:FindFirstChildOfClass("PointLight")
local alarmLamp = room:FindFirstChild("LuzAlarme") :: BasePart?
local alarmPL = alarmLamp and alarmLamp:FindFirstChildOfClass("PointLight")
local breakerBtn = room:FindFirstChild("AlavancaDisjuntor") :: BasePart?
local breakerPrompt = breakerBtn and breakerBtn:FindFirstChildOfClass("ProximityPrompt")

local spark = Instance.new("Sound")
spark.SoundId = "rbxasset://sounds/switch.wav"
spark.PlaybackSpeed = active and 0.45 or 0.85
spark.Volume = 0.25
spark.Parent = SoundService
pcall(function() spark:Play() end)
Debris:AddItem(spark, 2)

setSecondaryLightsPowered(not active)

if active then
	if lamp then lamp.Color = Color3.fromRGB(35, 38, 44) end
	if ceilingPL then ceilingPL.Enabled = false end
	local doorLamp = room:FindFirstChild("LuzPortaExterior") :: BasePart?
	if doorLamp then
		for _, lightObj in doorLamp:GetChildren() do
			if lightObj:IsA("Light") then
				lightObj.Enabled = false
			end
		end
	end
	if alarmLamp then alarmLamp.Transparency = 0.25 end
	if alarmPL then
		alarmPL.Enabled = true
		alarmPL.Brightness = 1.6
	end
	if breakerBtn then breakerBtn.Color = Color3.fromRGB(235, 45, 45) end
	if breakerPrompt then breakerPrompt.Enabled = true end
	evtShiftAlert:FireAllClients("ALERT_POWER_OUTAGE")
else
	if lamp then lamp.Color = Color3.fromRGB(120, 135, 155) end
	if ceilingPL then
		ceilingPL.Enabled = true
		ceilingPL.Brightness = 0.38
	end
	local doorLamp = room:FindFirstChild("LuzPortaExterior") :: BasePart?
	if doorLamp then
		for _, lightObj in doorLamp:GetChildren() do
			if lightObj:IsA("Light") then
				lightObj.Enabled = true
			end
		end
	end
	if alarmLamp then alarmLamp.Transparency = 1 end
	if alarmPL then
		alarmPL.Enabled = false
		alarmPL.Brightness = 1.4
	end
	if breakerBtn then breakerBtn.Color = Color3.fromRGB(55, 225, 95) end
	if breakerPrompt then breakerPrompt.Enabled = false end
	evtShiftAlert:FireAllClients("ALERT_POWER_RESTORED")
end

end

task.spawn(function() local r = Workspace:WaitForChild("SalaSegurança", 20) local breaker = r and r:WaitForChild("AlavancaDisjuntor", 10) local prompt = breaker and breaker:FindFirstChildOfClass("ProximityPrompt") if prompt then prompt.Triggered:Connect(function() if powerOutageActive then setPowerOutage(false) end end) end end)

-- ============================================================================
-- 4. CONSTRUÇÃO DE VISITANTES E DIÁLOGOS (PT / EN / ES)
-- ============================================================================
local function buildNormalVisitor(resident: Resident): VisitorData return { isMimic = false, anomaly = nil, anomalyDescription = "", anomalyArgs = nil, appearance = { claimedName = resident.name, claimedHouseNumber = resident.houseNumber, skinColor = resident.skinColor, eyeColor = resident.eyeColor, hairColor = resident.hairColor, headScale = resident.headScale, bodyScale = resident.bodyScale, hasBadge = true, }, officialRecord = { name = resident.name, houseNumber = resident.houseNumber, skinColor = resident.skinColor, eyeColor = resident.eyeColor, hairColor = resident.hairColor, headScale = resident.headScale, bodyScale = resident.bodyScale, hasBadge = true, }, residentId = resident.id, } end

-- Mímico evidente para o Visitante #2 do Turno 0 (Tutorial Guiado)
local function buildTutorialMimicVisitor(resident: Resident): VisitorData local anomaly: AnomalyType = "BIG_HEAD" local descKey = AnomalyConfig.DESC_KEYS[anomaly] or "ANOM_DESC_BIG_HEAD"

local app: GameTypes.VisitorAppearance = {
	claimedName = resident.name,
	claimedHouseNumber = resident.houseNumber,
	skinColor = resident.skinColor,
	eyeColor = resident.eyeColor,
	hairColor = resident.hairColor,
	headScale = AnomalyConfig.VALUES.BIG_HEAD_SCALE,
	bodyScale = resident.bodyScale,
	hasBadge = true,
	visualAnomaly = anomaly,
}

return {
	isMimic = true,
	anomaly = anomaly,
	anomalyDescription = descKey,
	anomalyArgs = { AnomalyConfig.VALUES.BIG_HEAD_SCALE },
	appearance = app,
	officialRecord = {
		name = resident.name,
		houseNumber = resident.houseNumber,
		skinColor = resident.skinColor,
		eyeColor = resident.eyeColor,
		hairColor = resident.hairColor,
		headScale = resident.headScale,
		bodyScale = resident.bodyScale,
		hasBadge = true,
	},
	residentId = resident.id,
}

end

-- SV-N3: Usa AnomalyConfig.DESC_KEYS e AnomalyConfig.VALUES
local function buildMimicVisitor(resident: Resident): VisitorData local anomaly = ANOMALY_IDS[math.random(1, #ANOMALY_IDS)] local descKey = AnomalyConfig.DESC_KEYS[anomaly] or "ANOM_DESC_WRONG_NAME" local anomalyArgs: { any }? = nil

local app: GameTypes.VisitorAppearance = {
	claimedName = resident.name,
	claimedHouseNumber = resident.houseNumber,
	skinColor = resident.skinColor,
	eyeColor = resident.eyeColor,
	hairColor = resident.hairColor,
	headScale = resident.headScale,
	bodyScale = resident.bodyScale,
	hasBadge = true,
}

if anomaly == "WRONG_NAME" then
	app.claimedName = FAKE_NAMES[math.random(1, #FAKE_NAMES)]
elseif anomaly == "WRONG_HOUSE_NUMBER" then
	app.claimedHouseNumber = FAKE_HOUSES[math.random(1, #FAKE_HOUSES)]
elseif anomaly == "NO_BADGE" then
	app.hasBadge = false
elseif anomaly == "WRONG_EYE_COLOR" then
	app.eyeColor = ALT_EYE_COLORS[math.random(1, #ALT_EYE_COLORS)]
elseif anomaly == "WRONG_SKIN_COLOR" then
	app.skinColor = Color3.fromRGB(152, 182, 148)
elseif anomaly == "BIG_HEAD" then
	app.headScale = AnomalyConfig.VALUES.BIG_HEAD_SCALE
elseif anomaly == "SMALL_HEAD" then
	app.headScale = AnomalyConfig.VALUES.SMALL_HEAD_SCALE
elseif anomaly == "CABECA_INCLINADA" then
	anomalyArgs = { AnomalyConfig.VALUES.HEAD_TILT_Z_DEG }
elseif anomaly == "OLHOS_PRETOS" then
	app.eyeColor = Color3.fromRGB(4, 4, 6)
end

return {
	isMimic = true,
	anomaly = anomaly,
	anomalyDescription = descKey,
	anomalyArgs = anomalyArgs,
	appearance = app,
	officialRecord = {
		name = resident.name,
		houseNumber = resident.houseNumber,
		skinColor = resident.skinColor,
		eyeColor = resident.eyeColor,
		hairColor = resident.hairColor,
		headScale = resident.headScale,
		bodyScale = resident.bodyScale,
		hasBadge = true,
	},
	residentId = resident.id,
}

end

-- SV-N2: Suporte completo para PT, EN e ES nos diálogos do interfone
local function buildIntercomLines(vData: VisitorData, lang: string): { string } local name = vData.appearance.claimedName local house = vData.appearance.claimedHouseNumber local altHouse = FAKE_HOUSES[math.random(1, #FAKE_HOUSES)] local variant = math.random(1, 3)

if not vData.isMimic then
	if lang == "EN" then
		if variant == 1 then
			return {
				string.format("«Good evening, guard. I'm %s from House %s, just returning from a late shift.»", name, house),
				"«My resident badge is clipped on my chest. Everything should match your registry.»",
				string.format("«Please open the barrier [G] once you verify my ID so I can park at House %s.»", house),
			}
		elseif variant == 2 then
			return {
				string.format("«Evening! Rough rain tonight. %s here, resident at House %s.»", name, house),
				"«Left my car idling by the barrier. Got my badge right here on my jacket.»",
				"«Unlock the gate [G] whenever you're ready, officer.»",
			}
		else
			return {
				string.format("«Hello there. Name is %s, registered at House %s.»", name, house),
				"«Just went out to pick up dinner. Here's my badge and face for inspection.»",
				"«Appreciate it if you can raise the gate [G] after checking.»",
			}
		end
	elseif lang == "ES" then
		if variant == 1 then
			return {
				string.format("«Buenas noches, guardia. Soy %s de la Casa %s, acabo de salir del turno de noche.»", name, house),
				"«Mi credencial oficial está sujeta en el pecho. Todo debería coincidir con su registro.»",
				string.format("«Por favor abra la barrera [G] en cuanto verifique mi ficha para aparcar en la Casa %s.»", house),
			}
		elseif variant == 2 then
			return {
				string.format("«¡Buenas noches! Qué lluvia hace hoy. Aquí %s, vecino de la Casa %s.»", name, house),
				"«Dejé el coche encendido junto a la barrera. Llevo la credencial visible en la chaqueta.»",
				"«Puede levantar la barrera [G] cuando confirme mis datos.»",
			}
		else
			return {
				string.format("«Hola, ¿qué tal? Me llamo %s, vivo en la Casa %s.»", name, house),
				"«Solo salí a recoger la cena y ya regreso al condominio.»",
				"«Le agradecería si puede abrir la barrera [G] tras comprobarlo.»",
			}
		end
	end

	if variant == 1 then
		return {
			string.format("«Boa noite, segurança. Sou %s da Casa %s, acabei de sair do turno da noite.»", name, house),
			"«O meu crachá oficial está preso no peito. Deve bater tudo certo com a vossa ficha.»",
			string.format("«Desbloqueie a cancela [G] assim que validar para eu estacionar na Casa %s.»", house),
		}
	elseif variant == 2 then
		return {
			string.format("«Boa noite! Que chuva terrível lá fora. Aqui é %s, morador da Casa %s.»", name, house),
			"«Deixei o carro ligado junto à cancela. Tenho o crachá visível no casaco.»",
			"«Pode abrir a cancela [G] quando confirmar os meus dados.»",
		}
	else
		return {
			string.format("«Olá, tudo bem? O meu nome é %s, vivo na Casa %s.»", name, house),
			"«Fui só buscar jantar fora e já estou de regresso ao condomínio.»",
			"«Agradeço se puder levantar a cancela [G] depois de verificar.»",
		}
	end
end

if vData.anomaly == "WRONG_HOUSE_NUMBER" or vData.anomaly == "WRONG_NAME" then
	if lang == "EN" then
		return {
			string.format("«Hello... I am %s. Driving to... House %s.»", name, house),
			string.format("«Wait, did I say %s? I meant House %s... long drive.»", house, altHouse),
			"«Just raise the barrier and let me through.»",
		}
	elseif lang == "ES" then
		return {
			string.format("«Hola... Yo soy %s. Voy hacia la... Casa %s.»", name, house),
			string.format("«Espera, ¿dije %s? Quería decir Casa %s... fue un viaje largo.»", house, altHouse),
			"«Solo levante la barrera y déjeme pasar.»",
		}
	end
	return {
		string.format("«Olá... Eu sou %s. Vou para a... Casa %s.»", name, house),
		string.format("«Espera, eu disse %s? Queria dizer Casa %s... foi uma viagem longa.»", house, altHouse),
		"«Levante apenas a cancela e deixe-me passar.»",
	}
elseif vData.anomaly == "NO_BADGE" then
	if lang == "EN" then
		return {
			string.format("«I am %s from House %s. Open the gate quickly.»", name, house),
			"«I have no badge. Lost it in the car. Let me pass.»",
			"«Why so many questions? Raise the barrier now.»",
		}
	elseif lang == "ES" then
		return {
			string.format("«Soy %s de la Casa %s. Abra la barrera deprisa.»", name, house),
			"«No tengo credencial. La perdí dentro del coche. Déjeme entrar.»",
			"«¿Para qué tantas preguntas? Abra la barrera ahora.»",
		}
	end
	return {
		string.format("«Sou %s da Casa %s. Abra o portão depressa.»", name, house),
		"«Não tenho crachá. Perdi-o dentro do carro. Deixe-me entrar.»",
		"«Para quê tantas perguntas? Abra a cancela agora.»",
	}
else
	if lang == "EN" then
		return {
			string.format("«Good evening... I am %s, from House %s.»", name, house),
			"«The streetlights cast weird shadows on my face, ignore how I look.»",
			"«Open the gate so I can drive inside.»",
		}
	elseif lang == "ES" then
		return {
			string.format("«Buenas noches... Soy %s, vecino de la Casa %s.»", name, house),
			"«Las farolas hacen sombras raras en mi cara, ignore mi aspecto.»",
			"«Desbloquee la barrera para que pueda entrar con el coche.»",
		}
	end
	return {
		string.format("«Boa noite... Eu sou %s, morador da Casa %s.»", name, house),
		"«Os candeeiros da rua fazem sombras estranhas no meu rosto, ignore o meu aspeto.»",
		"«Desbloqueie a cancela para eu poder entrar com o carro.»",
	}
end

end

-- ============================================================================
-- 5. MOVIMENTAÇÃO DE VEÍCULOS E CAMINHADA REALISTA
-- ============================================================================
local function driveModel( model: Model, p0: Vector3, p1: Vector3, speed: number, token: number, towedCar: Model?, reverseGear: boolean?, fixedYawDeg: number? ): boolean if not model or model.Parent ~= Workspace or moveToken ~= token then return false end local dist = (p1 - p0).Magnitude if dist < 0.05 then return true end

local duration = math.max(0.25, dist / speed)
local elapsed = 0
local dir = (p1 - p0).Unit
local forwardDir = reverseGear and -dir or dir

while elapsed < duration and moveToken == token and model and model.Parent == Workspace do
	local dt = task.wait(1 / 30)
	elapsed += dt
	local alpha = math.clamp(elapsed / duration, 0, 1)
	local pos = p0:Lerp(p1, alpha)

	local cf: CFrame
	if fixedYawDeg then
		cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(fixedYawDeg), 0)
	else
		local lookAt = pos + forwardDir * 10
		cf = CFrame.lookAt(pos, Vector3.new(lookAt.X, pos.Y, lookAt.Z)) * CFrame.Angles(0, math.rad(90), 0)
	end

	model:PivotTo(cf)
	if towedCar and towedCar.Parent == Workspace then
		towedCar:PivotTo(cf * CFrame.new(-11.4, 0.34, 0) * CFrame.Angles(0, 0, math.rad(-3.5)))
	end
end

return moveToken == token and model ~= nil and model.Parent == Workspace

end

local function applyWalkingLimbSwing(npcModel: Model, phase: number, active: boolean) local angle = active and math.sin(phase) * 0.55 or 0 for _, m in npcModel:GetDescendants() do if m:IsA("Motor6D") then if m.Name == "Left Hip" or m.Name == "LeftHip" then m.Transform = CFrame.Angles(angle, 0, 0) elseif m.Name == "Right Hip" or m.Name == "RightHip" then m.Transform = CFrame.Angles(-angle, 0, 0) elseif m.Name == "Left Shoulder" or m.Name == "LeftShoulder" then m.Transform = CFrame.Angles(-angle * 0.65, 0, 0) elseif m.Name == "Right Shoulder" or m.Name == "RightShoulder" then m.Transform = CFrame.Angles(angle * 0.65, 0, 0) end end end end

local function walkWaypoints( npcModel: Model, points: { Vector3 }, speed: number, finalLookAt: Vector3?, token: number, escorts: { Model }? ): boolean for idx = 1, #points - 1 do if moveToken ~= token or not npcModel or npcModel.Parent ~= Workspace then return false end local p0 = points[idx] local p1 = points[idx + 1] local dist = (p1 - p0).Magnitude local duration = math.max(0.2, dist / speed) local elapsed = 0

	while elapsed < duration and moveToken == token and npcModel and npcModel.Parent == Workspace do
		local dt = task.wait(1 / 30)
		elapsed += dt
		local alpha = math.clamp(elapsed / duration, 0, 1)
		local swing = math.sin(elapsed * 10.0)
		local bob = math.abs(swing) * 0.14
		local pos = p0:Lerp(p1, alpha) + Vector3.new(0, bob, 0)
		local lookTarget = Vector3.new(p1.X, pos.Y, p1.Z)

		applyWalkingLimbSwing(npcModel, elapsed * 10.0, true)

		if (lookTarget - pos).Magnitude > 0.05 then
			local cf = CFrame.lookAt(pos, lookTarget)
			npcModel:PivotTo(cf)
			if escorts then
				for eIdx, g in escorts do
					if g and g.Parent == Workspace then
						local side = (eIdx == 1) and -1.9 or 1.9
						local guardBob = math.abs(math.sin(elapsed * 10.0 + eIdx * 1.4)) * 0.13
						g:PivotTo(cf * CFrame.new(side, guardBob, -0.25))
					end
				end
			end
		end
	end
end

if npcModel and npcModel.Parent == Workspace then
	applyWalkingLimbSwing(npcModel, 0, false)
end

if moveToken == token and npcModel and npcModel.Parent == Workspace then
	local endPos = points[#points]
	local look = finalLookAt or (endPos + Vector3.new(0, 0, 2))
	npcModel:PivotTo(CFrame.lookAt(endPos, Vector3.new(look.X, endPos.Y, look.Z)))
	return true
end
return false

end

local function clearNPCOnly(targetNPC: Model?, targetAnim: any?) local anim = targetAnim or currentAnimController local npc = targetNPC or currentNPC

if anim then
	pcall(function() anim.Stop() end)
	if anim == currentAnimController then currentAnimController = nil end
end
if npc then
	npc:Destroy()
	if npc == currentNPC then currentNPC = nil end
end

end

local function clearAllEntities() clearNPCOnly(currentNPC, currentAnimController) if currentCar then currentCar:Destroy() currentCar = nil end end

local VisitorSystem = {} VisitorSystem.currentVisitorData = currentVisitorData

local function finishDepartureAndAdvance() if pendingShiftEnd then pendingShiftEnd = false local cb = onShiftFinalizedCallback onShiftFinalizedCallback = nil VisitorSystem.stopShift() if cb then cb() end return end

if shiftActive and #Players:GetPlayers() > 0 and not waitingForDecision and not gateUnlocked then
	task.wait(4.5)
	if shiftActive and not waitingForDecision and not gateUnlocked then
		spawnVisitor()
	end
end

end

local function executeApprovedCarDriveThrough() if carDriveStarted then return end local car = currentCar if not car or car.Parent ~= Workspace then carDriveStarted = false gateUnlocked = false gateTriggeredByPlayer = false visitorEnteredCar = false setBarrierState(false) finishDepartureAndAdvance() return end

carDriveStarted = true
gateUnlocked = false
currentCar = nil
setDeskGateConsoleEnabled(false)
evtGateState:FireAllClients(false)

setBarrierState(true)
moveToken += 1
local passToken = moveToken

task.spawn(function()
	task.wait(0.45)
	if car and car.Parent == Workspace then
		local cur = car:GetPivot().Position
		driveModel(car, cur, Vector3.new(64, cur.Y, cur.Z), 22, passToken, nil, false)
		car:Destroy()
	end
	task.wait(0.55)
	setBarrierState(false)

	gateTriggeredByPlayer = false
	visitorEnteredCar = false
	carDriveStarted = false

	finishDepartureAndAdvance()
end)

end

function spawnVisitor() if not shiftActive then return end

clearAllEntities()
setBarrierState(false)
setDeskGateConsoleEnabled(false)

waitingForDecision = true
gateUnlocked = false
gateTriggeredByPlayer = false
visitorEnteredCar = false
carDriveStarted = false
evtGateState:FireAllClients(false)

moveToken += 1
local myToken = moveToken

local isTutorial = (currentDay == 0)
local resident: Resident
local isMimic: boolean
local vData: VisitorData

if isTutorial then
	tutorialVisitorIndex += 1
	if tutorialVisitorIndex == 1 then
		resident = ResidentData.residents[1] or nextResidentForShift()
		isMimic = false
		vData = buildNormalVisitor(resident)
	else
		resident = ResidentData.residents[2] or nextResidentForShift()
		isMimic = true
		vData = buildTutorialMimicVisitor(resident)
	end
else
	resident = nextResidentForShift()
	local mimicChance = math.clamp(0.45 + (currentDay - 1) * 0.08, 0.45, 0.75)
	isMimic = math.random() < mimicChance
	vData = isMimic and buildMimicVisitor(resident) or buildNormalVisitor(resident)
end

currentVisitorData = vData
VisitorSystem.currentVisitorData = vData

local carColor = CAR_COLORS[math.random(1, #CAR_COLORS)]
local carModel = buildReal3DCar(carColor, "CarroVisitante", math.random(1, 3))
currentCar = carModel

local carY = 1.48
local carStart = Vector3.new(-85, carY, -24.5)
local carStop = Vector3.new(-2.0, carY, -24.5)
carModel:PivotTo(CFrame.new(carStart) * CFrame.Angles(0, math.rad(90), 0))
carModel.Parent = Workspace

local peepPart = room:FindFirstChild("OlhoMagico", true) or room:FindFirstChild("PortaPrincipal", true)
local lookTarget = peepPart and peepPart:IsA("BasePart") and peepPart.Position or Vector3.new(0, 5.4, -10)

local visualDescriptor = {
	id = resident.id,
	name = vData.appearance.claimedName,
	houseNumber = vData.appearance.claimedHouseNumber,
	skinColor = vData.appearance.skinColor,
	eyeColor = vData.appearance.eyeColor,
	hairColor = vData.appearance.hairColor,
	headScale = resident.headScale,
	bodyScale = vData.appearance.bodyScale,
	hasBadge = vData.appearance.hasBadge,
}

local ok, npcModel, animCtrl = pcall(function()
	return CharacterBuilder.CreateVisitor(
		visualDescriptor,
		isMimic,
		vData.anomaly,
		{
			lookTarget = lookTarget,
			shiverIntensity = isMimic and 0.015 or 0,
			enableTwitch = isMimic,
		}
	)
end)

if not ok or not npcModel then
	local m = Instance.new("Model")
	m.Name = "VisitanteFallback"
	local torso = Instance.new("Part")
	torso.Name = "HumanoidRootPart"
	torso.Size = Vector3.new(2, 2.4, 1)
	torso.Color = Color3.fromRGB(45, 55, 75)
	torso.Anchored = true
	torso.CanCollide = false
	torso.Parent = m
	m.PrimaryPart = torso
	npcModel = m
	animCtrl = nil
end

currentNPC = npcModel
currentAnimController = animCtrl

local head = npcModel:FindFirstChild("Head") or npcModel.PrimaryPart
if head then
	local bb = Instance.new("BillboardGui")
	bb.Name = "IdentificacaoVisitante"
	bb.Adornee = head
	bb.Size = UDim2.new(0, 210, 0, 46)
	bb.StudsOffset = Vector3.new(0, 2.7, 0)
	bb.AlwaysOnTop = false
	bb.Parent = head

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, 0, 1, 0)
	nameLbl.BackgroundColor3 = Color3.fromRGB(15, 18, 22)
	nameLbl.BackgroundTransparency = 0.25
	nameLbl.TextColor3 = Color3.fromRGB(245, 245, 245)
	nameLbl.Text = vData.appearance.claimedName .. "\nHouse " .. vData.appearance.claimedHouseNumber
	nameLbl.TextScaled = true
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.Parent = bb
end

local _, sizeVec = npcModel:GetBoundingBox()
local baseY = 0.35 + (sizeVec.Y * 0.5)
CarRiders.seat(carModel, npcModel)

local function c3ToT(c: Color3): { number }
	return { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) }
end

-- SV-N4 + SV-N6: Verifica upgrades reais via GameManager (SCANNER_UV, LENTE_BIOMETRICA, DETETOR_VOZ, VIP_SCANNER)
local gm = getGameManager()
local hasVIP = gm and gm.anyPlayerHasPass and gm.anyPlayerHasPass("VIP_SCANNER")
local hasUVScanner = hasVIP or (gm and gm.anyPlayerHasUpgrade and gm.anyPlayerHasUpgrade("SCANNER_UV"))
local hasBiometricLens = hasVIP or (gm and gm.anyPlayerHasUpgrade and gm.anyPlayerHasUpgrade("LENTE_BIOMETRICA"))
local hasVoiceDetector = gm and gm.anyPlayerHasUpgrade and gm.anyPlayerHasUpgrade("DETETOR_VOZ")

local scanNote: string? = nil
local scanNoteArgs: { any }? = nil
if vData.isMimic and vData.anomaly then
	local anom = vData.anomaly :: AnomalyType
	local detectedByUV = hasUVScanner and DOCUMENT_ANOMALIES[anom] == true
	local detectedByLens = hasBiometricLens and PHYSICAL_ANOMALIES[anom] == true
	if hasVIP or detectedByUV or detectedByLens then
		scanNote = vData.anomalyDescription
		scanNoteArgs = vData.anomalyArgs
	end
end

local isPhysical = vData.isMimic and (
	vData.anomaly == "PESCOCO_LONGO"
	or vData.anomaly == "BRACOS_LONGOS"
	or vData.anomaly == "CABECA_INCLINADA"
	or vData.anomaly == "OLHOS_PRETOS"
	or vData.anomaly == "SORRISO_ESTICADO"
	or vData.anomaly == "BIG_HEAD"
	or vData.anomaly == "SMALL_HEAD"
	or vData.anomaly == "NO_BADGE"
)
local visualAnomaly = isPhysical and vData.anomaly or nil

local payload = {
	residentId = vData.residentId,
	isTutorial = isTutorial,
	tutorialVisitorNumber = isTutorial and tutorialVisitorIndex or 0,
	scanNote = scanNote,
	scanNoteArgs = scanNoteArgs,
	biometricLensActive = hasBiometricLens == true,
	voiceGlitch = (hasVoiceDetector and vData.isMimic) and true or false,
	intercomLines = buildIntercomLines(vData, currentLanguage),
	intercomLinesPT = buildIntercomLines(vData, "PT"),
	intercomLinesEN = buildIntercomLines(vData, "EN"),
	intercomLinesES = buildIntercomLines(vData, "ES"),
	appearance = {
		claimedName = vData.appearance.claimedName,
		claimedHouseNumber = vData.appearance.claimedHouseNumber,
		skinColor = c3ToT(vData.appearance.skinColor),
		eyeColor = c3ToT(vData.appearance.eyeColor),
		hairColor = c3ToT(vData.appearance.hairColor),
		headScale = vData.appearance.headScale,
		bodyScale = vData.appearance.bodyScale,
		hasBadge = vData.appearance.hasBadge,
		visualAnomaly = visualAnomaly,
	},
	officialRecord = {
		name = vData.officialRecord.name,
		houseNumber = vData.officialRecord.houseNumber,
		skinColor = c3ToT(vData.officialRecord.skinColor),
		eyeColor = c3ToT(vData.officialRecord.eyeColor),
		hairColor = c3ToT(vData.officialRecord.hairColor),
		headScale = vData.officialRecord.headScale,
		bodyScale = vData.officialRecord.bodyScale,
		hasBadge = vData.officialRecord.hasBadge,
	},
}

task.spawn(function()
	local arrived = driveModel(carModel, carStart, carStop, 22, myToken, nil, false)
	if not arrived or moveToken ~= myToken then return end

	task.wait(0.25)
	if moveToken ~= myToken then return end

	local pExitCar = Vector3.new(-2.0, baseY, -21.0)
	local pFrontDoor = Vector3.new(0, baseY, -15.2)
	local pAtPeephole = Vector3.new(0, baseY, -12.8)

	local dismounted = CarRiders.dismount(carModel, npcModel, pExitCar, pFrontDoor, function()
		return moveToken ~= myToken
	end)
	if not dismounted or moveToken ~= myToken then return end

	local walked = walkWaypoints(npcModel, { pExitCar, pFrontDoor, pAtPeephole }, 6.2, Vector3.new(0, baseY, -10), myToken, nil)
	if not walked or moveToken ~= myToken then return end

	currentVisitorPayload = payload
	evtVisitorArrived:FireAllClients(payload)
end)

end

function VisitorSystem.openGateForCar() if Workspace:GetAttribute("PowerDown") == true then evtShiftAlert:FireAllClients("ALERT_POWER_GATE_LOCKED") return end if not gateUnlocked or gateTriggeredByPlayer then return end

gateTriggeredByPlayer = true
setDeskGateConsoleEnabled(false)
evtGateState:FireAllClients(false)
setBarrierState(true)

if visitorEnteredCar then
	executeApprovedCarDriveThrough()
end

end

function VisitorSystem.isWaitingForDecision(): boolean return waitingForDecision end

function VisitorSystem.onDecisionMade(decision: string?, wasMimic: boolean?, shiftEnded: boolean?, onFinalized: (() -> ())?) if not waitingForDecision then return end

waitingForDecision = false
currentVisitorPayload = nil
pendingShiftEnd = (shiftEnded == true)
onShiftFinalizedCallback = onFinalized
evtVisitorLeft:FireAllClients()

local departingNPC = currentNPC
local departingAnim = currentAnimController
local parkedCar = currentCar
currentNPC = nil
currentAnimController = nil

moveToken += 1
local leaveToken = moveToken
local isCancelled = function()
	return moveToken ~= leaveToken
end

task.spawn(function()
	if departingNPC and departingNPC.Parent == Workspace then
		local curPos = departingNPC:GetPivot().Position
		local baseY = curPos.Y

		if decision == "ALLOW" and not wasMimic then
			-- Morador legítimo aprovado
			gateUnlocked = true
			gateTriggeredByPlayer = false
			visitorEnteredCar = false
			carDriveStarted = false
			setDeskGateConsoleEnabled(true)
			evtGateState:FireAllClients(true)

			local walked = walkWaypoints(departingNPC, {
				curPos,
				Vector3.new(0, baseY, -15.5),
				Vector3.new(-2.0, baseY, -21.0),
			}, 6.8, nil, leaveToken, nil)
			if not walked or isCancelled() then return end

			local boarded = CarRiders.board(parkedCar, departingNPC, departingAnim, isCancelled)
			if not boarded or isCancelled() then return end

			visitorEnteredCar = true

			if gateTriggeredByPlayer then
				executeApprovedCarDriveThrough()
			else
				-- SV-C7 + CR-02: Timeout de segurança (mais generoso no Turno 0 Tutorial)
				local reminderDelay = (currentDay == 0) and 14 or 10
				local autoOpenDelay = (currentDay == 0) and 12 or 8
				task.spawn(function()
					task.wait(reminderDelay)
					if shiftActive and gateUnlocked and not gateTriggeredByPlayer and not isCancelled() then
						evtShiftAlert:FireAllClients("ALERT_GATE_REMINDER")
					end
					task.wait(autoOpenDelay)
					while shiftActive and gateUnlocked and not gateTriggeredByPlayer and not isCancelled() and Workspace:GetAttribute("PowerDown") == true do
						task.wait(0.5)
					end
					if shiftActive and gateUnlocked and not gateTriggeredByPlayer and not isCancelled() then
						VisitorSystem.openGateForCar()
					end
				end)
			end
			return

		elseif decision == "ALLOW" and wasMimic then
			-- SV-C5: Aguarda caminhada e embarque completos antes de arrancar o carro
			gateUnlocked = false
			setDeskGateConsoleEnabled(false)
			triggerAlarmFlash(5.5)

			evtShiftAlert:FireAllClients("ALERT_MIMIC_INTRUSION")

			local walked = walkWaypoints(departingNPC, {
				curPos,
				Vector3.new(0, baseY, -15.5),
				Vector3.new(-2.0, baseY, -21.0),
			}, 10.5, nil, leaveToken, nil)
			if not walked or isCancelled() then return end

			local boarded = CarRiders.board(parkedCar, departingNPC, departingAnim, isCancelled)
			if not boarded or isCancelled() then return end

			if parkedCar and parkedCar.Parent == Workspace and not isCancelled() then
				currentCar = nil
				setBarrierState(true)
				local carPos = parkedCar:GetPivot().Position
				driveModel(parkedCar, carPos, Vector3.new(64, carPos.Y, carPos.Z), 34, leaveToken, nil, false)
				parkedCar:Destroy()
				setBarrierState(false)
			end

			-- Consequência atrasada dentro do condomínio 22 segundos depois (exceto no Turno 0 Tutorial)
			if currentDay ~= 0 then
				task.delay(22, function()
					if shiftActive and currentDay ~= 0 then
						triggerAlarmFlash(4.0)
						evtShiftAlert:FireAllClients("ALERT_MIMIC_BREACH")
						local gm = getGameManager()
						if gm and type(gm.applyMimicBreachPenalty) == "function" then
							pcall(gm.applyMimicBreachPenalty)
						end
					end
				end)
			end

		elseif decision == "SQUAD" then
			gateUnlocked = false
			setDeskGateConsoleEnabled(false)
			if departingAnim then
				pcall(function() departingAnim.Stop() end)
			end

			local swatVan = buildSwatVan()
			local vanStart = Vector3.new(-95, 1.45, -24.5)
			local vanStop = Vector3.new(-16.5, 1.45, -24.5)
			swatVan:PivotTo(CFrame.new(vanStart) * CFrame.Angles(0, math.rad(90), 0))
			swatVan.Parent = Workspace

			if not driveModel(swatVan, vanStart, vanStop, 26, leaveToken, nil, false) then
				swatVan:Destroy()
				return
			end

			local g1 = createTacticalGuard(Vector3.new(-16.0, baseY, -21.2), 1)
			local g2 = createTacticalGuard(Vector3.new(-14.0, baseY, -21.2), 2)

			task.spawn(function()
				walkWaypoints(g2, {
					Vector3.new(-14.0, baseY, -21.2),
					Vector3.new(2.0, baseY, -15.2),
					Vector3.new(2.0, baseY, -13.5),
				}, 8.8, curPos, leaveToken, nil)
			end)

			local reachedDoor = walkWaypoints(g1, {
				Vector3.new(-16.0, baseY, -21.2),
				Vector3.new(-2.0, baseY, -15.2),
				Vector3.new(-2.0, baseY, -13.5),
			}, 8.8, curPos, leaveToken, nil)

			if not reachedDoor or isCancelled() then
				g1:Destroy()
				g2:Destroy()
				swatVan:Destroy()
				return
			end

			local escorted = walkWaypoints(departingNPC, {
				curPos,
				Vector3.new(0, baseY, -15.5),
				Vector3.new(-15.5, baseY, -21.2),
			}, 7.2, nil, leaveToken, { g1, g2 })

			g1:Destroy()
			g2:Destroy()
			clearNPCOnly(departingNPC, departingAnim)

			if not escorted or isCancelled() then
				swatVan:Destroy()
				return
			end

			task.spawn(function()
				if driveModel(swatVan, vanStop, Vector3.new(-25.0, 1.45, -33.2), 18, leaveToken, nil, false) then
					driveModel(swatVan, Vector3.new(-25.0, 1.45, -33.2), Vector3.new(-95, 1.45, -33.2), 26, leaveToken, nil, false)
				end
				swatVan:Destroy()
			end)

			if parkedCar and parkedCar.Parent == Workspace then
				currentCar = nil
				TowSequence.run({
					buildTow = buildTowTruck,
					car = parkedCar,
					setBarrier = setBarrierState,
					cancelled = isCancelled,
					startDelay = 3.6,
				})
			end

		else
			-- DENY: Visitante volta a pé até ao carro e sai pela faixa de saída
			gateUnlocked = false
			setDeskGateConsoleEnabled(false)

			local walked = walkWaypoints(departingNPC, {
				curPos,
				Vector3.new(0, baseY, -15.5),
				Vector3.new(-2.0, baseY, -21.0),
			}, 6.8, nil, leaveToken, nil)
			if not walked or isCancelled() then return end

			local boarded = CarRiders.board(parkedCar, departingNPC, departingAnim, isCancelled)
			if not boarded or isCancelled() then return end

			if parkedCar and parkedCar.Parent == Workspace and not isCancelled() then
				currentCar = nil
				local carPos = parkedCar:GetPivot().Position
				if driveModel(parkedCar, carPos, Vector3.new(-10.5, carPos.Y, -33.2), 16, leaveToken, nil, false) then
					driveModel(parkedCar, Vector3.new(-10.5, carPos.Y, -33.2), Vector3.new(-85, carPos.Y, -33.2), 22, leaveToken, nil, false)
				end
				parkedCar:Destroy()
			end
		end
	end

	finishDepartureAndAdvance()
end)

end

function VisitorSystem.startShift(day: number?, shiftQuota: number?) VisitorSystem.stopShift() currentDay = if day ~= nil then day else 1 tutorialVisitorIndex = 0 currentShiftQuota = shiftQuota or (currentDay == 0 and 2 or (6 + (currentDay - 1) * 2)) if currentDay > 0 then refillResidentPool(currentShiftQuota) end shiftActive = true task.delay(1.5, function() if shiftActive then spawnVisitor() end end) end

function VisitorSystem.stopShift() moveToken += 1 shiftActive = false waitingForDecision = false gateUnlocked = false gateTriggeredByPlayer = false visitorEnteredCar = false carDriveStarted = false tutorialVisitorIndex = 0 currentVisitorPayload = nil setPowerOutage(false) setDeskGateConsoleEnabled(false) evtGateState:FireAllClients(false) setBarrierState(false) clearAllEntities() evtVisitorLeft:FireAllClients() end

function VisitorSystem.getCurrentData(): VisitorData? return currentVisitorData end

function VisitorSystem.getCurrentDay(): number return currentDay end

VisitorSystem.setPowerOutage = setPowerOutage function VisitorSystem.isShiftActive(): boolean return shiftActive end

_G.VisitorSystem = VisitorSystem

Players.PlayerAdded:Connect(function(player: Player) if shiftActive and waitingForDecision and currentVisitorPayload then task.delay(1.5, function() if waitingForDecision and currentVisitorPayload and player.Parent == Players then evtVisitorArrived:FireClient(player, currentVisitorPayload) end end) end end)

return VisitorSystem
