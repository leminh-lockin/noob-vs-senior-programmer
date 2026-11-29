-- Cosmetic progression: level, XP, coins, and win streak.
-- Saves to a DataStore when the place allows it and falls back to server memory otherwise.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Config = require(game:GetService("ReplicatedStorage").Shared.GameConfig)

local Profile = {}
local profiles = {}
local loaded = {}
Profile.loaded = Instance.new("BindableEvent")
local store
if not RunService:IsStudio() then
    local ok, result = pcall(function() return DataStoreService:GetDataStore("CodeDuelProfile_v1") end)
    store = ok and result or nil
end

local function blank()
    return {xp = 0, coins = 0, wins = 0, losses = 0, streak = 0, best = 0, solves = 0}
end

function Profile.get(player)
    if not player then return nil end
    local profile = profiles[player]
    if profile then return profile end
    profile = blank()
    profiles[player] = profile
    if store then
        task.spawn(function()
            local ok, saved = pcall(function() return store:GetAsync(tostring(player.UserId)) end)
            if not ok or profiles[player] ~= profile then return end
            if type(saved) == "table" then
                for _, key in {"xp", "coins", "wins", "losses", "solves"} do
                    if type(saved[key]) == "number" then profile[key] += math.max(0, saved[key]) end
                end
                local priorLosses = type(saved.losses) == "number" and math.max(0, saved.losses) or 0
                if profile.losses == priorLosses and type(saved.streak) == "number" then
                    profile.streak += math.max(0, saved.streak)
                end
                profile.best = math.max(profile.best, profile.streak, tonumber(saved.best) or 0)
            end
            loaded[player] = true
            Profile.loaded:Fire(player)
        end)
    end
    return profile
end

function Profile.summary(player)
    local profile = Profile.get(player)
    if not profile then return nil end
    local level = math.floor(profile.xp / Config.XP_PER_LEVEL) + 1
    return {
        level = level, xp = profile.xp % Config.XP_PER_LEVEL, need = Config.XP_PER_LEVEL,
        coins = profile.coins, wins = profile.wins, losses = profile.losses,
        streak = profile.streak, best = profile.best, solves = profile.solves,
    }
end

-- Adds a named reward and returns {xp, coins, label} so the HUD can animate it.
function Profile.grant(player, kind, label)
    local profile = Profile.get(player)
    local reward = Config.REWARDS[kind]
    if not profile or not reward then return nil end
    local before = math.floor(profile.xp / Config.XP_PER_LEVEL)
    profile.xp += reward.xp
    profile.coins += reward.coins
    return {xp = reward.xp, coins = reward.coins, label = label, levelUp = math.floor(profile.xp / Config.XP_PER_LEVEL) > before}
end

function Profile.record(player, won)
    local profile = Profile.get(player)
    if not profile then return end
    if won then
        profile.wins += 1
        profile.streak += 1
        profile.best = math.max(profile.best, profile.streak)
    else
        profile.losses += 1
        profile.streak = 0
    end
end

function Profile.solved(player)
    local profile = Profile.get(player)
    if profile then profile.solves += 1 end
end

local function save(player)
    local profile = profiles[player]
    if not store or not profile or not loaded[player] then return end
    pcall(function() store:SetAsync(tostring(player.UserId), profile) end)
end

Players.PlayerRemoving:Connect(function(player)
    save(player)
    profiles[player], loaded[player] = nil, nil
end)

game:BindToClose(function()
    for player in profiles do save(player) end
end)

return Profile
