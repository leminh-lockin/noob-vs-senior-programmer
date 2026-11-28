local Lighting = game:GetService("Lighting")
local Arena = {}
local dark = Color3.fromRGB(37, 26, 21)
local frame = Color3.fromRGB(60, 41, 33)
local ivory = Color3.fromRGB(247, 229, 189)
local amber = Color3.fromRGB(245, 166, 35)
local oxide = Color3.fromRGB(173, 51, 37)

local function part(parent, name, size, at, color, material, collides)
    local object = Instance.new("Part")
    object.Name = name
    object.Size = size
    object.CFrame = typeof(at) == "CFrame" and at or CFrame.new(at)
    object.Color = color
    object.Material = material or Enum.Material.Metal
    object.Anchored = true
    object.CanCollide = collides ~= false
    object.CanTouch = false
    object.CanQuery = collides ~= false
    object.TopSurface = Enum.SurfaceType.Smooth
    object.BottomSurface = Enum.SurfaceType.Smooth
    object.Parent = parent
    return object
end

local function strip(parent, size, at, color)
    return part(parent, "LED", size, at, color, Enum.Material.Neon, false)
end

local function textOn(object, text, color)
    local surface = Instance.new("SurfaceGui")
    surface.Face = Enum.NormalId.Front
    surface.LightInfluence = 0
    surface.PixelsPerStud = 30
    surface.Parent = object
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.TextScaled = true
    label.Font = Enum.Font.Bangers
    label.Text = text
    label.TextColor3 = color
    label.Parent = surface
end

local function light(object, color, range)
    local fixture = Instance.new("PointLight")
    fixture.Color, fixture.Range, fixture.Brightness = color, range, 1.7
    fixture.Parent = object
end

local function makeLighting()
    Lighting.ClockTime = 17.4
    Lighting.Brightness = 2.65
    Lighting.Ambient = Color3.fromRGB(179, 146, 110)
    Lighting.OutdoorAmbient = Color3.fromRGB(157, 120, 88)
    Lighting.EnvironmentDiffuseScale = 0.42
    Lighting.EnvironmentSpecularScale = 0.78
    local glow = Instance.new("BloomEffect")
    glow.Intensity, glow.Size, glow.Threshold = 0.37, 24, 1.15
    glow.Parent = Lighting
    local grade = Instance.new("ColorCorrectionEffect")
    grade.Contrast, grade.Saturation = 0.09, 0.05
    grade.TintColor = Color3.fromRGB(255, 228, 190)
    grade.Parent = Lighting
end

local function makeMap(name, center, accent, cargo)
    local model = Instance.new("Model")
    model.Name = name
    local function place(nameOfPart, size, position, color, material, collides)
        return part(model, nameOfPart, size, center + position, color, material, collides)
    end
    local function led(size, position, color)
        return strip(model, size, center + position, color)
    end
    place("Foundation", Vector3.new(67, 4, 52), Vector3.new(0, -2, 0), dark, Enum.Material.DiamondPlate)
    for x = -3, 3 do
        for z = -2, 2 do
            local tint = (x + z) % 2 == 0 and Color3.fromRGB(56, 39, 31) or Color3.fromRGB(70, 49, 38)
            place("Floor tile", Vector3.new(8.9, 0.9, 8.9), Vector3.new(x * 9, 0.43, z * 9), tint, Enum.Material.Slate)
        end
    end
    for _, side in {-1, 1} do
        local sideColor = side == -1 and ivory or amber
        place("Boundary", Vector3.new(1, 17, 47), Vector3.new(side * 32, 7, 0), frame, Enum.Material.Glass).Transparency = 0.83
        place("Boundary", Vector3.new(63, 17, 1), Vector3.new(0, 7, side * 23.5), frame, Enum.Material.Glass).Transparency = 0.83
        led(Vector3.new(0.36, 0.18, 45), Vector3.new(side * 30.5, 1, 0), sideColor)
        led(Vector3.new(60, 0.18, 0.36), Vector3.new(0, 1, side * 22), accent)
        led(Vector3.new(0.2, 0.1, 30), Vector3.new(side * 9, 0.95, 0), sideColor)
        for row = 1, 4 do
            place("Grandstand", Vector3.new(63, 1.6, 3.2), Vector3.new(0, row * 1.6, side * (24 + row * 3.0)), frame)
            led(Vector3.new(54, 0.15, 0.18), Vector3.new(0, row * 1.6 + 0.8, side * (22.5 + row * 3.0)), accent)
        end
        for _, corner in {-1, 1} do
            local post = place("Light tower", Vector3.new(2.6, 21, 2.6), Vector3.new(side * 33, 9, corner * 24), dark, Enum.Material.DiamondPlate)
            light(post, sideColor, 34)
            led(Vector3.new(0.3, 15, 0.3), Vector3.new(side * 31.65, 10, corner * 24), sideColor)
            led(Vector3.new(3, 0.4, 3), Vector3.new(side * 33, 19.7, corner * 24), sideColor)
        end
        place("Coding station", Vector3.new(10, 1, 9), Vector3.new(side * 18, 8.2, 9), dark, Enum.Material.DiamondPlate, false)
        led(Vector3.new(10, 0.24, 0.31), Vector3.new(side * 18, 8.75, 13.35), sideColor)
        local x = side * 18
        place("Cabinet pedestal", Vector3.new(6.8, 7.4, 5), Vector3.new(x, 4, 10.8), accent, Enum.Material.DiamondPlate)
        place("Cabinet housing", Vector3.new(7.4, 3.7, 1.7), Vector3.new(x, 10.4, 5.2), sideColor, nil, false)
        place("Cabinet bezel", Vector3.new(6.9, 3.3, 0.4), Vector3.new(x, 10.4, 4.25), ivory, nil, false)
        place("Cabinet keypad", Vector3.new(7, 0.4, 1.5), Vector3.new(x, 8.9, 6.4), sideColor, nil, false)
        for cap = -1, 1 do
            led(Vector3.new(0.34, 0.16, 0.33), Vector3.new(x + cap * 0.65, 9.2, 6.7), accent)
        end
        local console = place("Terminal screen", Vector3.new(6.2, 2.6, 0.5), Vector3.new(x, 10.45, 4.1), dark, nil, false)
        textOn(console, side == -1 and "TERMINAL A" or "TERMINAL B", sideColor)
    end
    for _, side in {-1, 1} do
        local rig = place("Overhead light rig", Vector3.new(34, 0.8, 1.7), Vector3.new(0, 18, side * 18), frame, nil, false)
        led(Vector3.new(32, 0.13, 0.7), Vector3.new(0, 17.55, side * 18), Color3.fromRGB(255, 217, 165))
        local fill = Instance.new("SurfaceLight")
        fill.Face, fill.Angle, fill.Range, fill.Brightness = Enum.NormalId.Bottom, 125, 36, 2.9
        fill.Color = Color3.fromRGB(255, 225, 186)
        fill.Parent = rig
    end
    for _, side in {-1, 1} do
        local back = side * 43
        place("Stadium fascia", Vector3.new(75, 12, 2), Vector3.new(0, 5.8, back), dark, nil, false)
        led(Vector3.new(74, 0.17, 0.2), Vector3.new(0, 11.8, back - side), accent)
        for bay = -3, 3 do
            local height = 13 + ((bay + 3) * 7) % 13
            local x = bay * 11
            place("Factory silhouette", Vector3.new(8.5, height, 7), Vector3.new(x, height / 2, back + side * 7),
                dark, Enum.Material.Metal, false)
            if bay % 2 == 0 then
                led(Vector3.new(1.4, 0.45, 0.18), Vector3.new(x, height - 2.6, back + side * 3.4), amber)
            end
        end
    end
    local screen = place("Arena display", Vector3.new(29, 7, 1.2), Vector3.new(0, 14, 22.6), dark, nil, false)
    textOn(screen, string.upper(name), accent)
    led(Vector3.new(30, 0.3, 1.35), Vector3.new(0, 17.75, 22.6), accent)
    led(Vector3.new(30, 0.3, 1.35), Vector3.new(0, 10.25, 22.6), accent)
    for i = 1, 10 do
        local angle = i * math.pi * 0.2
        local at = CFrame.new(center + Vector3.new(math.cos(angle) * 3.1, 0.96, math.sin(angle) * 3.1)) * CFrame.Angles(0, -angle, 0)
        strip(model, Vector3.new(0.32, 0.09, 1.2), at, accent)
    end
    if cargo then
        for _, side in {-1, 1} do
            place("Cargo cover", Vector3.new(8, 5.4, 6), Vector3.new(side * 9, 3.6, side * 12), Color3.fromRGB(118, 68, 44), Enum.Material.DiamondPlate)
            led(Vector3.new(8, 0.22, 0.26), Vector3.new(side * 9, 6.3, side * 12 - 2.95), amber)
        end
    end
    model.Parent = workspace
    return {model = model, center = center}
end

function Arena.build()
    makeLighting()
    local maps = {
        makeMap("Debug Pit", Vector3.zero, oxide, false),
        makeMap("Stack Yard", Vector3.new(120, 0, 0), amber, true),
    }
    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "Lobby Spawn"
    spawn.Size = Vector3.new(44, 2, 28)
    spawn.Position = Vector3.new(0, 4, 61)
    spawn.Anchored, spawn.Neutral, spawn.Duration = true, true, 0
    spawn.Material, spawn.Color = Enum.Material.Slate, dark
    spawn.Parent = workspace
    for _, side in {-1, 1} do
        strip(workspace, Vector3.new(43, 0.25, 0.5), Vector3.new(0, 5.15, 61 + side * 13.3), ivory)
        strip(workspace, Vector3.new(0.5, 0.25, 26.6), Vector3.new(side * 21.4, 5.15, 61), oxide)
    end
    local marquee = part(workspace, "Lobby marquee", Vector3.new(34, 5, 1.3), Vector3.new(0, 12, 49), dark, nil, false)
    marquee.CFrame *= CFrame.Angles(0, math.pi, 0)
    textOn(marquee, "NOOB VS SENIOR", ivory)
    return maps, spawn
end

function Arena.place(map, character, slot, coding)
    local side = slot == 1 and -1 or 1
    local position = map.center + (coding and Vector3.new(side * 18, 12, 9) or Vector3.new(side * 13, 4, 0))
    local target = map.center + (coding and Vector3.new(side * 18, 12, 0) or Vector3.new(-side * 13, 4, 0))
    character:PivotTo(CFrame.lookAt(position, target))
end

return Arena
