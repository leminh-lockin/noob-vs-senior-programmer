local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Motion = require(script.Parent.Motion)
local Combat = {}

-- Clients draw hit sparks and damage numbers from these events.
local fx = Instance.new("RemoteEvent")
fx.Name = "CombatFx"
fx.Parent = ReplicatedStorage

local function shove(fighter, vector)
    if fighter.player then
        Motion.push(fighter.character, vector)
    else
        fighter.root:ApplyImpulse(vector * fighter.root.AssemblyMass)
    end
end

local function flat(vector)
    local planar = Vector3.new(vector.X, 0, vector.Z)
    return planar.Magnitude > 0.05 and planar.Unit or Vector3.new(0, 0, 1)
end

function Combat.act(fighter, opponent, action, valid, publish)
    if fighter.hp <= 0 or opponent.hp <= 0 then return end
    local now = workspace:GetServerTimeNow()
    if action == "Dash" then
        if now < fighter.dashAt or now < fighter.attackAt or now < fighter.guardUntil then return end
        fighter.dashAt = now + Config.DASH_COOLDOWN
        fighter.evadeUntil = now + 0.28
        local direction = fighter.humanoid.MoveDirection
        if direction.Magnitude < 0.1 then direction = fighter.root.CFrame.LookVector end
        Motion.dash(fighter.character)
        shove(fighter, flat(direction) * 38)
        fx:FireAllClients("dash", {character = fighter.character})
        publish()
        return
    elseif action == "Block" then
        if now < fighter.blockAt or now < fighter.attackAt then return end
        fighter.blockAt = now + Config.BLOCK_COOLDOWN
        fighter.guardUntil = now + 0.72
        fighter.parryUntil = now + 0.18
        Motion.guard(fighter.character)
        fighter.hit = "Guard up"
        fx:FireAllClients("guard", {character = fighter.character})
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
    fighter.hit = attack.name .. "!"
    fx:FireAllClients("windup", {character = fighter.character, action = action, windup = attack.windup})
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
            fx:FireAllClients("whiff", {character = fighter.character, text = "MISS"})
        elseif instant < opponent.evadeUntil then
            fighter.hit = "Dodged"
            fighter.combo = 0
            fx:FireAllClients("whiff", {character = opponent.character, text = "DODGE!"})
        elseif instant < opponent.parryUntil then
            fighter.attackAt = math.max(fighter.attackAt, instant + 0.55)
            Motion.recoil(fighter.character, false)
            fighter.hit = "Perfect guard"
            fighter.combo = 0
            opponent.guardUntil, opponent.parryUntil = 0, 0
            opponent.counterUntil = instant + 2
            opponent.hit = "COUNTER READY / NEXT HIT +8"
            shove(fighter, flat(-delta) * 22)
            fx:FireAllClients("perfect", {character = opponent.character, attacker = fighter.character})
        else
            local guarded = instant < opponent.guardUntil
            local counter = instant < fighter.counterUntil and not guarded
            if guarded then
                fighter.combo = 0
            else
                fighter.combo = instant <= fighter.comboUntil and math.min(5, fighter.combo + 1) or 1
                fighter.comboUntil = instant + 2.1
            end
            local damage = guarded and math.ceil(attack.damage * 0.24)
                or attack.damage + math.max(0, (fighter.combo - 1) * 2) + (counter and 8 or 0)
            if counter then fighter.counterUntil = 0 end
            damage = math.min(damage, opponent.hp)
            opponent.hp -= damage
            local knockout = opponent.hp == 0
            if knockout then
                opponent.root.Anchored = true
                Motion.knockout(opponent.character)
            else
                Motion.recoil(opponent.character, guarded)
                shove(opponent, flat(delta) * attack.knockback * (guarded and 0.35 or 1) + Vector3.new(0, guarded and 0 or attack.knockback * 0.18, 0))
            end
            if action == "Special" then fighter.skill = false end
            fighter.damage += damage
            fighter.maxCombo = math.max(fighter.maxCombo or 0, fighter.combo)
            if knockout then fighter.knockouts = (fighter.knockouts or 0) + 1 end
            fighter.hit = guarded and "Blocked / " .. damage
                or (counter and "COUNTER" or attack.name) .. " / " .. damage
                    .. (fighter.combo > 1 and " / x" .. fighter.combo or "")
            opponent.hit = guarded and "Guard absorbed the hit" or "Hit for " .. damage
            fx:FireAllClients("hit", {
                attacker = fighter.character, victim = opponent.character, amount = damage, action = action,
                guarded = guarded, counter = counter, combo = fighter.combo, knockout = knockout,
            })
        end
        publish()
    end)
end

return Combat
