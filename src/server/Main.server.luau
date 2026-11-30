local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Arena = require(script.Parent.Arena)
local Combat = require(script.Parent.Combat)
local Motion = require(script.Parent.Motion)
local Judge = require(script.Parent.Judge)
local Bot = require(script.Parent.Bot)
local Problems = require(script.Parent.Problems)
local Profile = require(script.Parent.Profile)
local Armory = require(script.Parent.Armory)
local Weapons = require(ReplicatedStorage.Shared.Weapons)

local maps, lobby = Arena.build()
local channel = Instance.new("RemoteEvent")
channel.Name = "MatchChannel"
channel.Parent = ReplicatedStorage

local queue, practice, botQueue = {}, {}, {}
local submit
local match, serial, mapIndex, problemIndex = nil, 0, 0, 0
local clock = function() return workspace:GetServerTimeNow() end

local function opponentOf(duel, fighter)
    return duel.fighters[3 - fighter.slot]
end

local function reward(fighter, kind, label)
    if not fighter.player then return end
    local gained = Profile.grant(fighter.player, kind, label)
    if gained then table.insert(fighter.rewards, gained) end
end

local function push(player)
    if not player or player.Parent ~= Players then return end
    local duel = match
    local fighter = duel and duel.byPlayer[player]
    local state
    if fighter then
        local opponent = opponentOf(duel, fighter)
        local stage = duel.phase
        state = {
            phase = stage, round = duel.round, roundId = duel.id,
            deadline = duel.deadline, map = duel.map.model.Name,
            hp = fighter.hp, enemyHp = opponent.hp, opponent = opponent.name,
            wins = fighter.wins, enemyWins = opponent.wins,
            skill = fighter.skill, hit = fighter.hit, spar = duel.spar,
            rematchQueued = queue[player] ~= nil or botQueue[player] ~= nil,
            verdict = fighter.verdict, detail = fighter.detail, runAt = fighter.runAt,
            attempts = fighter.attempts, damage = fighter.damage,
            solved = fighter.solved ~= nil, enemySolved = opponent.solved ~= nil,
            problem = (stage == "Code" or stage == "Judging") and duel.problem or nil,
            first = duel.first, result = duel.result, firstTime = duel.firstTime,
            opponentId = opponent.player and opponent.player.UserId or nil, botLevel = duel.difficulty,
            attackAt = fighter.attackAt, dashAt = fighter.dashAt, blockAt = fighter.blockAt,
            guardUntil = fighter.guardUntil, counterUntil = fighter.counterUntil,
            combo = fighter.combo, comboUntil = fighter.comboUntil,
            enemySkill = opponent.skill, maxCombo = fighter.maxCombo or 0, knockouts = fighter.knockouts or 0,
            rewards = stage == "Result" and fighter.rewards or nil,
            won = duel.winner == fighter, profile = Profile.summary(player),
            weapon = fighter.weapon, enemyWeapon = opponent.weapon, skillAt = fighter.skillAt or 0,
            solveTime = fighter.solveTime, enemySolveTime = opponent.solveTime,
        }
    elseif practice[player] then
        local session = practice[player]
        state = {
            phase = "Practice", roundId = session.id, problem = session.problem,
            verdict = session.verdict, detail = session.detail, attempts = session.attempts, runAt = session.runAt,
            solved = session.solved ~= nil, rewards = session.rewards, profile = Profile.summary(player),
        }
    else
        state = {phase = "Lobby", queued = queue[player] ~= nil, botQueued = botQueue[player] ~= nil,
            profile = Profile.summary(player), online = #Players:GetPlayers()}
    end
    channel:FireClient(player, state)
end

Profile.loaded.Event:Connect(push)

local function publish(duel)
    for _, fighter in duel.fighters do push(fighter.player) end
end

local function setPhase(duel, name, duration)
    duel.phase = name
    duel.deadline = clock() + duration
    publish(duel)
end

local function departed(fighter)
    return fighter.quit or (fighter.player and (fighter.player.Parent ~= Players or fighter.player.Character ~= fighter.character))
        or fighter.humanoid.Health <= 0 or not fighter.root.Parent
end

local function waitPhase(duel, done)
    while true do
        if departed(duel.fighters[1]) or departed(duel.fighters[2]) then return false end
        if clock() >= duel.deadline or (done and done()) then return true end
        task.wait(0.08)
    end
end

-- Puts a fighter back on its feet: clears knockdown physics so a knocked-out bot stands up next round.
local function stand(fighter)
    local humanoid = fighter.humanoid
    humanoid.PlatformStand = false
    humanoid.Sit = false
    fighter.root.AssemblyLinearVelocity = Vector3.zero
    fighter.root.AssemblyAngularVelocity = Vector3.zero
    if not fighter.player then
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
end

local function startRound(duel, round)
    serial += 1
    duel.id = serial
    duel.round = round
    if not duel.spar then
        problemIndex = problemIndex % #Problems + 1
        duel.problem = Problems[problemIndex]
    end
    duel.first, duel.firstTime, duel.result = nil, nil, nil
    for _, fighter in duel.fighters do
        Motion.reset(fighter.character)
        fighter.leftStrike = false
        fighter.hp = Config.STARTING_HP
        fighter.skill, fighter.solved, fighter.pending = false, nil, nil
        fighter.verdict, fighter.detail, fighter.hit = nil, nil, nil
        fighter.runAt, fighter.attackAt, fighter.dashAt = 0, 0, 0
        fighter.blockAt, fighter.guardUntil, fighter.evadeUntil = 0, 0, 0
        fighter.parryUntil, fighter.counterUntil, fighter.comboUntil, fighter.combo = 0, 0, 0, 0
        fighter.root.Anchored = true
        fighter.quit = false
        fighter.windupUntil = 0
        fighter.nextThink = 0
        fighter.skillAt, fighter.solveTime = 0, nil
        Armory.unequip(fighter)
        fighter.weapon = "Fists"
        Arena.place(duel.map, fighter.character, fighter.slot, not duel.spar)
        stand(fighter)
    end
    if duel.spar then return end
    duel.started = clock()
    setPhase(duel, "Code", Config.CODE_SECONDS)
    local bot = duel.fighters[2]
    if not bot.player then
        local roundId = duel.id
        local delay, code = Bot.plan(bot, duel.problem)
        task.delay(delay, function()
            if match ~= duel or duel.id ~= roundId or duel.phase ~= "Code" or clock() >= duel.deadline then return end
            submit(nil, bot, duel.problem, "Submit", code, function()
                return match == duel and duel.id == roundId and (duel.phase == "Code" or duel.phase == "Judging")
            end, function()
                if duel.phase == "Code" then duel.deadline = math.min(duel.deadline, clock() + Config.GRACE_SECONDS) end
                publish(duel)
            end)
        end)
    end
end

local function playRound(duel, round)
    local a, b = table.unpack(duel.fighters)
    startRound(duel, round)
    if not duel.spar and not waitPhase(duel, function() return a.solved and b.solved end) then return false end
    if a.pending == "Submit" or b.pending == "Submit" then
        setPhase(duel, "Judging", Config.SETTLE_SECONDS)
        if not waitPhase(duel, function() return a.pending ~= "Submit" and b.pending ~= "Submit" end) then return false end
    end
    local first = a.solved and (not b.solved or a.solved <= b.solved) and a or b.solved and b
    if duel.spar then
        a.skill, b.skill = true, true
    elseif first then
        first.skill = true
        duel.first = first.name
        duel.firstTime = first.solved - duel.started
    end
    if first and not duel.spar then reward(first, "firstAccepted", "First Accepted") end
    for _, fighter in duel.fighters do
        local weapon
        if duel.spar then
            weapon = Weapons.order[math.random(2, #Weapons.order)]
        else
            fighter.solveTime = fighter.solved and fighter.solved - duel.started or nil
            weapon = Weapons.forSolveTime(fighter.solveTime)
        end
        Arena.place(duel.map, fighter.character, fighter.slot, false)
        Motion.reset(fighter.character)
        stand(fighter)
        Armory.equip(fighter, weapon)
    end
    setPhase(duel, "Ready", Config.READY_SECONDS)
    if not waitPhase(duel) then return false end
    for _, fighter in duel.fighters do
        stand(fighter)
        -- Weapon skills charge for a moment so nobody gets bursted at the bell.
        fighter.skillAt = clock() + 3
        fighter.ultimateAt = clock() + 4
        fighter.root.Anchored = false
        if not fighter.player then pcall(function() fighter.root:SetNetworkOwner(nil) end) end
    end
    setPhase(duel, "Combat", duel.spar and 30 or Config.COMBAT_SECONDS)
    local roundId = duel.id
    local function combatActive()
        return match == duel and duel.id == roundId and duel.phase == "Combat"
            and clock() < duel.deadline and not departed(a) and not departed(b)
    end
    if not waitPhase(duel, function()
        if a.hp == 0 or b.hp == 0 then return true end
        if not b.player then
            local action = Bot.think(b, a, clock())
            if action then Combat.act(b, a, action, combatActive, function() publish(duel) end) end
        end
        return false
    end) then return false end
    local winner = a.hp ~= b.hp and (a.hp > b.hp and a or b)
    if winner then
        winner.wins += 1
        reward(winner, "roundWin", "Round " .. round .. " won")
        if (winner == a and b or a).hp == 0 then reward(winner, "knockout", "Knockout") end
    end
    duel.result = winner and winner.name .. " wins the round" or "Round drawn"
    if duel.spar or a.wins == 2 or b.wins == 2 or round == Config.MAX_ROUNDS then return true end
    setPhase(duel, "Round", Config.ROUND_SECONDS)
    return waitPhase(duel)
end

local function run(duel)
    local a, b = table.unpack(duel.fighters)
    for round = 1, duel.spar and 1 or Config.MAX_ROUNDS do
        if not playRound(duel, round) or a.wins == 2 or b.wins == 2 then break end
    end
    local aLeft, bLeft = departed(a), departed(b)
    local winner
    if aLeft ~= bLeft then
        winner = aLeft and b or a
    elseif not aLeft and a.wins ~= b.wins then
        winner = a.wins > b.wins and a or b
    end
    duel.result = winner and winner.name .. " wins the duel" or "Duel drawn"
    duel.winner = winner or nil
    for _, fighter in duel.fighters do
        if fighter.player then
            if winner == fighter then
                reward(fighter, "duelWin", "Duel victory")
                Profile.record(fighter.player, true)
            else
                reward(fighter, "duelLoss", winner and "Good fight" or "Draw")
                if winner then Profile.record(fighter.player, false) end
            end
        end
    end
    setPhase(duel, "Result", Config.RESULTS_SECONDS)
    while clock() < duel.deadline do
        if (a.leftResult or a.player.Parent ~= Players or queue[a.player] or botQueue[a.player])
            and (not b.player or b.leftResult or b.player.Parent ~= Players or queue[b.player]) then break end
        task.wait(0.12)
    end
    match = nil
    for _, fighter in duel.fighters do
        Armory.unequip(fighter)
        if not fighter.player then
            fighter.character:Destroy()
        elseif not fighter.leftResult and fighter.player.Parent == Players
            and fighter.player.Character == fighter.character and fighter.root.Parent then
            Motion.reset(fighter.character)
            fighter.root.Anchored = false
            fighter.character:PivotTo(lobby.CFrame + Vector3.new(0, 4, 0))
        end
        push(fighter.player)
    end
end

submit = function(player, session, problem, action, code, stillCurrent, onAccepted)
    local now = clock()
    if session.pending or now < session.runAt or type(code) ~= "string" then return end
    if #code > 6000 or not string.find(code, "%S") then
        session.verdict = #code > 6000 and "Code too long" or "Enter some code"
        session.detail = nil
        push(player)
        return
    end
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
    queue[player], botQueue[player] = nil, nil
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
            practice[player], botQueue[player] = nil, nil
            queue[player] = queue[player] or now
            push(player)
        elseif action == "Leave" then
            practice[player], queue[player], botQueue[player] = nil, nil, nil
            push(player)
        elseif action == "Bot" and (value == "Rookie" or value == "Rival" or value == "Expert") then
            practice[player], queue[player] = nil, nil
            botQueue[player] = value
            push(player)
        elseif action == "Spar" then
            practice[player], queue[player] = nil, nil
            botQueue[player] = "Spar"
            push(player)
        elseif action == "Practice" and (not session or not session.pending) then
            newPractice(player, session)
        elseif session and id == session.id and (action == "Samples" or action == "Submit") then
            submit(player, session, session.problem, action, value, function() return practice[player] == session end, function()
                Profile.solved(player)
                local gained = Profile.grant(player, "practiceSolve", session.problem.name .. " solved")
                session.rewards = gained and {gained} or nil
            end)
        end
        return
    end
    if action == "Leave" and id == duel.id then
        queue[player], botQueue[player] = nil, nil
        if duel.phase == "Result" then
            fighter.leftResult = true
            duel.byPlayer[player] = nil
            Armory.unequip(fighter)
            if player.Character == fighter.character and fighter.root.Parent then
                Motion.reset(fighter.character)
                fighter.root.Anchored = false
                fighter.character:PivotTo(lobby.CFrame + Vector3.new(0, 4, 0))
            end
            push(player)
        else
            fighter.quit = true
        end
        return
    end
    if action == "Queue" and duel.phase == "Result" and id == duel.id then
        local rival = opponentOf(duel, fighter)
        if rival.player then queue[player] = queue[player] or now else botQueue[player] = duel.difficulty end
        push(player)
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
            Profile.solved(player)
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
    queue[player], practice[player], botQueue[player] = nil, nil, nil
end)

local function playerFighter(player, slot)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if root and humanoid and humanoid.Health > 0 then
        return {player = player, name = player.DisplayName, slot = slot, character = character,
            humanoid = humanoid, root = root, wins = 0, damage = 0, attempts = 0, rewards = {}}
    end
end

local function collect()
    local ordered = {}
    for player in queue do table.insert(ordered, player) end
    table.sort(ordered, function(a, b) return queue[a] < queue[b] end)
    local fighters = {}
    for _, player in ordered do
        local fighter = playerFighter(player, #fighters + 1)
        if fighter then
            table.insert(fighters, fighter)
            if #fighters == 2 then return fighters end
        end
    end
    for player, difficulty in botQueue do
        local fighter = playerFighter(player, 1)
        if fighter then
            local bot = Bot.create(fighter.character, difficulty == "Spar" and "Rookie" or difficulty)
            botQueue[player] = nil
            if bot then return {fighter, bot}, difficulty end
        end
    end
    return fighters
end

-- One failed match must never stop matchmaking: log it, clean up, and send everyone home.
local function recover(fighters, problem)
    warn("Match crashed: " .. tostring(problem))
    match = nil
    for _, fighter in fighters or {} do
        pcall(Armory.unequip, fighter)
        if not fighter.player then
            if fighter.character then fighter.character:Destroy() end
        elseif fighter.player.Parent == Players then
            pcall(function()
                Motion.reset(fighter.character)
                fighter.root.Anchored = false
                fighter.character:PivotTo(lobby.CFrame + Vector3.new(0, 4, 0))
            end)
            push(fighter.player)
        end
    end
end

while true do
    local fighters
    local ok, problem = pcall(function()
        local difficulty
        fighters, difficulty = collect()
        if #fighters == 2 then
            local a, b = table.unpack(fighters)
            queue[a.player] = nil
            if b.player then queue[b.player] = nil end
            mapIndex = mapIndex % #maps + 1
            local byPlayer = {[a.player] = a}
            if b.player then byPlayer[b.player] = b end
            match = {fighters = fighters, byPlayer = byPlayer, map = maps[mapIndex], difficulty = difficulty, spar = difficulty == "Spar"}
            run(match)
        end
    end)
    if not ok then recover(fighters, problem) end
    task.wait(0.25)
end
