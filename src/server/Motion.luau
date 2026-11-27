local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = Instance.new("RemoteEvent")
remote.Name = "CombatMotion"
remote.Parent = ReplicatedStorage

local Motion = {}
for _, action in {"attack", "guard", "dash", "recoil", "knockout", "reset", "push"} do
    Motion[action] = function(character, ...)
        remote:FireAllClients(action, character, ...)
    end
end

return Motion
