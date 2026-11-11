local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Arena = require(script.Parent.Arena)
local Combat = require(script.Parent.Combat)
local Judge = require(script.Parent.Judge)
local Problems = require(script.Parent.Problems)

local maps, lobby = Arena.build()
local channel = Instance.new("RemoteEvent")
channel.Name = "MatchChannel"
channel.Parent = ReplicatedStorage

local queue, practice = {}, {}
local match, serial, mapIndex, problemIndex = nil, 0, 0, 0
local clock = function() return workspace:GetServerTimeNow() end

local function opponentOf(duel, fighter)
    return duel.fighters[3 - fighter.slot]
end

local function push(player)
    if player.Parent ~= Players then return end
    local duel = match
    local fighter = duel and duel.byPlayer[player]
    local state
    if fighter then
        local opponent = opponentOf(duel, fighter)
        local stage = duel.phase
        state = {
            phase = stage, round = duel.round, roundId = duel.id,
            deadline = duel.deadline, map = duel.map.model.Name,
            hp = fighter.hp, enemyHp = opponent.hp, opponent = opponent.player.DisplayName,
            wins = fighter.wins, enemyWins = opponent.wins,
            skill = fighter.skill, hit = fighter.hit,
            verdict = fighter.verdict, detail = fighter.detail,
            attempts = fighter.attempts, damage = fighter.damage,
            solved = fighter.solved ~= nil, enemySolved = opponent.solved ~= nil,
            problem = (stage == "Code" or stage == "Judging") and duel.problem or nil,
            first = duel.first, result = duel.result, firstTime = duel.firstTime,
        }
    elseif practice[player] then
        local session = practice[player]
        state = {
            phase = "Practice", roundId = session.id, problem = session.problem,
            verdict = session.verdict, detail = session.detail, attempts = session.attempts,
            solved = session.solved ~= nil,
        }
    else
        state = {phase = "Lobby", queued = queue[player] ~= nil}
    end
    channel:FireClient(player, state)
end

local function publish(duel)
    for _, fighter in duel.fighters do push(fighter.player) end
end

local function setPhase(duel, name, duration)
    duel.phase = name
    duel.deadline = clock() + duration
    publish(duel)
end

local function departed(fighter)
    return fighter.player.Parent ~= Players or fighter.player.Character ~= fighter.character
        or fighter.humanoid.Health <= 0 or not fighter.root.Parent
end

local function waitPhase(duel, done)
    while true do
        if departed(duel.fighters[1]) or departed(duel.fighters[2]) then return false end
        if clock() >= duel.deadline or (done and done()) then return true end
        task.wait(0.08)
    end
end

local function startRound(duel, round)
    serial += 1
    duel.id = serial
    duel.round = round
    problemIndex = problemIndex % #Problems + 1
    duel.problem = Problems[problemIndex]
    duel.first, duel.firstTime, duel.result = nil, nil, nil
    for _, fighter in duel.fighters do
        fighter.hp = Config.STARTING_HP
        fighter.skill, fighter.solved, fighter.pending = false, nil, nil
        fighter.verdict, fighter.detail, fighter.hit = nil, nil, nil
        fighter.runAt, fighter.attackAt, fighter.dashAt = 0, 0, 0
        fighter.blockAt, fighter.guardUntil, fighter.evadeUntil = 0, 0, 0
        fighter.root.Anchored = true
        Arena.place(duel.map, fighter.character, fighter.slot, true)
    end
    duel.started = clock()
    setPhase(duel, "Code", Config.CODE_SECONDS)
end

local function playRound(duel, round)
    local a, b = table.unpack(duel.fighters)
    startRound(duel, round)
    if not waitPhase(duel, function() return a.solved and b.solved end) then return false end
    if a.pending == "Submit" or b.pending == "Submit" then
        setPhase(duel, "Judging", Config.SETTLE_SECONDS)
        if not waitPhase(duel, function() return a.pending ~= "Submit" and b.pending ~= "Submit" end) then return false end
    end
    local first = a.solved and (not b.solved or a.solved <= b.solved) and a or b.solved and b
    if first then
        first.skill = true
        duel.first = first.player.DisplayName
        duel.firstTime = first.solved - duel.started
    end
    for _, fighter in duel.fighters do
        Arena.place(duel.map, fighter.character, fighter.slot, false)
        fighter.root.Anchored = false
    end
    setPhase(duel, "Combat", Config.COMBAT_SECONDS)
    if not waitPhase(duel, function() return a.hp == 0 or b.hp == 0 end) then return false end
    local winner = a.hp ~= b.hp and (a.hp > b.hp and a or b)
    if winner then winner.wins += 1 end
    duel.result = winner and winner.player.DisplayName .. " wins the round" or "Round drawn"
    setPhase(duel, "Round", Config.ROUND_SECONDS)
    return waitPhase(duel)
end

local function run(duel)
    local a, b = table.unpack(duel.fighters)
    for round = 1, Config.MAX_ROUNDS do
        if not playRound(duel, round) or a.wins == 2 or b.wins == 2 then break end
    end
    local aLeft, bLeft = departed(a), departed(b)
    local winner
    if aLeft ~= bLeft then
        winner = aLeft and b or a
    elseif not aLeft and a.wins ~= b.wins then
        winner = a.wins > b.wins and a or b
    end
    duel.result = winner and winner.player.DisplayName .. " wins the duel" or "Duel drawn"
    setPhase(duel, "Result", Config.RESULTS_SECONDS)
    task.wait(Config.RESULTS_SECONDS)
    match = nil
    for _, fighter in duel.fighters do
        if not departed(fighter) then
            fighter.root.Anchored = false
            fighter.character:PivotTo(lobby.CFrame + Vector3.new(0, 4, 0))
        end
        push(fighter.player)
    end
end

local function submit(player, session, problem, action, code, stillCurrent, onAccepted)
    local now = clock()
    if session.pending or now < session.runAt or type(code) ~= "string" or #code > 6000 or #code == 0 then return end
    if action == "Submit" and session.solved then return end
    session.pending = action
    session.runAt = now + 1.25
    session.verdict, session.detail = "Judging...", nil
    if action == "Submit" then session.attempts += 1 end
    push(player)
    task.spawn(function()
        local result = Judge.evaluate(problem.id, code, action == "Samples")
        if not stillCurrent() then return end
        session.pending = nil
        session.verdict = result.verdict
        session.detail = type(result.detail) == "string" and string.sub(result.detail, 1, 250) or nil
        if action == "Submit" and result.verdict == "Accepted" then
            session.solved = now
            if onAccepted then onAccepted() end
        end
        push(player)
    end)
end

local function newPractice(player, current)
    serial += 1
    local index = current and current.index % #Problems + 1 or 1
    practice[player] = {id = serial, index = index, problem = Problems[index], runAt = 0, attempts = 0}
    queue[player] = nil
    push(player)
end

channel.OnServerEvent:Connect(function(player, action, value, id)
    if type(action) ~= "string" then return end
    if action == "Sync" then push(player) return end
    local duel = match
    local fighter = duel and duel.byPlayer[player]
    local now = clock()
    if not fighter then
        local session = practice[player]
        if action == "Queue" then
            practice[player] = nil
            queue[player] = queue[player] or now
            push(player)
        elseif action == "Leave" then
            practice[player], queue[player] = nil, nil
            push(player)
        elseif action == "Practice" and (not session or not session.pending) then
            newPractice(player, session)
        elseif session and id == session.id and (action == "Samples" or action == "Submit") then
            submit(player, session, session.problem, action, value, function() return practice[player] == session end)
        end
        return
    end
    if action == "Queue" and duel.phase == "Result" then
        queue[player] = queue[player] or now
        return
    end
    if duel.id ~= id or now >= duel.deadline or departed(fighter) then return end
    if duel.phase == "Code" and (action == "Samples" or action == "Submit") then
        submit(player, fighter, duel.problem, action, value, function()
            return match == duel and duel.id == id and (duel.phase == "Code" or duel.phase == "Judging")
        end, function()
            if duel.phase == "Code" then
                duel.deadline = math.min(duel.deadline, clock() + Config.GRACE_SECONDS)
            end
            publish(duel)
        end)
    elseif duel.phase == "Combat" then
        local opponent = opponentOf(duel, fighter)
        if departed(opponent) then return end
        Combat.act(fighter, opponent, action, function()
            return match == duel and duel.id == id and duel.phase == "Combat"
                and clock() < duel.deadline and not departed(fighter) and not departed(opponent)
        end, function() publish(duel) end)
    end
end)

Players.PlayerRemoving:Connect(function(player)
    queue[player], practice[player] = nil, nil
end)

local function collect()
    local ordered = {}
    for player in queue do table.insert(ordered, player) end
    table.sort(ordered, function(a, b) return queue[a] < queue[b] end)
    local fighters = {}
    for _, player in ordered do
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if root and humanoid and humanoid.Health > 0 then
            table.insert(fighters, {player = player, slot = #fighters + 1, character = character,
                humanoid = humanoid, root = root, wins = 0, damage = 0, attempts = 0})
            if #fighters == 2 then break end
        end
    end
    return fighters
end

while true do
    local fighters = collect()
    if #fighters == 2 then
        local a, b = table.unpack(fighters)
        queue[a.player], queue[b.player] = nil, nil
        mapIndex = mapIndex % #maps + 1
        match = {fighters = fighters, byPlayer = {[a.player] = a, [b.player] = b}, map = maps[mapIndex]}
        run(match)
    end
    task.wait(0.25)
end
