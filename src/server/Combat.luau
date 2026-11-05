local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local Combat = {}

local BASIC_ATTACK = {name = "Slap", damage = 10, range = 9, color = Color3.fromRGB(230, 223, 195)}
local ATTACK_DELAY = 0.65

local function flash(origin, target, color)
    local effect = Instance.new("Part")
    effect.Name = "Hit"
    effect.Anchored = true
    effect.CanCollide = false
    effect.CanQuery = false
    effect.CanTouch = false
    effect.Material = Enum.Material.Neon
    effect.Color = color
    effect.Size = Vector3.new(0.35, 0.35, (target - origin).Magnitude)
    effect.CFrame = CFrame.lookAt((origin + target) / 2, target)
    effect.Parent = workspace
    Debris:AddItem(effect, 0.15)
end

function Combat.attack(attacker, defender, action, now)
    local attack = BASIC_ATTACK
    if action == "Special" then
        attack = Config.SKILLS[attacker.skill]
        if not attack then
            return
        end
    end
    if now < attacker.nextAttack or not attacker.root.Parent or not defender.root.Parent then
        return
    end

    local origin = attacker.root.Position
    local target = defender.root.Position
    local offset = target - origin
    attacker.nextAttack = now + ATTACK_DELAY
    if offset.Magnitude > attack.range then
        return "Out of range"
    end

    local ray = RaycastParams.new()
    ray.FilterType = Enum.RaycastFilterType.Exclude
    ray.FilterDescendantsInstances = {attacker.character, defender.character}
    if workspace:Raycast(origin, offset, ray) then
        return "Blocked"
    end

    if action == "Special" then
        attacker.skill = nil
    end
    defender.humanoid:TakeDamage(attack.damage)
    flash(origin, target, attack.color)
    return attack.name .. " hit for " .. attack.damage
end

return Combat
