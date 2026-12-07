--!strict
-- ============================================================================
-- TowSequence.luau (ServerScriptService.Server)
-- Sequência cinemática do camião de reboque para veículos de Mímicos capturados
-- ============================================================================

local Workspace = game:GetService("Workspace")

local TowSequence = {}

local STEP = 1 / 30
local CAR_OFFSET = CFrame.new(-11.4, 0.34, 0) * CFrame.Angles(0, 0, math.rad(-3.5))

type Args = {
	buildTow: () -> Model,
	car: Model,
	setBarrier: (boolean) -> (),
	cancelled: () -> boolean,
	startDelay: number?,
}

type Opts = { reverse: boolean?, ease: boolean?, towing: boolean? }

type Seg = {
	len: number,
	speed: number,
	reverse: boolean?,
	ease: boolean?,
	towing: boolean?,
	at: (number) -> (Vector3, Vector3),
}

local function smooth(a: number): number
	return a * a * (3 - 2 * a)
end

local function pose(pos: Vector3, forward: Vector3): CFrame
	local flat = Vector3.new(forward.X, 0, forward.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.xAxis
	end
	return CFrame.lookAt(pos, pos + flat) * CFrame.Angles(0, math.rad(90), 0)
end

local function line(a: Vector3, b: Vector3, speed: number, o: Opts?): Seg
	local opts: Opts = o or {}
	return {
		len = (b - a).Magnitude,
		speed = speed,
		reverse = opts.reverse,
		ease = opts.ease,
		towing = opts.towing,
		at = function(u: number)
			return a:Lerp(b, u), b - a
		end,
	}
end

local function bez(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): (Vector3, Vector3)
	local u = 1 - t
	local pos = p0 * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * (t * t * t)
	local tan = (p1 - p0) * (3 * u * u) + (p2 - p1) * (6 * u * t) + (p3 - p2) * (3 * t * t)
	return pos, tan
end

local function curve(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, speed: number, o: Opts?): Seg
	local opts: Opts = o or {}
	local len, prev = 0, p0
	for i = 1, 20 do
		local p = bez(p0, p1, p2, p3, i / 20)
		len += (p - prev).Magnitude
		prev = p
	end
	return {
		len = len,
		speed = speed,
		reverse = opts.reverse,
		ease = opts.ease,
		towing = opts.towing,
		at = function(u: number)
			return bez(p0, p1, p2, p3, u)
		end,
	}
end

local function runSeg(tow: Model, car: Model, seg: Seg, cancelled: () -> boolean): boolean
	if seg.len < 0.05 then return true end
	local duration = math.max(0.3, seg.len / seg.speed)
	local t0 = os.clock()
	while true do
		if cancelled() or tow.Parent ~= Workspace then return false end
		local a = math.clamp((os.clock() - t0) / duration, 0, 1)
		local pos, tan = seg.at(seg.ease and smooth(a) or a)
		local cf = pose(pos, seg.reverse and -tan or tan)
		tow:PivotTo(cf)
		if seg.towing and car.Parent == Workspace then
			car:PivotTo(cf * CAR_OFFSET)
		end
		if a >= 1 then return true end
		task.wait(STEP)
	end
end

local function hookUp(tow: Model, car: Model, cancelled: () -> boolean): boolean
	local from = car:GetPivot()
	local to = tow:GetPivot() * CAR_OFFSET
	for i = 1, 18 do
		if cancelled() or car.Parent ~= Workspace then return false end
		car:PivotTo(from:Lerp(to, smooth(i / 18)))
		task.wait(STEP)
	end
	return true
end

function TowSequence.run(args: Args)
	local car, cancelled, setBarrier = args.car, args.cancelled, args.setBarrier
	local y = car:GetPivot().Position.Y + 0.08
	local function P(x: number, z: number): Vector3
		return Vector3.new(x, y, z)
	end

	local waited = 0
	while waited < (args.startDelay or 0) do
		if cancelled() then
			if car.Parent then car:Destroy() end
			return
		end
		task.wait(0.1)
		waited += 0.1
	end

	local tow = args.buildTow()
	tow:PivotTo(pose(P(-95, -32.8), Vector3.xAxis))
	tow.Parent = Workspace
	setBarrier(true)

	local ok = runSeg(tow, car, line(P(-95, -32.8), P(6, -32.8), 24), cancelled)
	ok = ok and runSeg(tow, car, curve(P(6, -32.8), P(14, -32.8), P(16, -24.5), P(24, -24.5), 13, { ease = true }), cancelled)
	ok = ok and runSeg(tow, car, line(P(24, -24.5), P(10, -24.5), 7, { reverse = true, ease = true }), cancelled)
	if ok then
		task.wait(0.4)
		ok = hookUp(tow, car, cancelled)
		task.wait(0.3)
	end
	ok = ok and runSeg(tow, car, line(P(10, -24.5), P(28, -24.5), 10, { towing = true, ease = true }), cancelled)
	setBarrier(false)
	ok = ok and runSeg(tow, car, line(P(28, -24.5), P(78, -24.5), 20, { towing = true }), cancelled)

	if not ok then
		setBarrier(false)
	end
	if car.Parent then car:Destroy() end
	tow:Destroy()
end

return TowSequence
