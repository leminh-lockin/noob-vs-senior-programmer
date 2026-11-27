-- Client-only ambience: breathing LEDs, chasing light strips, a bouncing crowd, and spinning holo cubes.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local hype = 0 -- Rises on every hit so the crowd jumps harder.
local fx = game:GetService("ReplicatedStorage"):WaitForChild("CombatFx", 30)
if fx then
    fx.OnClientEvent:Connect(function(kind, data)
        if kind == "hit" then hype = math.min(1, hype + (data.knockout and 1 or data.action == "Light" and 0.25 or 0.55)) end
    end)
end

local base = {}
local function remember(object)
    if not base[object] then
        base[object] = {transparency = object.Transparency, color = object.Color, cframe = object.CFrame}
    end
    return base[object]
end

local accumulator = 0
RunService.RenderStepped:Connect(function(dt)
    accumulator += dt
    hype = math.max(0, hype - dt * 0.35)
    if accumulator < 1 / 30 then return end
    accumulator = 0
    local now = os.clock()
    local camera = workspace.CurrentCamera
    local eye = camera and camera.CFrame.Position or Vector3.zero

    for _, led in CollectionService:GetTagged("Pulse") do
        local info = remember(led)
        local seed = led:GetAttribute("Seed") or 0
        local wave = (math.sin(now * 2.2 + seed) + 1) / 2
        led.Transparency = math.clamp(info.transparency + wave * 0.45, 0, 0.95)
    end
    for _, led in CollectionService:GetTagged("Chase") do
        local info = remember(led)
        local wave = (math.sin(now * 5 + led.Position.X * 0.15 + led.Position.Z * 0.15) + 1) / 2
        led.Color = info.color:Lerp(Color3.new(1, 1, 1), wave * 0.45)
    end

    local parts, frames = {}, {}
    for _, fan in CollectionService:GetTagged("Fan") do
        if (fan.Position - eye).Magnitude < 140 then
            local info = remember(fan)
            local seed = fan:GetAttribute("Seed") or 0
            local energy = 0.12 + hype * 0.9
            local jump = math.max(0, math.sin(now * (5 + hype * 6) + seed)) * energy
            local target = info.cframe + Vector3.new(0, jump, 0)
            table.insert(parts, fan)
            table.insert(frames, target)
            local head = fan:FindFirstChild("Fan head")
            if head then
                local headInfo = remember(head)
                table.insert(parts, head)
                table.insert(frames, headInfo.cframe + Vector3.new(0, jump, 0))
            end
        end
    end
    for _, cube in CollectionService:GetTagged("Spin") do
        local info = remember(cube)
        local seed = cube:GetAttribute("Seed") or 0
        table.insert(parts, cube)
        table.insert(frames, CFrame.new(info.cframe.Position + Vector3.new(0, math.sin(now * 1.3 + seed) * 0.9, 0))
            * CFrame.Angles(now * 0.7 + seed, now * 1.1, seed))
    end
    if #parts > 0 then
        workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    end
end)
