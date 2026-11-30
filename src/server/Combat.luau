local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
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

-- Stats for a basic attack after the equipped weapon's bonuses.
local function attackStats(fighter, action)
    local base = Config.ATTACKS[action]
    if not base then return nil end
    local bonus = Weapons.get(fighter.weapon)[action]
    if not bonus then return base end
    return {
        name = base.name, damage = base.damage + (bonus.damage or 0), range = base.range + (bonus.range or 0),
        recovery = base.recovery, windup = base.windup, knockback = base.knockback * (bonus.knockback or 1),
        lift = base.knockback * 0.18,
    }
end

-- Resolves one hit attempt. `spec` holds name, damage, range, knockback, lift and the action label.
local function strike(fighter, opponent, spec, valid, publish)
    if not valid() or opponent.hp <= 0 or fighter.hp <= 0 then return end
    local delta = opponent.root.Position - fighter.root.Position
    local obstruction = RaycastParams.new()
    obstruction.FilterType = Enum.RaycastFilterType.Exclude
    obstruction.FilterDescendantsInstances = {fighter.character, opponent.character}
    local instant = workspace:GetServerTimeNow()
    local reach = spec.area and delta.Magnitude > spec.range
        or not spec.area and (delta.Magnitude > spec.range or workspace:Raycast(fighter.root.Position, delta, obstruction))
    if reach then
        fighter.hit = "Out of reach"
        if not spec.keepCombo then fighter.combo = 0 end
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
        elseif not spec.noCombo then
            fighter.combo = instant <= fighter.comboUntil and math.min(5, fighter.combo + 1) or 1
            fighter.comboUntil = instant + 2.1
        end
        local damage = guarded and math.ceil(spec.damage * 0.24)
            or spec.damage + (spec.noCombo and 0 or math.max(0, (fighter.combo - 1) * 2)) + (counter and 8 or 0)
        if counter then fighter.counterUntil = 0 end
        damage = math.min(damage, opponent.hp)
        opponent.hp -= damage
        local knockout = opponent.hp == 0
        if knockout then
            opponent.root.Anchored = true
            Motion.knockout(opponent.character)
        else
            Motion.recoil(opponent.character, guarded)
            shove(opponent, flat(delta) * spec.knockback * (guarded and 0.35 or 1)
                + Vector3.new(0, guarded and 0 or (spec.lift or 0), 0))
        end
        if spec.action == "Special" then fighter.skill = false end
        fighter.damage += damage
        fighter.maxCombo = math.max(fighter.maxCombo or 0, fighter.combo)
        if knockout then fighter.knockouts = (fighter.knockouts or 0) + 1 end
        fighter.hit = guarded and "Blocked / " .. damage
            or (counter and "COUNTER" or spec.name) .. " / " .. damage
                .. (fighter.combo > 1 and " / x" .. fighter.combo or "")
        opponent.hit = guarded and "Guard absorbed the hit" or "Hit for " .. damage
        fx:FireAllClients("hit", {
            attacker = fighter.character, victim = opponent.character, amount = damage, action = spec.action,
            weapon = fighter.weapon, guarded = guarded, counter = counter, combo = fighter.combo, knockout = knockout,
        })
    end
    publish()
end

local function useSkill(fighter, opponent, valid, publish, now)
    local weapon = Weapons.get(fighter.weapon)
    local skill = weapon.skill
    if not skill or now < (fighter.skillAt or 0) or now < fighter.attackAt or now < fighter.guardUntil then return end
    fighter.skillAt = now + skill.cooldown
    fighter.attackAt = now + skill.recovery
    fighter.windupUntil = now + skill.windup
    Motion.attack(fighter.character, skill.pose, skill.windup, false)
    fighter.hit = skill.name .. "!"
    fx:FireAllClients("skill", {character = fighter.character, target = opponent.character, weapon = weapon.id, windup = skill.windup})
    publish()
    local spec = {name = skill.name, damage = skill.damage, range = skill.range, knockback = skill.knockback,
        lift = skill.lift, action = "Skill"}
    if skill.kind == "lunge" then
        local direction = flat(opponent.root.Position - fighter.root.Position)
        fighter.evadeUntil = now + 0.2
        shove(fighter, direction * skill.dash)
        task.delay(skill.windup + 0.12, function() strike(fighter, opponent, spec, valid, publish) end)
    elseif skill.kind == "slam" then
        spec.area = true
        task.delay(skill.windup, function()
            if valid() then fx:FireAllClients("slam", {character = fighter.character, radius = skill.range}) end
            strike(fighter, opponent, spec, valid, publish)
        end)
    elseif skill.kind == "bolts" then
        spec.keepCombo, spec.noCombo = true, true
        for index = 1, skill.bolts do
            task.delay(skill.windup + (index - 1) * skill.spacing, function()
                if not valid() then return end
                fx:FireAllClients("bolt", {from = fighter.character, to = opponent.character, color = weapon.color})
                -- Bolts land a beat after they fly, so a late dash or guard still counts.
                task.delay(0.14, function() strike(fighter, opponent, spec, valid, publish) end)
            end)
        end
    end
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
    elseif action == "Skill" then
        useSkill(fighter, opponent, valid, publish, now)
        return
    end

    local attack = attackStats(fighter, action)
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
        strike(fighter, opponent, {name = attack.name, damage = attack.damage, range = attack.range,
            knockback = attack.knockback, lift = attack.lift, action = action}, valid, publish)
    end)
end

return Combat
