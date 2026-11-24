local remote = game:GetService("ReplicatedStorage"):WaitForChild("CombatMotion")
local Motion = require(script.Parent:WaitForChild("CombatMotion"))

remote.OnClientEvent:Connect(function(action, character, ...)
    if character and character.Parent then Motion[action](character, ...) end
end)
