local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local Arena = {}

-- Neon Arcade palette. Cyan is always the left (player A) side and hot pink the right (player B) side.
local night = Color3.fromRGB(22, 18, 42)
local steel = Color3.fromRGB(40, 36, 72)
local slate = Color3.fromRGB(56, 50, 96)
local cyan = Color3.fromRGB(40, 225, 255)
local pink = Color3.fromRGB(255, 64, 160)
local gold = Color3.fromRGB(255, 211, 64)
local lime = Color3.fromRGB(120, 255, 110)
local violet = Color3.fromRGB(150, 90, 255)
local white = Color3.fromRGB(245, 244, 255)

local random = Random.new(42)

local function part(parent, name, size, at, color, material, collides)
    local object = Instance.new("Part")
    object.Name = name
    object.Size = size
    object.CFrame = typeof(at) == "CFrame" and at or CFrame.new(at)
    object.Color = color
    object.Material = material or Enum.Material.SmoothPlastic
    object.Anchored = true
    object.CanCollide = collides ~= false
    object.CanTouch = false
    object.CanQuery = collides ~= false
    object.CastShadow = collides ~= false
    object.TopSurface = Enum.SurfaceType.Smooth
    object.BottomSurface = Enum.SurfaceType.Smooth
    object.Parent = parent
    return object
end

local function strip(parent, size, at, color, tag)
    local led = part(parent, "LED", size, at, color, Enum.Material.Neon, false)
    led.CastShadow = false
    if tag then
        CollectionService:AddTag(led, tag)
        led:SetAttribute("Seed", random:NextNumber(0, 6.28))
    end
    return led
end

local function textOn(object, text, color, face)
    local surface = Instance.new("SurfaceGui")
    surface.Face = face or Enum.NormalId.Front
    surface.LightInfluence = 0
    surface.Brightness = 2.2
    surface.PixelsPerStud = 30
    surface.Parent = object
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(0.92, 0.84)
    label.Position = UDim2.fromScale(0.04, 0.08)
    label.BackgroundTransparency = 1
    label.TextScaled = true
    label.FontFace = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
    label.Text = text
    label.TextColor3 = color
    label.Parent = surface
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 4
    stroke.Color = Color3.fromRGB(10, 6, 24)
    stroke.Parent = label
    return label
end

local function light(object, color, range, brightness)
    local fixture = Instance.new("PointLight")
    fixture.Color, fixture.Range, fixture.Brightness = color, range, brightness or 2
    fixture.Shadows = false
    fixture.Parent = object
end

local function makeLighting()
    Lighting.ClockTime = 18.4
    Lighting.GeographicLatitude = 35
    Lighting.Brightness = 2.4
    Lighting.Ambient = Color3.fromRGB(70, 56, 120)
    Lighting.OutdoorAmbient = Color3.fromRGB(110, 90, 170)
    Lighting.EnvironmentDiffuseScale = 0.6
    Lighting.EnvironmentSpecularScale = 1
    Lighting.ShadowSoftness = 0.25
    Lighting.ExposureCompensation = 0.15
    pcall(function() Lighting.Technology = Enum.Technology.Future end)
    for _, child in Lighting:GetChildren() do
        if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") then child:Destroy() end
    end
    local sky = Instance.new("Sky")
    sky.SunAngularSize = 14
    sky.MoonAngularSize = 9
    sky.StarCount = 4200
    sky.CelestialBodiesShown = true
    sky.Parent = Lighting
    local air = Instance.new("Atmosphere")
    air.Density = 0.34
    air.Offset = 0.12
    air.Color = Color3.fromRGB(198, 150, 255)
    air.Decay = Color3.fromRGB(255, 120, 170)
    air.Glare = 1.6
    air.Haze = 1.9
    air.Parent = Lighting
    local glow = Instance.new("BloomEffect")
    glow.Intensity, glow.Size, glow.Threshold = 0.9, 30, 0.92
    glow.Parent = Lighting
    local rays = Instance.new("SunRaysEffect")
    rays.Intensity, rays.Spread = 0.06, 0.7
    rays.Parent = Lighting
    local grade = Instance.new("ColorCorrectionEffect")
    grade.Name = "Grade"
    grade.Contrast, grade.Saturation, grade.Brightness = 0.12, 0.22, 0.02
    grade.TintColor = Color3.fromRGB(255, 245, 255)
    grade.Parent = Lighting
end

local function crowdRow(model, center, z, y, width, side)
    local palette = {cyan, pink, gold, lime, violet, white, Color3.fromRGB(255, 140, 60)}
    local x = -width / 2 + 1.6
    while x < width / 2 - 1 do
        if random:NextNumber() < 0.78 then
            local color = palette[random:NextInteger(1, #palette)]
            local body = part(model, "Fan", Vector3.new(1.5, 1.9, 1.2),
                center + Vector3.new(x + random:NextNumber(-0.3, 0.3), y + 0.95, z), color, Enum.Material.SmoothPlastic, false)
            body.CastShadow = false
            local head = part(model, "Fan head", Vector3.new(1.1, 1.1, 1.1), body.Position + Vector3.new(0, 1.55, 0),
                Color3.fromRGB(255, 214, 170), Enum.Material.SmoothPlastic, false)
            head.Shape = Enum.PartType.Ball
            head.CastShadow = false
            head.Parent = body
            CollectionService:AddTag(body, "Fan")
            body:SetAttribute("Seed", random:NextNumber(0, 6.28))
            body:SetAttribute("BaseY", body.Position.Y)
            body:SetAttribute("Side", side)
        end
        x += 2.1
    end
end

local function makeMap(name, center, accent, cargo)
    local model = Instance.new("Model")
    model.Name = name
    local function place(nameOfPart, size, position, color, material, collides)
        return part(model, nameOfPart, size, position + center, color, material, collides)
    end
    local function led(size, position, color, tag)
        return strip(model, size, center + position, color, tag)
    end
    place("Foundation", Vector3.new(67, 4, 52), Vector3.new(0, -2, 0), night, Enum.Material.Metal)
    -- Glossy checker floor with glowing seams.
    for x = -3, 3 do
        for z = -2, 2 do
            local tint = (x + z) % 2 == 0 and steel or slate
            local tile = place("Floor tile", Vector3.new(8.7, 0.9, 8.7), Vector3.new(x * 9, 0.43, z * 9), tint, Enum.Material.SmoothPlastic)
            tile.Reflectance = 0.08
        end
    end
    for x = -3, 4 do
        led(Vector3.new(0.18, 0.06, 45), Vector3.new(x * 9 - 4.5, 0.9, 0), x <= 0 and cyan or pink, "Pulse")
    end
    for z = -2, 3 do
        led(Vector3.new(63, 0.06, 0.18), Vector3.new(0, 0.9, z * 9 - 4.5), violet, "Pulse")
    end
    -- Centre emblem ring.
    local ring = place("Centre ring", Vector3.new(0.12, 9, 9), CFrame.new(0, 0.96, 0) * CFrame.Angles(0, 0, math.pi / 2), gold, Enum.Material.Neon, false)
    ring.Shape = Enum.PartType.Cylinder
    ring.Transparency = 0.55
    ring.CastShadow = false
    local inner = place("Centre disc", Vector3.new(0.14, 7.6, 7.6), CFrame.new(0, 0.97, 0) * CFrame.Angles(0, 0, math.pi / 2), night, Enum.Material.SmoothPlastic, false)
    inner.Shape = Enum.PartType.Cylinder
    for i = 1, 12 do
        local angle = i * math.pi / 6
        local at = CFrame.new(center + Vector3.new(math.cos(angle) * 5.4, 0.98, math.sin(angle) * 5.4)) * CFrame.Angles(0, -angle, 0)
        local chevron = strip(model, Vector3.new(0.4, 0.08, 1.4), at, i % 2 == 0 and cyan or pink, "Pulse")
        chevron.Name = "Chevron"
    end
    -- Fighter start pads.
    for _, side in {-1, 1} do
        local pad = place("Start pad", Vector3.new(0.14, 6, 6), CFrame.new(side * 13, 0.97, 0) * CFrame.Angles(0, 0, math.pi / 2),
            side == -1 and cyan or pink, Enum.Material.Neon, false)
        pad.Shape = Enum.PartType.Cylinder
        pad.Transparency = 0.6
        pad.CastShadow = false
        CollectionService:AddTag(pad, "Pulse")
        pad:SetAttribute("Seed", side)
    end

    for _, side in {-1, 1} do
        local sideColor = side == -1 and cyan or pink
        place("Boundary", Vector3.new(1, 17, 47), Vector3.new(side * 32, 7, 0), steel, Enum.Material.ForceField).Transparency = 0.86
        place("Boundary", Vector3.new(63, 17, 1), Vector3.new(0, 7, side * 23.5), steel, Enum.Material.ForceField).Transparency = 0.86
        led(Vector3.new(0.5, 0.3, 45), Vector3.new(side * 30.5, 1.05, 0), sideColor, "Chase")
        led(Vector3.new(60, 0.3, 0.5), Vector3.new(0, 1.05, side * 22), accent, "Chase")
        for row = 1, 4 do
            place("Grandstand", Vector3.new(63, 1.6, 3.2), Vector3.new(0, row * 1.6, side * (24 + row * 3.0)), steel)
            led(Vector3.new(60, 0.16, 0.2), Vector3.new(0, row * 1.6 + 0.8, side * (22.45 + row * 3.0)), row % 2 == 0 and accent or violet, "Pulse")
            crowdRow(model, center, side * (24.3 + row * 3.0), row * 1.6 + 0.8, 60, side)
        end
        for _, corner in {-1, 1} do
            local post = place("Light tower", Vector3.new(2.4, 22, 2.4), Vector3.new(side * 33, 9.5, corner * 24), night, Enum.Material.Metal)
            light(post, sideColor, 40, 2.6)
            led(Vector3.new(0.35, 18, 0.35), Vector3.new(side * 31.75, 10, corner * 24), sideColor, "Pulse")
            local lamp = led(Vector3.new(3.4, 0.8, 3.4), Vector3.new(side * 33, 20.9, corner * 24), white)
            local spot = Instance.new("SpotLight")
            spot.Face, spot.Angle, spot.Range, spot.Brightness = Enum.NormalId.Bottom, 60, 48, 3
            spot.Color = sideColor
            spot.Parent = lamp
        end
        -- Coding terminals.
        local x = side * 18
        place("Coding station", Vector3.new(10, 1, 9), Vector3.new(x, 8.2, 16), night, Enum.Material.Metal, false)
        led(Vector3.new(10, 0.24, 0.31), Vector3.new(x, 8.75, 20.35), sideColor, "Pulse")
        place("Cabinet pedestal", Vector3.new(6.8, 7.4, 5), Vector3.new(x, 4, 17.8), steel, Enum.Material.Metal)
        led(Vector3.new(6.9, 0.3, 0.3), Vector3.new(x, 7.3, 15.28), sideColor)
        place("Cabinet housing", Vector3.new(7.4, 3.7, 1.7), Vector3.new(x, 10.4, 12.2), sideColor, Enum.Material.SmoothPlastic, false)
        place("Cabinet bezel", Vector3.new(6.9, 3.3, 0.4), Vector3.new(x, 10.4, 11.25), night, nil, false)
        place("Cabinet keypad", Vector3.new(7, 0.4, 1.5), Vector3.new(x, 8.9, 13.4), slate, nil, false)
        for cap = -1, 1 do
            led(Vector3.new(0.34, 0.16, 0.33), Vector3.new(x + cap * 0.65, 9.2, 13.7), ({cyan, gold, pink})[cap + 2])
        end
        local console = place("Terminal screen", Vector3.new(6.2, 2.6, 0.5), Vector3.new(x, 10.45, 11.1), Color3.fromRGB(12, 10, 30), Enum.Material.Neon, false)
        console.Transparency = 0
        textOn(console, side == -1 and "PLAYER 1" or "PLAYER 2", sideColor)
    end
    -- Overhead truss with hanging fills.
    for _, side in {-1, 1} do
        local rig = place("Overhead light rig", Vector3.new(34, 0.8, 1.7), Vector3.new(0, 18, side * 18), night, Enum.Material.Metal, false)
        led(Vector3.new(32, 0.13, 0.7), Vector3.new(0, 17.55, side * 18), Color3.fromRGB(255, 236, 250))
        local fill = Instance.new("SurfaceLight")
        fill.Face, fill.Angle, fill.Range, fill.Brightness = Enum.NormalId.Bottom, 120, 36, 2.4
        fill.Color = Color3.fromRGB(240, 225, 255)
        fill.Parent = rig
    end
    -- Skyline beyond the stands.
    for _, side in {-1, 1} do
        local back = side * 43
        place("Stadium fascia", Vector3.new(75, 12, 2), Vector3.new(0, 5.8, back), night, nil, false)
        led(Vector3.new(74, 0.3, 0.3), Vector3.new(0, 11.8, back - side), accent, "Chase")
        for bay = -3, 3 do
            local height = 16 + ((bay + 3) * 7) % 15
            local x = bay * 11
            place("City block", Vector3.new(8.5, height, 7), Vector3.new(x, height / 2, back + side * 7), night, Enum.Material.Glass, false)
            for floor = 3, height - 3, 3 do
                if random:NextNumber() < 0.55 then
                    led(Vector3.new(6.5, 0.5, 0.2), Vector3.new(x, floor, back + side * 3.45), random:NextNumber() < 0.5 and cyan or pink, "Pulse")
                end
            end
        end
    end
    -- Jumbotron.
    local screen = place("Arena display", Vector3.new(29, 7, 1.2), Vector3.new(0, 14, 22.6), Color3.fromRGB(14, 10, 34), Enum.Material.SmoothPlastic, false)
    local headline = textOn(screen, string.upper(name), accent)
    headline.Name = "Headline"
    CollectionService:AddTag(screen, "Jumbotron")
    led(Vector3.new(30, 0.35, 1.35), Vector3.new(0, 17.75, 22.6), accent, "Chase")
    led(Vector3.new(30, 0.35, 1.35), Vector3.new(0, 10.25, 22.6), accent, "Chase")
    -- Floating holo cubes for parallax.
    for i = 1, 6 do
        local angle = i * math.pi / 3
        local cube = place("Holo cube", Vector3.new(1.6, 1.6, 1.6),
            Vector3.new(math.cos(angle) * 26, 15 + (i % 3) * 1.5, math.sin(angle) * 16), i % 2 == 0 and cyan or pink, Enum.Material.Neon, false)
        cube.Transparency = 0.25
        cube.CastShadow = false
        CollectionService:AddTag(cube, "Spin")
        cube:SetAttribute("Seed", i)
        cube:SetAttribute("BaseY", cube.Position.Y)
    end
    if cargo then
        for _, side in {-1, 1} do
            local crate = place("Cargo cover", Vector3.new(8, 5.4, 6), Vector3.new(side * 9, 3.6, side * 12), Color3.fromRGB(70, 52, 130), Enum.Material.Metal)
            crate.Reflectance = 0.05
            led(Vector3.new(8.1, 0.3, 0.3), Vector3.new(side * 9, 6.3, side * 12 - 2.95), gold, "Pulse")
            led(Vector3.new(8.1, 0.3, 0.3), Vector3.new(side * 9, 6.3, side * 12 + 2.95), gold, "Pulse")
        end
    end
    -- Ambient sparkles drifting over the arena.
    local dust = place("Ambient dust", Vector3.new(60, 1, 44), Vector3.new(0, 8, 0), night, nil, false)
    dust.Transparency = 1
    local emitter = Instance.new("ParticleEmitter")
    emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    emitter.Rate = 9
    emitter.Lifetime = NumberRange.new(5, 8)
    emitter.Speed = NumberRange.new(0.3, 1)
    emitter.SpreadAngle = Vector2.new(180, 180)
    emitter.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0)})
    emitter.Color = ColorSequence.new(cyan, pink)
    emitter.LightEmission = 1
    emitter.Transparency = NumberSequence.new(0.2)
    emitter.Parent = dust
    model.Parent = workspace
    return {model = model, center = center}
end

function Arena.build()
    makeLighting()
    local maps = {
        makeMap("Debug Pit", Vector3.zero, pink, false),
        makeMap("Stack Yard", Vector3.new(120, 0, 0), gold, true),
    }
    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "Lobby Spawn"
    spawn.Size = Vector3.new(44, 2, 28)
    spawn.Position = Vector3.new(0, 4, 61)
    spawn.Anchored, spawn.Neutral, spawn.Duration = true, true, 0
    spawn.Material, spawn.Color = Enum.Material.SmoothPlastic, slate
    spawn.Parent = workspace
    local decal = spawn:FindFirstChildOfClass("Decal")
    if decal then decal:Destroy() end
    for _, side in {-1, 1} do
        strip(workspace, Vector3.new(43, 0.25, 0.5), Vector3.new(0, 5.15, 61 + side * 13.3), cyan, "Chase")
        strip(workspace, Vector3.new(0.5, 0.25, 26.6), Vector3.new(side * 21.4, 5.15, 61), pink, "Chase")
    end
    local marquee = part(workspace, "Lobby marquee", Vector3.new(34, 6, 1.3), Vector3.new(0, 12, 49), night, nil, false)
    marquee.CFrame *= CFrame.Angles(0, math.pi, 0)
    textOn(marquee, "NOOB VS SENIOR", gold)
    strip(workspace, Vector3.new(35, 0.4, 1.4), Vector3.new(0, 15.2, 49), cyan, "Chase")
    strip(workspace, Vector3.new(35, 0.4, 1.4), Vector3.new(0, 8.8, 49), pink, "Chase")
    return maps, spawn
end

function Arena.place(map, character, slot, coding)
    local side = slot == 1 and -1 or 1
    local position = map.center + (coding and Vector3.new(side * 18, 12, 16) or Vector3.new(side * 13, 4, 0))
    local target = map.center + (coding and Vector3.new(side * 18, 12, 7) or Vector3.new(-side * 13, 4, 0))
    character:PivotTo(CFrame.lookAt(position, target))
end

return Arena
