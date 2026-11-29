local Players = game:GetService("Players")
local player = Players.LocalPlayer
local cameraChanged

local function followCharacter(character)
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
    local camera = workspace.CurrentCamera
    if character == player.Character and humanoid and camera then
        camera.CameraSubject = humanoid
        if camera.CameraType ~= Enum.CameraType.Custom then
            camera.CameraType = Enum.CameraType.Custom
        end
    end
end

local function bindCamera()
    if cameraChanged then cameraChanged:Disconnect() end
    local camera = workspace.CurrentCamera
    if camera then
        cameraChanged = camera:GetPropertyChangedSignal("CameraType"):Connect(function()
            if camera.CameraType ~= Enum.CameraType.Custom then
                followCharacter(player.Character)
            end
        end)
    end
    followCharacter(player.Character)
end

player.CharacterAdded:Connect(followCharacter)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
task.defer(bindCamera)
