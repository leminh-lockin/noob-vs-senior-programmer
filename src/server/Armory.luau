-- Builds the held weapon models out of parts and welds them to the fighter's right hand.
local Weapons = require(game:GetService("ReplicatedStorage").Shared.Weapons)
local Armory = {}

local function piece(model, name, size, offset, color, material, shape)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    part.Shape = shape or Enum.PartType.Block
    part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
    part.Massless = true
    part.CastShadow = false
    part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    part:SetAttribute("Offset", offset)
    part.Parent = model
    return part
end

local dark = Color3.fromRGB(30, 24, 60)
local builders = {}

function builders.Hammer(model, info)
    piece(model, "Handle", Vector3.new(0.35, 3.4, 0.35), CFrame.new(0, 1.2, 0), dark, Enum.Material.Metal)
    piece(model, "Band", Vector3.new(0.5, 0.25, 0.5), CFrame.new(0, 0.2, 0), info.color, Enum.Material.Neon)
    piece(model, "Head", Vector3.new(2.2, 1.2, 1.2), CFrame.new(0, 3, 0), Color3.fromRGB(70, 52, 130), Enum.Material.Metal)
    piece(model, "Face A", Vector3.new(0.2, 1.25, 1.25), CFrame.new(1.12, 3, 0), info.color, Enum.Material.Neon)
    piece(model, "Face B", Vector3.new(0.2, 1.25, 1.25), CFrame.new(-1.12, 3, 0), info.color, Enum.Material.Neon)
end

function builders.Blade(model, info)
    piece(model, "Handle", Vector3.new(0.3, 1.1, 0.3), CFrame.new(0, 0.2, 0), dark, Enum.Material.Metal)
    piece(model, "Guard", Vector3.new(1.3, 0.22, 0.4), CFrame.new(0, 0.8, 0), Color3.fromRGB(255, 64, 160), Enum.Material.Neon)
    local blade = piece(model, "Blade", Vector3.new(0.14, 3.8, 0.5), CFrame.new(0, 2.8, 0), info.color, Enum.Material.Neon)
    blade.Transparency = 0.1
    local tip = Instance.new("Attachment")
    tip.Name = "Tip"
    tip.Position = Vector3.new(0, 1.8, 0)
    tip.Parent = blade
    local base = Instance.new("Attachment")
    base.Name = "Base"
    base.Position = Vector3.new(0, -1.8, 0)
    base.Parent = blade
    local trail = Instance.new("Trail")
    trail.Attachment0, trail.Attachment1 = base, tip
    trail.Lifetime = 0.18
    trail.LightEmission = 1
    trail.Color = ColorSequence.new(info.color)
    trail.Transparency = NumberSequence.new(0.3, 1)
    trail.Parent = blade
end

function builders.Staff(model, info)
    piece(model, "Shaft", Vector3.new(0.28, 4.6, 0.28), CFrame.new(0, 1.1, 0), Color3.fromRGB(70, 52, 130), Enum.Material.Metal)
    piece(model, "Ring", Vector3.new(0.2, 1.3, 1.3), CFrame.new(0, 3.5, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(255, 64, 160), Enum.Material.Neon, Enum.PartType.Cylinder)
    local orb = piece(model, "Orb", Vector3.new(0.95, 0.95, 0.95), CFrame.new(0, 3.75, 0), info.color, Enum.Material.Neon, Enum.PartType.Ball)
    local light = Instance.new("PointLight")
    light.Color, light.Range, light.Brightness = info.color, 8, 2
    light.Parent = orb
    local sparkle = Instance.new("ParticleEmitter")
    sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    sparkle.Rate = 6
    sparkle.Lifetime = NumberRange.new(0.4, 0.8)
    sparkle.Speed = NumberRange.new(0.5, 1.5)
    sparkle.Size = NumberSequence.new(0.25, 0)
    sparkle.LightEmission = 1
    sparkle.Color = ColorSequence.new(info.color)
    sparkle.Parent = orb
end

function Armory.unequip(fighter)
    local old = fighter.character and fighter.character:FindFirstChild("DuelWeapon")
    if old then old:Destroy() end
end

function Armory.equip(fighter, id)
    Armory.unequip(fighter)
    fighter.weapon = id or "Fists"
    local info = Weapons.get(fighter.weapon)
    local build = builders[info.id]
    local hand = fighter.character:FindFirstChild("RightHand") or fighter.character:FindFirstChild("Right Arm")
    if not build or not hand then return end
    local model = Instance.new("Model")
    model.Name = "DuelWeapon"
    build(model, info)
    -- Grip sits in the palm and points the weapon forward from the fist. A Weld with a fixed C0 keeps the
    -- weapon in the hand no matter where the character was when it was equipped (a WeldConstraint snapshots
    -- the current gap, which left the weapon lying on the floor after a teleport between rounds).
    local grip = CFrame.new(0, -hand.Size.Y / 2 + 0.1, 0) * CFrame.Angles(math.rad(-90), 0, 0)
    for _, part in model:GetChildren() do
        if part:IsA("BasePart") then
            local offset = part:GetAttribute("Offset") or CFrame.identity
            part.CFrame = hand.CFrame * grip * offset
            local weld = Instance.new("Weld")
            weld.Part0, weld.Part1 = hand, part
            weld.C0 = grip * offset
            weld.Parent = part
        end
    end
    model.Parent = fighter.character
end

return Armory
