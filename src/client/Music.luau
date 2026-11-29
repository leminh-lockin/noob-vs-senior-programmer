local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local function loop(name, assetId)
    local sound = Instance.new("Sound")
    sound.Name = name
    sound.SoundId = "rbxassetid://" .. assetId
    sound.Looped = true
    sound.Volume = 0
    sound.Parent = SoundService
    return sound
end

local lobby = loop("LobbyMusic", 9048373263)
local fight = loop("FightMusic", 1841610162)
local fades = {}
local active
local enabled = true
local Music = {}

local function fade(sound, volume)
    if fades[sound] then fades[sound]:Cancel() end
    local tween = TweenService:Create(sound, TweenInfo.new(0.55), {Volume = volume})
    fades[sound] = tween
    tween.Completed:Once(function()
        if fades[sound] ~= tween then return end
        fades[sound] = nil
        if volume == 0 then sound:Pause() end
    end)
    if volume > 0 and not sound.Playing then sound.Playing = true end
    tween:Play()
end

function Music.update(phase)
    local nextTrack = enabled and ((phase == "Ready" or phase == "Combat" or phase == "Round") and fight or lobby) or nil
    if nextTrack == active then return end
    if active then fade(active, 0) end
    active = nextTrack
    if active then fade(active, active == fight and 0.14 or 0.11) end
end

function Music.toggle(phase)
    enabled = not enabled
    Music.update(phase)
    return enabled
end

return Music
