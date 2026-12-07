--!strict
-- ============================================================================
-- CarRiders.luau (ServerScriptService.Server)
-- Gestão de entrada, assento e saída de visitantes nos veículos
-- Corrigido: SV-N10 (guards contra race condition), SV-N12 (esconder pernas/pés por nome)
-- ============================================================================

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CarRiders = {}

type Rider = { npc: Model, offset: CFrame }

local SEAT_SCALE = 0.5
local riders: { [Model]: Rider } = {}

local LEG_PART_NAMES: { [string]: boolean } = {
	LeftUpperLeg = true,
	LeftLowerLeg = true,
	LeftFoot = true,
	RightUpperLeg = true,
	RightLowerLeg = true,
	RightFoot = true,
	["Left Leg"] = true,
	["Right Leg"] = true,
}

local function setTag(npc: Model, visible: boolean)
	local tag = npc:FindFirstChild("IdentificacaoVisitante", true)
	if tag and tag:IsA("BillboardGui") then
		tag.Enabled = visible
	end
end

local function setScale(npc: Model, s: number)
	pcall(function()
		npc:ScaleTo(s)
	end)
end

-- SV-N12: Esconde explicitamente pernas e pés por nome além da altura relativa
local function hideLower(npc: Model, limitY: number)
	for _, d in npc:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("RiderT") == nil then
			if LEG_PART_NAMES[d.Name] or d.Position.Y < limitY then
				d:SetAttribute("RiderT", d.Transparency)
				d.Transparency = 1
			end
		end
	end
end

local function showAll(npc: Model)
	for _, d in npc:GetDescendants() do
		if d:IsA("BasePart") then
			local t = d:GetAttribute("RiderT")
			if t ~= nil then
				d.Transparency = t :: number
				d:SetAttribute("RiderT", nil)
			end
		end
	end
end

local function seatOffset(car: Model): CFrame
	local x = -0.45
	local roof = car:FindFirstChild("Tejadilho", true)
	if roof and roof:IsA("BasePart") then
		x = car:GetPivot():PointToObjectSpace(roof.Position).X
	end
	return CFrame.new(x + 0.1, -0.1, 0.65) * CFrame.Angles(0, math.rad(-90), 0)
end

RunService.Heartbeat:Connect(function()
	for car, r in riders do
		if car.Parent ~= Workspace then
			riders[car] = nil
			if r.npc and r.npc.Parent then
				r.npc:Destroy()
			end
		elseif r.npc.Parent == Workspace then
			r.npc:PivotTo(car:GetPivot() * r.offset)
		else
			riders[car] = nil
		end
	end
end)

function CarRiders.seat(car: Model, npc: Model)
	if not car or car.Parent ~= Workspace or not npc then return end
	setScale(npc, SEAT_SCALE)
	setTag(npc, false)
	local off = seatOffset(car)
	npc:PivotTo(car:GetPivot() * off)
	npc.Parent = Workspace
	hideLower(npc, car:GetPivot().Position.Y + 0.35)
	riders[car] = { npc = npc, offset = off }
end

-- SV-N10: Valida Parent e cancelled() em cada passo da animação de saída
function CarRiders.dismount(car: Model, npc: Model, exitPos: Vector3, lookAt: Vector3, cancelled: (() -> boolean)?): boolean
	riders[car] = nil
	if not npc or npc.Parent ~= Workspace or not car or car.Parent ~= Workspace then
		return false
	end

	local from = npc:GetPivot().Position
	local steps = 14
	for i = 1, steps do
		if (cancelled and cancelled()) or not npc or npc.Parent ~= Workspace or not car or car.Parent ~= Workspace then
			return false
		end
		local a = i / steps
		if i == 4 then showAll(npc) end
		setScale(npc, SEAT_SCALE + (1 - SEAT_SCALE) * a)
		local p = from:Lerp(exitPos, a) + Vector3.new(0, math.sin(a * math.pi) * 0.6, 0)
		npc:PivotTo(CFrame.lookAt(p, Vector3.new(lookAt.X, p.Y, lookAt.Z)))
		task.wait(1 / 30)
	end

	if (cancelled and cancelled()) or not npc or npc.Parent ~= Workspace then
		return false
	end

	showAll(npc)
	setScale(npc, 1)
	setTag(npc, true)
	return true
end

-- SV-N10 + SV-C5: Valida Parent e cancelled() em cada passo e só regista rider se concluir
function CarRiders.board(car: Model?, npc: Model?, anim: any?, cancelled: (() -> boolean)?): boolean
	if anim then
		pcall(function()
			anim.Stop()
		end)
	end
	if not npc then return false end
	if (cancelled and cancelled()) or not car or car.Parent ~= Workspace or npc.Parent ~= Workspace then
		if npc.Parent then
			npc:Destroy()
		end
		return false
	end

	setTag(npc, false)
	local off = seatOffset(car)
	local from = npc:GetPivot()
	local steps = 12
	for i = 1, steps do
		if (cancelled and cancelled()) or not car or car.Parent ~= Workspace or not npc or npc.Parent ~= Workspace then
			if npc and npc.Parent then
				npc:Destroy()
			end
			return false
		end
		local a = i / steps
		setScale(npc, 1 - (1 - SEAT_SCALE) * a)
		npc:PivotTo(from:Lerp(car:GetPivot() * off, a))
		task.wait(1 / 30)
	end

	if (cancelled and cancelled()) or not car or car.Parent ~= Workspace or not npc or npc.Parent ~= Workspace then
		if npc and npc.Parent then
			npc:Destroy()
		end
		return false
	end

	hideLower(npc, car:GetPivot().Position.Y + 0.35)
	riders[car] = { npc = npc, offset = off }
	return true
end

return CarRiders
