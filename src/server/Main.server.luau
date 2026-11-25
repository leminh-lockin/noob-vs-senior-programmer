local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(script.Parent.Arena)
local Combat = require(script.Parent.Combat)
local Quiz = require(script.Parent.Quiz)
local Config = require(ReplicatedStorage.Shared.GameConfig)

local maps, lobbySpawn = Arena.build()
local nextMap = 1
local channel = Instance.new("RemoteEvent")
channel.Name = "MatchChannel"
channel.Parent = ReplicatedStorage

local match = nil
local nextRoundId = 0
local function clock()
    return workspace:GetServerTimeNow()
end

local function other(gameMatch, fighter)
    return gameMatch.fighters[fighter.slot == 1 and 2 or 1]
end

local function snapshot(player)
    local gameMatch = match
    local fighter = gameMatch and gameMatch.byPlayer[player]
    if not fighter then
        channel:FireClient(player, {phase = "Lobby"})
        return
    end
    local opponent = other(gameMatch, fighter)
    channel:FireClient(player, {
        phase = gameMatch.phase,
        map = gameMatch.map.model.Name,
        round = gameMatch.round,
        roundId = gameMatch.roundId,
        deadline = gameMatch.deadline,
        hp = math.ceil(fighter.humanoid.Health),
        enemyHp = math.ceil(opponent.humanoid.Health),
        opponent = opponent.player.DisplayName,
        question = fighter.prompt,
        answered = fighter.answered,
        feedback = fighter.feedback,
        skill = fighter.skill and Config.SKILLS[fighter.skill].name,
        hit = fighter.hit,
        result = gameMatch.result,
    })
end

local function broadcast(gameMatch)
    for _, fighter in gameMatch.fighters do
        if fighter.player.Parent == Players then
            snapshot(fighter.player)
        end
    end
end

local function phase(gameMatch, name, seconds)
    gameMatch.phase = name
    gameMatch.deadline = clock() + seconds
    broadcast(gameMatch)
end

local function defeated(fighter)
    return fighter.left or fighter.player.Parent ~= Players
        or fighter.player.Character ~= fighter.character or fighter.humanoid.Health <= 0
end

local function bothSelected(gameMatch)
    return gameMatch.fighters[1].question ~= nil and gameMatch.fighters[2].question ~= nil
end

local function bothAnswered(gameMatch)
    return gameMatch.fighters[1].answered and gameMatch.fighters[2].answered
end

local function waitPhase(gameMatch, done)
    while clock() < gameMatch.deadline do
        if defeated(gameMatch.fighters[1]) or defeated(gameMatch.fighters[2]) then
            return false
        end
        if done and done(gameMatch) then
            break
        end
        task.wait(0.1)
    end
    return not defeated(gameMatch.fighters[1]) and not defeated(gameMatch.fighters[2])
end

local function runRound(gameMatch, round)
    nextRoundId += 1
    gameMatch.roundId = nextRoundId
    gameMatch.round = round
    for _, fighter in gameMatch.fighters do
        fighter.question = nil
        fighter.prompt = nil
        fighter.answered = false
        fighter.feedback = nil
        fighter.skill = nil
        fighter.hit = nil
        fighter.nextAttack = 0
        fighter.root.Anchored = true
        Arena.place(gameMatch.map, fighter.character, fighter.slot)
    end

    phase(gameMatch, "Choose", Config.CHOOSE_SECONDS)
    if not waitPhase(gameMatch, bothSelected) then
        return false
    end
    for _, fighter in gameMatch.fighters do
        if not fighter.question then
            Quiz.choose(fighter, "Easy")
        end
    end
    phase(gameMatch, "Quiz", Config.QUIZ_SECONDS)
    if not waitPhase(gameMatch, bothAnswered) then
        return false
    end

    for _, fighter in gameMatch.fighters do
        fighter.root.Anchored = false
    end
    phase(gameMatch, "Combat", Config.COMBAT_SECONDS)
    return waitPhase(gameMatch)
end

local function result(gameMatch)
    local first, second = table.unpack(gameMatch.fighters)
    local firstOut, secondOut = defeated(first), defeated(second)
    if firstOut and secondOut then
        return "Draw"
    elseif firstOut then
        return second.player.DisplayName .. " wins"
    elseif secondOut then
        return first.player.DisplayName .. " wins"
    elseif first.humanoid.Health == second.humanoid.Health then
        return "Draw"
    end
    local winner = first.humanoid.Health > second.humanoid.Health and first or second
    return winner.player.DisplayName .. " wins"
end

local function runMatch(gameMatch)
    for _, fighter in gameMatch.fighters do
        fighter.humanoid.MaxHealth = Config.STARTING_HP
        fighter.humanoid.Health = Config.STARTING_HP
    end
    for round = 1, Config.MAX_ROUNDS do
        if not runRound(gameMatch, round) then
            break
        end
    end
    gameMatch.result = result(gameMatch)
    phase(gameMatch, "Result", Config.RESULT_SECONDS)
    task.wait(Config.RESULT_SECONDS)
    match = nil
    for _, fighter in gameMatch.fighters do
        if not defeated(fighter) then
            fighter.root.Anchored = false
            fighter.character:PivotTo(lobbySpawn.CFrame + Vector3.new(0, 4, 0))
        end
    end
    for _, player in Players:GetPlayers() do
        snapshot(player)
    end
end

local function collectFighters()
    local fighters = {}
    for _, player in Players:GetPlayers() do
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if root and humanoid and humanoid.Health > 0 then
            table.insert(fighters, {
                player = player,
                character = character,
                humanoid = humanoid,
                root = root,
                slot = #fighters + 1,
                usedQuestions = {},
            })
            if #fighters == 2 then
                break
            end
        end
    end
    return fighters
end

Players.PlayerRemoving:Connect(function(player)
    local fighter = match and match.byPlayer[player]
    if fighter then
        fighter.left = true
    end
end)

channel.OnServerEvent:Connect(function(player, action, value, roundId)
    if action == "Sync" then
        snapshot(player)
        return
    end

    local gameMatch = match
    local fighter = gameMatch and gameMatch.byPlayer[player]
    local now = clock()
    -- The deadline and round ID reject delayed clicks from a previous phase or match.
    if not fighter or defeated(fighter) or roundId ~= gameMatch.roundId or now >= gameMatch.deadline then
        return
    end

    if gameMatch.phase == "Choose" and action == "Choose" and Quiz.choose(fighter, value) then
        snapshot(player)
    elseif gameMatch.phase == "Quiz" and action == "Answer" and Quiz.answer(fighter, value) then
        snapshot(player)
    elseif gameMatch.phase == "Combat" and (action == "Basic" or action == "Special") then
        local opponent = other(gameMatch, fighter)
        if not defeated(opponent) then
            local hit = Combat.attack(fighter, opponent, action, now)
            if hit then
                fighter.hit = hit
                broadcast(gameMatch)
            end
        end
    end
end)

while true do
    local fighters = collectFighters()
    if #fighters == 2 then
        match = {
            fighters = fighters,
            map = maps[nextMap],
            byPlayer = {[fighters[1].player] = fighters[1], [fighters[2].player] = fighters[2]},
        }
        nextMap = nextMap % #maps + 1
        runMatch(match)
    end
    task.wait(0.5)
end
