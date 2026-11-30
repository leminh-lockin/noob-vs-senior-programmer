local Weapons = require(game:GetService("ReplicatedStorage").Shared.Weapons)
local Bot = {}
local random = Random.new()

local profiles = {
    Rookie = {delay = 44, reaction = 0.56, guarded = 0.23, aggression = 0.35, speed = 13},
    Rival = {delay = 32, reaction = 0.32, guarded = 0.52, aggression = 0.59, speed = 16},
    Expert = {delay = 20, reaction = 0.20, guarded = 0.75, aggression = 0.75, speed = 17},
}

local solutions = {
    checksum = "n=int(input())\na=map(int,input().split())\nprint(sum(x for x in a if x%2==0))",
    stack = "n=int(input())\na=list(map(int,input().split()))\nprint(sum(a[i]>a[i-1] for i in range(1,n)))",
    signal = "n,k=map(int,input().split())\na=list(map(int,input().split()))\ns=sum(a[:k])\nbest=s\nfor i in range(k,n):\n    s+=a[i]-a[i-k]\n    best=max(best,s)\nprint(best)",
}

function Bot.create(character, difficulty)
    local profile = profiles[difficulty]
    if not profile then return nil end
    local archived = character.Archivable
    character.Archivable = true
    local model = character:Clone()
    character.Archivable = archived
    local root = model:FindFirstChild("HumanoidRootPart")
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid then model:Destroy() return nil end
    for _, object in model:GetDescendants() do
        if object:IsA("LuaSourceContainer") or object:IsA("Accessory") or object:IsA("Tool") or object.Name == "DuelWeapon" then
            object:Destroy()
        elseif object:IsA("BasePart") and object.Name ~= "HumanoidRootPart" then
            object.Color = Color3.fromRGB(165, 66, 39)
            object.Material = Enum.Material.Metal
        end
    end
    model.Name = "Compiler / " .. difficulty
    humanoid.DisplayName = difficulty .. " Compiler"
    humanoid.WalkSpeed = profile.speed
    humanoid.Health = humanoid.MaxHealth
    -- Never let the bot tumble into a ragdoll it cannot recover from.
    for _, stateType in {Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Physics} do
        humanoid:SetStateEnabled(stateType, false)
    end
    -- Spawn far from the lobby so the clone never overlaps (and flings) the player it was copied from.
    model:PivotTo(CFrame.new(0, 400, 0))
    root.Anchored = true
    model.Parent = workspace
    return {character = model, root = root, humanoid = humanoid, profile = profile,
        name = humanoid.DisplayName, slot = 2, wins = 0, damage = 0, attempts = 0}
end

function Bot.plan(fighter, problem)
    local extra = problem.level == "INTERMEDIATE" and 9 or 0
    return fighter.profile.delay + extra + random:NextNumber(-3, 3), solutions[problem.id]
end

function Bot.think(fighter, rival, now)
    if now < (fighter.nextThink or 0) then return nil end
    local profile = fighter.profile
    fighter.nextThink = now + profile.reaction * random:NextNumber(0.85, 1.3)
    local distance = (rival.root.Position - fighter.root.Position).Magnitude
    local direction = rival.root.Position - fighter.root.Position
    local forward = Vector3.new(direction.X, 0, direction.Z)
    if forward.Magnitude < 0.1 then return "Light" end
    forward = forward.Unit
    if distance > 7 then
        local lateral = Vector3.new(-forward.Z, 0, forward.X)
        if not fighter.strafe or now > fighter.strafeUntil then
            fighter.strafe = random:NextInteger(0, 1) == 0 and -1 or 1
            fighter.strafeUntil = now + 1.1
        end
        local origin = fighter.root.Position
        local goal = rival.root.Position - forward * 4 + lateral * fighter.strafe * 2.6
        local ray = RaycastParams.new()
        ray.FilterDescendantsInstances = {fighter.character, rival.character}
        local obstacle = workspace:Raycast(origin, forward * math.min(distance, 14), ray)
        if obstacle then
            local side = lateral * fighter.strafe
            if workspace:Raycast(origin, side * 7, ray) then side = -side end
            goal = origin + side * 8
        end
        fighter.humanoid:MoveTo(goal)
    else
        fighter.humanoid:MoveTo(fighter.root.Position)
        local position = fighter.root.Position
        fighter.root.CFrame = CFrame.lookAt(position, position + forward)
    end
    if now < rival.windupUntil and distance < 13
        and random:NextNumber() < profile.guarded then
        if now >= fighter.blockAt then return "Block" end
        if now >= fighter.dashAt then return "Dash" end
    end
    if fighter.skill and distance < 13 and now >= rival.guardUntil and now >= (fighter.ultimateAt or 0)
        and random:NextNumber() < profile.aggression then return "Special" end
    local skill = Weapons.get(fighter.weapon).skill
    if skill and now >= (fighter.skillAt or 0) and distance < (skill.kind == "bolts" and 30 or skill.kind == "lunge" and 16 or 11)
        and random:NextNumber() < profile.aggression * 0.6 then
        return "Skill"
    end
    if distance > 14 and distance < 25 and now >= fighter.dashAt and random:NextNumber() < profile.aggression then
        return "Dash"
    end
    if distance < 10 and random:NextNumber() < profile.aggression then return "Heavy" end
    if distance < 8 then return "Light" end
    return nil
end

return Bot
