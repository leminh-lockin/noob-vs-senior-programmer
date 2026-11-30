local Players = game:GetService("Players")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("CombatMotion")
local Motion = require(script.Parent:WaitForChild("CombatMotion"))

remote.OnClientEvent:Connect(function(action, character, ...)
    if character and character.Parent then Motion[action](character, ...) end
end)

-- Knockback should stagger, never trip the fighter into a lasting ragdoll.
local function steady(character)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid then return end
    for _, stateType in {Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll} do
        humanoid:SetStateEnabled(stateType, false)
    end
end
local player = Players.LocalPlayer
if player.Character then task.spawn(steady, player.Character) end
player.CharacterAdded:Connect(steady)
