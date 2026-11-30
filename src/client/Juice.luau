-- Game feel: hit sparks, floating damage numbers, announcer banners, confetti, and sounds.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local Ui = require(script.Parent:WaitForChild("Ui"))
local Weapons = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Weapons"))

local C = Ui.colors
local Juice = {motion = true}
local player = Players.LocalPlayer
local gui
local banners
local random = Random.new()

local sounds = {
    hit = {id = "rbxasset://sounds/impact_explosion_03.mp3", volume = 0.32, speed = 1.9},
    heavy = {id = "rbxasset://sounds/impact_explosion_03.mp3", volume = 0.5, speed = 1.25},
    special = {id = "rbxasset://sounds/impact_explosion_03.mp3", volume = 0.7, speed = 0.85},
    block = {id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.5, speed = 1.6},
    whoosh = {id = "rbxasset://sounds/action_jump.mp3", volume = 0.35, speed = 1.7},
    ouch = {id = "rbxasset://sounds/ouch.ogg", volume = 0.4, speed = 1},
    oof = {id = "rbxasset://sounds/oof.ogg", volume = 0.55, speed = 1},
    tick = {id = "rbxasset://sounds/volume_slider.ogg", volume = 0.5, speed = 1.1},
    go = {id = "rbxasset://sounds/impact_explosion_03.mp3", volume = 0.45, speed = 1.5},
    ding = {id = "rbxasset://sounds/volume_slider.ogg", volume = 0.6, speed = 2.6},
    buzz = {id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.5, speed = 0.6},
}
local pool = {}

function Juice.sound(name, pitch)
    local spec = sounds[name]
    if not spec then return end
    local sound = pool[name]
    if not sound then
        sound = Ui.new("Sound", SoundService, {Name = "Fx_" .. name, SoundId = spec.id, Volume = spec.volume})
        pool[name] = sound
    end
    -- Clone so overlapping hits do not cut each other off.
    local voice = sound:Clone()
    voice.PlaybackSpeed = spec.speed * (pitch or random:NextNumber(0.94, 1.06))
    voice.Parent = SoundService
    voice:Play()
    Debris:AddItem(voice, 3)
end

function Juice.init(screen)
    gui = screen
    banners = Ui.new("Frame", gui, {
        Name = "Banners", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 50,
    })
end

-- Big centred announcer text. Returns the label so callers can chain.
function Juice.banner(text, color, options)
    if not banners then return end
    options = options or {}
    local holder = Ui.new("Frame", banners, {
        BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = options.position or UDim2.fromScale(0.5, 0.42), Size = UDim2.new(0.9, 0, 0, options.height or 130), ZIndex = 50,
    })
    local scale = Ui.new("UIScale", holder, {Scale = 2.6})
    local label = Ui.text(holder, {
        text = text, size = options.size or 110, font = Ui.fonts.display, color = Color3.new(1, 1, 1),
        align = Enum.TextXAlignment.Center, outline = options.outline or 7, z = 51, scaled = true,
    })
    label.Rotation = options.tilt or -4
    Ui.gradient(label, ColorSequence.new({
        ColorSequenceKeypoint.new(0, Ui.lighten(color, 0.55)),
        ColorSequenceKeypoint.new(0.55, color),
        ColorSequenceKeypoint.new(1, Ui.darken(color, 0.25)),
    }), nil, 90)
    label.TextTransparency = 1
    local sub
    if options.sub then
        sub = Ui.text(holder, {
            text = options.sub, size = 28, color = C.text, align = Enum.TextXAlignment.Center, outline = 3, z = 51,
            position = UDim2.new(0, 0, 1, 4), dimensions = UDim2.new(1, 0, 0, 34),
        })
        sub.TextTransparency = 1
    end
    Ui.tween(scale, 0.32, {Scale = 1}, Enum.EasingStyle.Back)
    Ui.tween(label, 0.12, {TextTransparency = 0})
    if sub then Ui.tween(sub, 0.25, {TextTransparency = 0}) end
    local hold = options.hold or 0.9
    task.delay(hold, function()
        if not holder.Parent then return end
        Ui.tween(scale, 0.25, {Scale = options.exitScale or 0.7}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        Ui.tween(label, 0.25, {TextTransparency = 1})
        local stroke = label:FindFirstChildOfClass("UIStroke")
        if stroke then Ui.tween(stroke, 0.25, {Transparency = 1}) end
        if sub then
            Ui.tween(sub, 0.2, {TextTransparency = 1})
            local subStroke = sub:FindFirstChildOfClass("UIStroke")
            if subStroke then Ui.tween(subStroke, 0.2, {Transparency = 1}) end
        end
        Debris:AddItem(holder, 0.3)
    end)
    return label
end

function Juice.clearBanners()
    if banners then banners:ClearAllChildren() end
end

-- Confetti that rains over the whole screen.
function Juice.confetti(count)
    if not banners then return end
    local palette = {C.cyan, C.pink, C.gold, C.lime, C.violet, C.orange}
    for _ = 1, count or 70 do
        local size = random:NextInteger(8, 16)
        local piece = Ui.new("Frame", banners, {
            BackgroundColor3 = palette[random:NextInteger(1, #palette)], BorderSizePixel = 0,
            Size = UDim2.fromOffset(size, size * random:NextNumber(0.4, 1)), AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(random:NextNumber(0, 1), 0, 0, -random:NextInteger(10, 260)), Rotation = random:NextInteger(0, 360), ZIndex = 49,
        })
        local fall = random:NextNumber(1.8, 3.2)
        Ui.tween(piece, fall, {
            Position = UDim2.new(piece.Position.X.Scale + random:NextNumber(-0.15, 0.15), 0, 1.1, 0),
            Rotation = piece.Rotation + random:NextInteger(-540, 540),
        }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
        Debris:AddItem(piece, fall + 0.1)
    end
end

-- Full-screen tinted flash.
function Juice.flash(color, strength)
    if not banners or not Juice.motion then return end
    local overlay = Ui.new("Frame", banners, {
        BackgroundColor3 = color, BackgroundTransparency = 1 - (strength or 0.25), Size = UDim2.fromScale(1, 1), ZIndex = 48,
    })
    Ui.tween(overlay, 0.28, {BackgroundTransparency = 1})
    Debris:AddItem(overlay, 0.3)
end

-- ===== World effects =====

local function rootOf(character)
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function headOf(character)
    return character and (character:FindFirstChild("Head") or rootOf(character))
end

local function worldPart(fields)
    local object = Ui.new("Part", workspace, {
        Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
        Material = Enum.Material.Neon, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth,
    })
    for key, value in fields do object[key] = value end
    return object
end

local sparkTemplate
local function emitter()
    if sparkTemplate then return sparkTemplate end
    local holder = worldPart({Name = "SparkHolder", Transparency = 1, Size = Vector3.one * 0.2, CFrame = CFrame.new(0, -500, 0)})
    local attachment = Ui.new("Attachment", holder)
    local sparks = Ui.new("ParticleEmitter", attachment, {
        Name = "Sparks", Texture = "rbxasset://textures/particles/sparkles_main.dds", Enabled = false,
        Lifetime = NumberRange.new(0.25, 0.55), Speed = NumberRange.new(18, 34), SpreadAngle = Vector2.new(180, 180),
        Drag = 6, LightEmission = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200),
        Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0)}),
        Transparency = NumberSequence.new(0),
    })
    local dust = Ui.new("ParticleEmitter", attachment, {
        Name = "Puff", Texture = "rbxasset://textures/particles/smoke_main.dds", Enabled = false,
        Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(180, 180),
        Drag = 4, LightEmission = 0.4, Rotation = NumberRange.new(0, 360),
        Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3)}),
        Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1)}),
    })
    sparkTemplate = {holder = holder, attachment = attachment, sparks = sparks, dust = dust}
    return sparkTemplate
end

function Juice.burst(position, color, amount)
    local template = emitter()
    template.attachment.WorldPosition = position
    template.sparks.Color = ColorSequence.new(Ui.lighten(color, 0.5), color)
    template.dust.Color = ColorSequence.new(color)
    template.sparks:Emit(amount or 18)
    template.dust:Emit(math.ceil((amount or 18) / 4))
end

function Juice.shockwave(position, color, size, time)
    local ring = worldPart({
        Name = "Shockwave", Shape = Enum.PartType.Cylinder, Color = color, Transparency = 0.25,
        Size = Vector3.new(0.15, size * 0.3, size * 0.3), CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2),
    })
    Ui.tween(ring, time or 0.3, {Size = Vector3.new(0.15, size, size), Transparency = 1})
    Debris:AddItem(ring, (time or 0.3) + 0.05)
end

function Juice.orb(position, color, size, time)
    local ball = worldPart({
        Name = "ImpactOrb", Shape = Enum.PartType.Ball, Color = color, Transparency = 0.1,
        Size = Vector3.one * size * 0.3, CFrame = CFrame.new(position),
    })
    Ui.tween(ball, time or 0.18, {Size = Vector3.one * size, Transparency = 1})
    Debris:AddItem(ball, (time or 0.18) + 0.05)
end

function Juice.highlight(character, color, time)
    if not character or not character.Parent then return end
    local glow = Ui.new("Highlight", character, {
        FillColor = color, OutlineColor = Color3.new(1, 1, 1), FillTransparency = 0.15, OutlineTransparency = 0,
        DepthMode = Enum.HighlightDepthMode.Occluded,
    })
    Ui.tween(glow, time or 0.3, {FillTransparency = 1, OutlineTransparency = 1})
    Debris:AddItem(glow, (time or 0.3) + 0.05)
end

-- Floating number above a character's head.
function Juice.popup(character, text, color, size)
    local head = headOf(character)
    if not head then return end
    local board = Ui.new("BillboardGui", head, {
        Name = "Popup", Size = UDim2.fromOffset(240, 90), StudsOffsetWorldSpace = Vector3.new(random:NextNumber(-1.4, 1.4), 2.6, 0),
        AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 200,
    })
    local label = Ui.text(board, {
        text = text, size = size or 46, font = Ui.fonts.display, color = Color3.new(1, 1, 1),
        align = Enum.TextXAlignment.Center, outline = 4, scaled = true,
    })
    Ui.gradient(label, ColorSequence.new(Ui.lighten(color, 0.6), color), nil, 90)
    label.Rotation = random:NextNumber(-12, 12)
    local scale = Ui.new("UIScale", label, {Scale = 0.2})
    Ui.tween(scale, 0.22, {Scale = 1}, Enum.EasingStyle.Back)
    Ui.tween(board, 0.9, {StudsOffsetWorldSpace = board.StudsOffsetWorldSpace + Vector3.new(0, 3.4, 0)}, Enum.EasingStyle.Quad)
    task.delay(0.55, function()
        if not label.Parent then return end
        Ui.tween(label, 0.35, {TextTransparency = 1})
        local stroke = label:FindFirstChildOfClass("UIStroke")
        if stroke then Ui.tween(stroke, 0.35, {Transparency = 1}) end
    end)
    Debris:AddItem(board, 1)
end

-- Short neon trail while dashing.
function Juice.trail(character, color)
    local root = rootOf(character)
    if not root then return end
    local a = Ui.new("Attachment", root, {Position = Vector3.new(0, 1.4, 0)})
    local b = Ui.new("Attachment", root, {Position = Vector3.new(0, -1.6, 0)})
    local trail = Ui.new("Trail", root, {
        Attachment0 = a, Attachment1 = b, Lifetime = 0.25, LightEmission = 1, FaceCamera = true,
        Color = ColorSequence.new(color), Transparency = NumberSequence.new(0.2, 1),
    })
    task.delay(0.35, function() trail.Enabled = false end)
    Debris:AddItem(trail, 0.7)
    Debris:AddItem(a, 0.7)
    Debris:AddItem(b, 0.7)
end

local actionColors = {Light = C.cyan, Heavy = C.orange, Special = C.gold}

-- Handles every server combat event.
function Juice.combat(kind, data)
    local mine = player.Character
    if kind == "hit" then
        local victim, attacker = data.victim, data.attacker
        local root = rootOf(victim)
        if not root then return end
        local color = data.guarded and C.mute or data.counter and C.pink
            or (data.action == "Skill" and Weapons.get(data.weapon).color) or actionColors[data.action] or C.text
        local at = root.Position + Vector3.new(0, 1, 0)
        local big = data.action ~= "Light" or data.counter or data.knockout
        if data.action == "Skill" and data.weapon == "Staff" then big = data.knockout end
        Juice.burst(at, color, data.guarded and 8 or big and 34 or 16)
        Juice.orb(at, color, data.guarded and 3 or big and 7 or 4)
        if big then Juice.shockwave(root.Position - Vector3.new(0, 2.4, 0), color, data.action == "Special" and 22 or 13, 0.35) end
        Juice.highlight(victim, data.guarded and C.cyan or Color3.new(1, 1, 1), 0.25)
        local text = data.guarded and ("BLOCK " .. data.amount) or tostring(data.amount)
        if data.counter then text = "COUNTER " .. data.amount end
        Juice.popup(victim, text, color, data.guarded and 30 or big and 62 or 44)
        if data.combo and data.combo > 1 and not data.guarded then
            task.delay(0.08, function() Juice.popup(attacker, "x" .. data.combo .. " COMBO", C.gold, 34) end)
        end
        Juice.sound(data.guarded and "block" or data.action == "Special" and "special" or data.action == "Heavy" and "heavy" or "hit")
        if victim == mine then
            Juice.flash(C.red, data.guarded and 0.08 or big and 0.3 or 0.16)
            if not data.guarded then Juice.sound("ouch") end
        end
        if data.knockout then
            Juice.sound("oof", 1)
            task.delay(0.12, function()
                Juice.banner("K.O.!", C.red, {hold = 1.2, sub = attacker == mine and "WHAT A FINISHER!" or victim == mine and "OUCH... SHAKE IT OFF" or nil})
            end)
        end
    elseif kind == "perfect" then
        local root = rootOf(data.character)
        if root then
            Juice.burst(root.Position + Vector3.new(0, 1, 0), C.gold, 30)
            Juice.shockwave(root.Position - Vector3.new(0, 2.4, 0), C.gold, 16, 0.4)
            Juice.highlight(data.character, C.gold, 0.5)
        end
        Juice.popup(data.character, "PERFECT!", C.gold, 54)
        Juice.sound("ding")
        if data.character == mine then
            Juice.flash(C.gold, 0.2)
        end
    elseif kind == "whiff" then
        Juice.popup(data.character, data.text, C.mute, 30)
    elseif kind == "dash" then
        Juice.trail(data.character, data.character == mine and C.cyan or C.pink)
        Juice.sound("whoosh")
        local root = rootOf(data.character)
        if root then Juice.shockwave(root.Position - Vector3.new(0, 2.4, 0), C.text, 6, 0.25) end
    elseif kind == "guard" then
        Juice.highlight(data.character, C.cyan, 0.7)
    elseif kind == "windup" then
        local root = rootOf(data.character)
        if root and data.action ~= "Light" then
            local color = actionColors[data.action]
            Juice.highlight(data.character, color, data.windup + 0.1)
            Juice.burst(root.Position, color, data.action == "Special" and 24 or 8)
            if data.action == "Special" then
                Juice.popup(data.character, "OVERCLOCK!", C.gold, 56)
                Juice.shockwave(root.Position - Vector3.new(0, 2.4, 0), C.gold, 10, data.windup)
            end
        end
        Juice.sound("whoosh", data.action == "Light" and 1.25 or 0.85)
    elseif kind == "skill" then
        local weapon = Weapons.get(data.weapon)
        local root = rootOf(data.character)
        if root then
            Juice.highlight(data.character, weapon.color, data.windup + 0.2)
            Juice.burst(root.Position, weapon.color, 22)
            Juice.shockwave(root.Position - Vector3.new(0, 2.4, 0), weapon.color, 9, data.windup + 0.1)
        end
        Juice.popup(data.character, string.upper(weapon.skill and weapon.skill.name or weapon.name) .. "!", weapon.color, 48)
        if weapon.id == "Blade" then Juice.trail(data.character, weapon.color) end
        Juice.sound("whoosh", 0.7)
    elseif kind == "slam" then
        local root = rootOf(data.character)
        if root then
            local floor = root.Position - Vector3.new(0, 2.6, 0)
            Juice.shockwave(floor, C.orange, data.radius * 2, 0.45)
            Juice.shockwave(floor, C.gold, data.radius * 1.3, 0.3)
            Juice.burst(floor + Vector3.new(0, 0.5, 0), C.orange, 40)
            Juice.orb(floor, C.orange, 8, 0.25)
        end
        Juice.sound("special", 1.1)
        if data.character == player.Character then Juice.flash(C.orange, 0.12) end
    elseif kind == "bolt" then
        local from, to = rootOf(data.from), rootOf(data.to)
        if not from or not to then return end
        local start = from.Position + from.CFrame.LookVector * 2 + Vector3.new(0, 1.5, 0)
        local bolt = worldPart({Name = "Bolt", Shape = Enum.PartType.Ball, Color = data.color or C.gold,
            Size = Vector3.one * 1.1, CFrame = CFrame.new(start)})
        local glow = Ui.new("PointLight", bolt, {Color = data.color or C.gold, Range = 10, Brightness = 3})
        local a = Ui.new("Attachment", bolt, {Position = Vector3.new(0, 0.4, 0)})
        local b = Ui.new("Attachment", bolt, {Position = Vector3.new(0, -0.4, 0)})
        Ui.new("Trail", bolt, {Attachment0 = a, Attachment1 = b, Lifetime = 0.2, LightEmission = 1, FaceCamera = true,
            Color = ColorSequence.new(data.color or C.gold), Transparency = NumberSequence.new(0, 1)})
        Ui.tween(bolt, 0.14, {CFrame = CFrame.new(to.Position + Vector3.new(0, 1, 0))}, Enum.EasingStyle.Linear)
        Debris:AddItem(bolt, 0.2)
        Juice.sound("whoosh", 1.6)
    end
end

return Juice
