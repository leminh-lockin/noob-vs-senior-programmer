local Debris = game:GetService("Debris")
local Config = require(game.ReplicatedStorage.Shared.GameConfig)
local Motion = require(script.Parent.Motion)
local Combat = {}
local colors = {
    Light = Color3.fromRGB(247, 229, 189),
    Heavy = Color3.fromRGB(228, 78, 49),
    Special = Color3.fromRGB(245, 166, 35),
}

local function effect(position, color, size)
    local ring = Instance.new("Part")
    ring.Name = "Impact"
    ring.Shape = Enum.PartType.Cylinder
    ring.Size = Vector3.new(0.12, size, size)
    ring.CFrame = CFrame.new(position - Vector3.new(0, 2.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
    ring.Material = Enum.Material.Neon
    ring.Color = color
    ring.Transparency = 0.5
    ring.Anchored = true
    ring.CanCollide = false
    ring.CanTouch = false
    ring.CanQuery = false
    ring.Parent = workspace
    game:GetService("TweenService"):Create(ring, TweenInfo.new(0.24), {
        Size = Vector3.new(0.12, size * 1.85, size * 1.85), Transparency = 1,
    }):Play()
    Debris:AddItem(ring, 0.25)
end

function Combat.act(fighter, opponent, action, valid, publish)
    local now = workspace:GetServerTimeNow()
    if action == "Dash" then
        if now < fighter.dashAt or now < fighter.attackAt or now < fighter.guardUntil then return end
        fighter.dashAt = now + 2
        fighter.evadeUntil = now + 0.28
        local direction = fighter.humanoid.MoveDirection
        if direction.Magnitude < 0.1 then direction = fighter.root.CFrame.LookVector end
        Motion.dash(fighter.character)
        fighter.root:ApplyImpulse(direction * fighter.root.AssemblyMass * 38)
        effect(fighter.root.Position, colors.Light, 2)
        return
    elseif action == "Block" then
        if now < fighter.blockAt or now < fighter.attackAt then return end
        fighter.blockAt = now + 1.55
        fighter.guardUntil = now + 0.72
        fighter.parryUntil = now + 0.18
        Motion.guard(fighter.character)
        fighter.hit = "Guard up"
        publish()
        return
    end

    local attack = Config.ATTACKS[action]
    if not attack or now < fighter.attackAt or now < fighter.guardUntil
        or (action == "Special" and not fighter.skill) then return end
    fighter.attackAt = now + attack.recovery
    fighter.windupUntil = now + attack.windup
    if action == "Light" then fighter.leftStrike = not fighter.leftStrike end
    Motion.attack(fighter.character, action, attack.windup, fighter.leftStrike)
    fighter.hit = attack.name .. " winding up"
    effect(fighter.root.Position, colors[action], action == "Light" and 2 or 4)
    publish()
    task.delay(attack.windup, function()
        if not valid() or opponent.hp <= 0 or fighter.hp <= 0 then return end
        local delta = opponent.root.Position - fighter.root.Position
        local obstruction = RaycastParams.new()
        obstruction.FilterType = Enum.RaycastFilterType.Exclude
        obstruction.FilterDescendantsInstances = {fighter.character, opponent.character}
        local instant = workspace:GetServerTimeNow()
        if delta.Magnitude > attack.range or workspace:Raycast(fighter.root.Position, delta, obstruction) then
            fighter.hit = "Out of reach"
            fighter.combo = 0
        elseif instant < opponent.evadeUntil then
            fighter.hit = "Dodged"
            fighter.combo = 0
        elseif instant < opponent.parryUntil then
            fighter.attackAt = math.max(fighter.attackAt, instant + 0.55)
            Motion.recoil(fighter.character, false)
            fighter.hit = "Perfect guard"
            fighter.combo = 0
            opponent.guardUntil, opponent.parryUntil = 0, 0
            opponent.counterUntil = instant + 2
            opponent.hit = "COUNTER READY / NEXT HIT +8"
            effect(opponent.root.Position, Color3.fromRGB(255, 223, 161), 5)
        else
            local guarded = instant < opponent.guardUntil
            local counter = instant < fighter.counterUntil and not guarded
            if guarded then
                fighter.combo = 0
            else
                fighter.combo = instant <= fighter.comboUntil and math.min(3, fighter.combo + 1) or 1
                fighter.comboUntil = instant + 2.1
            end
            local damage = guarded and math.ceil(attack.damage * 0.24)
                or attack.damage + math.max(0, (fighter.combo - 1) * 2) + (counter and 8 or 0)
            if counter then fighter.counterUntil = 0 end
            opponent.hp = math.max(0, opponent.hp - damage)
            if opponent.hp == 0 then
                opponent.root.Anchored = true
                Motion.knockout(opponent.character)
            else
                Motion.recoil(opponent.character, guarded)
            end
            if action == "Special" then fighter.skill = false end
            fighter.damage += damage
            fighter.hit = guarded and "Blocked / " .. damage
                or (counter and "COUNTER" or attack.name) .. " / " .. damage
                    .. (fighter.combo > 1 and " / x" .. fighter.combo or "")
            opponent.hit = guarded and "Guard absorbed the hit" or "Hit for " .. damage
            effect(opponent.root.Position, colors[action], guarded and 3 or 5)
        end
        publish()
    end)
end

return Combat
