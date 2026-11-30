local Tween = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Motion = {}
-- Strong keys on purpose: Roblox may collect an Instance's Lua wrapper out of a weak table while the model
-- still exists, which dropped the bot's rig mid-round so the K.O. pose was never undone. Rigs are removed
-- in PreSimulation once their character leaves the workspace.
local rigs = {}
local aliases = {
    RightShoulder = "RightArm", ["Right Shoulder"] = "RightArm",
    LeftShoulder = "LeftArm", ["Left Shoulder"] = "LeftArm",
    RightElbow = "RightElbow", LeftElbow = "LeftElbow",
    RightHip = "RightLeg", ["Right Hip"] = "RightLeg",
    LeftHip = "LeftLeg", ["Left Hip"] = "LeftLeg",
    Waist = "Waist", Neck = "Neck", Root = "Root", RootJoint = "Root",
}

local function jointsOf(character)
    local joints = {}
    for _, joint in character:GetDescendants() do
        local name = aliases[joint.Name]
        if name and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
            joints[name] = joint
        end
    end
    return joints
end

local function rigFor(character)
    if rigs[character] then return rigs[character] end
    -- Bots are clones without an Animate script: nothing else drives their joints, so their rest pose is
    -- simply the identity and we write the joints outright instead of layering on top of an animator.
    local rig = {joints = {}, active = {}, version = 0, owned = not character:FindFirstChild("Animate")}
    for name, joint in jointsOf(character) do
        rig.joints[name] = {joint = joint, offset = Instance.new("CFrameValue")}
    end
    rigs[character] = rig
    return rig
end

local function stop(rig)
    rig.version += 1
    for _, tween in rig.active do tween:Cancel() end
    table.clear(rig.active)
end

local function frame(rig, angles, time, style, drop)
    for name, entry in rig.joints do
        local joint = entry.joint
        if joint.Parent then
            local turn = angles[name]
            local target = CFrame.identity
            if name == "Root" and drop then target = target + Vector3.new(0, drop, 0) end
            if turn then
                target *= CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
            end
            local tween = Tween:Create(entry.offset, TweenInfo.new(time, style or Enum.EasingStyle.Quad), {Value = target})
            table.insert(rig.active, tween)
            tween:Play()
        end
    end
end

local function play(character, stages, knockout)
    local rig = rigFor(character)
    stop(rig)
    rig.knockedAt = knockout and os.clock() or nil
    local version = rig.version
    local function advance(index)
        if rig.version ~= version or not character.Parent or not stages[index] then return end
        local stage = stages[index]
        table.clear(rig.active)
        frame(rig, stage[2], stage[1], stage[3], stage[4])
        if stages[index + 1] then
            task.delay(stage[1], function() advance(index + 1) end)
        end
    end
    advance(1)
end

local attacks = {
    Light = {
        {RightArm = {39, 8, 22}, Waist = {0, -12, 0}},
        {RightArm = {-89, -13, -10}, RightElbow = {-18, 0, 0}, Waist = {8, 18, -4}},
        {RightArm = {-66, -10, -8}, LeftArm = {31, 0, -16}, Waist = {3, -11, 4}},
    },
    Heavy = {
        {RightArm = {-110, 0, 39}, RightElbow = {-48, 0, 0}, LeftArm = {-27, 0, -22},
            Waist = {-12, -32, 12}, LeftLeg = {-15, 0, 0}},
        {RightArm = {-22, 0, -39}, LeftArm = {32, 0, -22}, Waist = {27, 28, -14}, Neck = {-13, 0, 0}},
    },
    Special = {
        {RightArm = {-80, 0, 34}, LeftArm = {-80, 0, -34}, RightElbow = {-50, 0, 0},
            LeftElbow = {-50, 0, 0}, Waist = {-17, 0, 0}},
        {RightArm = {-94, -12, 21}, LeftArm = {-94, 12, -21}, Waist = {29, 0, 0}, Neck = {-14, 0, 0}},
    },
}

function Motion.attack(character, action, windup, alternate)
    local move = attacks[action]
    local anticipation, strike = move[1], move[2]
    if action == "Light" and alternate then
        anticipation = {LeftArm = {41, -8, -22}, Waist = {0, 13, 0}}
        strike = move[3]
    end
    play(character, {{windup, anticipation}, {0.09, strike}, {action == "Light" and 0.17 or 0.26, {}}})
end

function Motion.guard(character)
    local closed = {RightArm = {-56, -12, -24}, LeftArm = {-56, 12, 24},
        RightElbow = {-63, 0, 0}, LeftElbow = {-63, 0, 0}, Waist = {13, 0, 0}}
    play(character, {{0.11, closed}, {0.60, closed}, {0.16, {}}})
end

function Motion.dash(character)
    play(character, {{0.07, {Waist = {32, 0, 0}, Neck = {-17, 0, 0},
        RightArm = {36, 0, 14}, LeftArm = {36, 0, -14}, RightLeg = {-22, 0, 0}, LeftLeg = {26, 0, 0}}},
        {0.16, {Waist = {15, 0, 0}, RightArm = {18, 0, 8}, LeftArm = {18, 0, -8}}}, {0.14, {}}})
end

function Motion.recoil(character, guarded)
    play(character, {{0.09, {Waist = {guarded and 10 or -23, 0, -12}, Neck = {13, 0, 12},
        RightArm = {27, 0, 23}, LeftArm = {24, 0, -23}}}, {0.21, {}}})
end

function Motion.knockout(character)
    play(character, {{0.17, {Root = {9, 0, -23}, Waist = {-17, 0, 0},
        RightArm = {22, 0, 35}, LeftArm = {12, 0, -22}}},
        {0.37, {Root = {0, 0, -88}, Neck = {-10, 0, 10}, RightArm = {18, 0, 29},
            LeftArm = {-23, 0, -19}, LeftLeg = {-14, 0, 0}}, Enum.EasingStyle.Quad, -1.8}}, true)
end

-- The local client owns its own character physics, so knockback and dash impulses are applied here.
function Motion.push(character, vector)
    local player = game:GetService("Players").LocalPlayer
    if character ~= player.Character then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    if root and not root.Anchored then
        root:ApplyImpulse(vector * root.AssemblyMass)
    end
end

function Motion.reset(character)
    if character == game:GetService("Players").LocalPlayer.Character then
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
            humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end
    local rig = rigs[character]
    if rig then
        stop(rig)
        rig.knockedAt = nil
        for _, entry in rig.joints do
            entry.offset.Value = CFrame.identity
            if entry.applied and entry.joint.Parent and not rig.owned then
                entry.joint.Transform = entry.base or CFrame.identity
            end
            entry.applied, entry.base = nil, nil
        end
    end
    -- Bots have no animator rewriting their joints, so put the rest pose back by hand on every joint we can
    -- find (not only the cached ones). Otherwise the K.O. pose sticks and the bot stays lying on the floor.
    if not character:FindFirstChild("Animate") then
        for _, joint in jointsOf(character) do
            joint.Transform = CFrame.identity
        end
    end
end

local function same(a, b)
    return (a.Position - b.Position).Magnitude < 1e-3
        and a.LookVector:Dot(b.LookVector) > 0.99999 and a.UpVector:Dot(b.UpVector) > 0.99999
end

RunService.PreSimulation:Connect(function()
    for character, rig in rigs do
        if not character.Parent then
            stop(rig)
            rigs[character] = nil
            continue
        end
        -- The server anchors a knocked-out fighter. Once it is free to move again it must be standing, even if
        -- the reset message was missed: never let a fighter walk around while lying on the floor.
        if rig.knockedAt and os.clock() - rig.knockedAt > 0.8 then
            local root = character:FindFirstChild("HumanoidRootPart")
            if root and not root.Anchored then
                Motion.reset(character)
                continue
            end
        end
        for _, entry in rig.joints do
            local joint = entry.joint
            if not joint.Parent then
                continue
            elseif rig.owned then
                -- Nothing else animates a bot, so its pose is exactly our offset over the rest pose.
                local offset = entry.offset.Value
                if offset ~= CFrame.identity or entry.applied then
                    joint.Transform = offset
                    entry.applied = offset ~= CFrame.identity or nil
                end
            else
                local base = joint.Transform
                -- The animator may skip a joint or throttle a frame. Avoid compounding our own offset.
                -- Compare loosely: the engine may hand back a re-normalized copy of what we wrote.
                if entry.applied and same(base, entry.applied) then base = entry.base end
                local offset = entry.offset.Value
                if offset ~= CFrame.identity or entry.applied then
                    joint.Transform = offset * base
                    entry.base = base
                    entry.applied = offset ~= CFrame.identity and joint.Transform or nil
                end
            end
        end
    end
end)

return Motion
