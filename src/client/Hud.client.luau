local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")

local player = Players.LocalPlayer
local StarterGui = game:GetService("StarterGui")
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
local Editor = require(script.Parent:WaitForChild("Editor"))
local Skin = require(script.Parent:WaitForChild("CabinetSkin"))
local channel = ReplicatedStorage:WaitForChild("MatchChannel")
local state = {phase = "Lobby"}
local palette = {
    black = Color3.fromRGB(37, 26, 21), panel = Color3.fromRGB(60, 41, 33),
    tile = Color3.fromRGB(78, 50, 35), ink = Color3.fromRGB(247, 229, 189),
    mute = Color3.fromRGB(209, 173, 126), amber = Color3.fromRGB(245, 166, 35),
    oxide = Color3.fromRGB(220, 83, 58), gold = Color3.fromRGB(249, 193, 104),
}
local function new(class, parent, fields)
    local instance = Instance.new(class)
    for key, value in fields do instance[key] = value end
    instance.Parent = parent
    return instance
end
local clickAudio
local function square(parent, name, pos, size, color)
    local image = new("ImageLabel", parent, {Name = name, Position = pos, Size = size,
        BackgroundTransparency = 1, BorderSizePixel = 0})
    if name ~= "ImpactFlash" then
        Skin.apply(image, name == "Health" and "primary" or "panel")
        if name == "Health" then image.ImageColor3 = color end
    else
        image.BackgroundColor3 = color
    end
    return image
end
local function round(object, radius)
    new("UICorner", object, {CornerRadius = UDim.new(0, radius)})
end
local function outlined(object, color, transparency)
    new("UIStroke", object, {Color = color, Transparency = transparency, Thickness = 1})
end
local function label(parent, name, words, pos, size, fontSize, color, align)
    return new("TextLabel", parent, {
        Name = name, Text = words, Position = pos, Size = size, BackgroundTransparency = 1,
        FontFace = Font.fromEnum(Enum.Font.Roboto), TextSize = fontSize, TextColor3 = color,
        TextStrokeColor3 = Color3.fromRGB(18, 8, 4), TextStrokeTransparency = 0.55,
        TextXAlignment = align or Enum.TextXAlignment.Left, TextWrapped = true,
    })
end
local function button(parent, name, words, pos, size, accent)
    local plate = new("ImageLabel", parent, {
        Name = name .. "Plate", Position = pos, Size = size, BackgroundTransparency = 1, BorderSizePixel = 0,
    })
    Skin.apply(plate, accent and "primary" or "button")
    local result = new("TextButton", parent, {
        Name = name, Text = words, Position = pos, Size = size, BackgroundTransparency = 1, AutoButtonColor = false,
        BorderSizePixel = 0, TextColor3 = accent and palette.black or palette.ink,
        FontFace = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Bold), TextSize = 14, TextWrapped = true,
        TextStrokeColor3 = palette.black, TextStrokeTransparency = accent and 1 or 0.68,
    })
    new("UISizeConstraint", plate, {MinSize = Vector2.new(44, 44)})
    new("UISizeConstraint", result, {MinSize = Vector2.new(44, 44)})
    Skin.decorateButton(result, plate, clickAudio)
    return result
end
local function send(action, value)
    channel:FireServer(action, value, state.roundId)
end

local gui = new("ScreenGui", player:WaitForChild("PlayerGui"), {
    Name = "DuelHud", ResetOnSpawn = false, DisplayOrder = 4,
})
clickAudio = new("Sound", gui, {SoundId = "rbxasset://sounds/volume_slider.ogg", Volume = 0.18})
local shell = square(gui, "Shell", UDim2.fromScale(0.5, 0.51), UDim2.fromScale(0.92, 0.9), palette.black)
shell.AnchorPoint = Vector2.new(0.5, 0.5)
round(shell, 18)
outlined(shell, palette.amber, 0.66)
new("UISizeConstraint", shell, {MaxSize = Vector2.new(1180, 700)})
local banner = square(shell, "Banner", UDim2.fromOffset(16, 15), UDim2.new(1, -32, 0, 53), palette.panel)
round(banner, 10)
local signature = label(banner, "Title", "NOOB VS SENIOR PROGRAMMER", UDim2.fromOffset(15, 0), UDim2.new(0.59, -10, 1, 0), 15, palette.amber)
signature.Font = Enum.Font.Bangers
local status = label(banner, "Status", "", UDim2.new(0.59, 0, 0, 0), UDim2.new(0.41, -15, 1, 0), 14, palette.mute, Enum.TextXAlignment.Right)

local lobby = square(shell, "Lobby", UDim2.fromOffset(16, 82), UDim2.new(1, -32, 1, -98), palette.panel)
round(lobby, 14)

local hero = new("ImageLabel", lobby, {
    Name = "TerminalArt", Position = UDim2.fromScale(0.60, 0.06), Size = UDim2.fromScale(0.34, 0.55),
    BackgroundTransparency = 1,
})
Skin.apply(hero, "hero")
local title = label(lobby, "Headline", "CODE DUEL\nARENA", UDim2.fromScale(0.07, 0.1), UDim2.fromScale(0.86, 0.37), 44, palette.ink)
title.Font = Enum.Font.Bangers
local intro = label(lobby, "Intro", "Jump into a quick fight, or race for Accepted to earn Overclock in a full duel.",
    UDim2.fromScale(0.07, 0.48), UDim2.fromScale(0.81, 0.15), 17, palette.mute)
local spar = button(lobby, "Spar", "QUICK SPAR", UDim2.fromScale(0.07, 0.65), UDim2.fromScale(0.28, 0.14), palette.amber)
spar.Activated:Connect(function() send(state.botQueued and "Leave" or "Spar") end)
local queueButton = button(lobby, "Queue", "PVP DUEL", UDim2.fromScale(0.36, 0.65), UDim2.fromScale(0.27, 0.14))
local practiceButton = button(lobby, "Practice", "SOLO PRACTICE", UDim2.fromScale(0.64, 0.65), UDim2.fromScale(0.27, 0.14))
queueButton.Activated:Connect(function() send(state.queued and "Leave" or "Queue") end)
practiceButton.Activated:Connect(function() send("Practice") end)
for index, difficulty in {"Rookie", "Rival", "Expert"} do
    local control = button(lobby, "Bot" .. difficulty, string.upper(difficulty) .. " BOT",
        UDim2.fromScale(0.07 + (index - 1) * 0.29, 0.82), UDim2.fromScale(0.26, 0.13))
    control.Activated:Connect(function() send("Bot", difficulty) end)
end

local layout = square(shell, "Coding", UDim2.fromOffset(16, 82), UDim2.new(1, -32, 1, -98), palette.black)
local statement = new("ScrollingFrame", layout, {Name = "Problem", Position = UDim2.fromScale(0, 0),
    Size = UDim2.new(0.38, -6, 1, -57), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollBarThickness = 4, BackgroundTransparency = 1, BorderSizePixel = 0})
round(statement, 10)
new("UIPadding", statement, {PaddingLeft = UDim.new(0, 13), PaddingRight = UDim.new(0, 13), PaddingTop = UDim.new(0, 10)})
new("UIListLayout", statement, {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder})
local fields = {}
for index, name in {"ProblemTitle", "Statement", "Input", "Output", "Sample"} do
    local node = label(statement, name, "", UDim2.new(), UDim2.new(1, 0, 0, 18), index == 1 and 21 or 15, index == 1 and palette.amber or palette.ink)
    node.LayoutOrder = index
    node.AutomaticSize = Enum.AutomaticSize.Y
    fields[index] = node
end

local workspacePanel = square(layout, "EditorPanel", UDim2.fromScale(0.38, 0), UDim2.new(0.62, 0, 1, -57), palette.panel)
round(workspacePanel, 10)
workspacePanel.ImageColor3 = Color3.fromRGB(138, 151, 164)
label(workspacePanel, "File", "solution.py", UDim2.fromOffset(12, 1), UDim2.new(1, -24, 0, 29), 13, palette.gold)
local scrolling = new("ScrollingFrame", workspacePanel, {
    Name = "Source", Position = UDim2.fromOffset(5, 30), Size = UDim2.new(1, -10, 1, -35),
    CanvasSize = UDim2.new(), ScrollBarThickness = 5, BackgroundTransparency = 1, BorderSizePixel = 0,
})
local lineNumbers = label(scrolling, "Lines", "", UDim2.fromOffset(4, 7), UDim2.fromOffset(34, 30), 15, palette.mute, Enum.TextXAlignment.Right)
lineNumbers.FontFace = Font.new("rbxasset://fonts/families/RobotoMono.json")
lineNumbers.TextYAlignment = Enum.TextYAlignment.Top
lineNumbers.TextSize = 17
local markup = label(scrolling, "Highlight", "", UDim2.fromOffset(46, 7), UDim2.fromOffset(400, 30), 15, palette.ink)
markup.RichText, markup.TextWrapped, markup.FontFace = true, false, Font.new("rbxasset://fonts/families/RobotoMono.json")
markup.TextYAlignment = Enum.TextYAlignment.Top
markup.TextSize = 17
local source = new("TextBox", scrolling, {
    Name = "Code", Position = markup.Position, Size = markup.Size, Text = "",
    MultiLine = true, ClearTextOnFocus = false, BackgroundTransparency = 1, TextTransparency = 1,
    FontFace = Font.new("rbxasset://fonts/families/RobotoMono.json"), TextColor3 = palette.ink, TextSize = 17,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = false, ZIndex = 2,
})
local changedByEditor = false
local previous = ""
local function updateSource()
    if changedByEditor then return end
    local text = source.Text
    if #text > 6000 then
        text = text:sub(1, 6000)
        changedByEditor = true
        source.Text = text
        changedByEditor = false
    end
    local cursor = source.CursorPosition
    if source:IsFocused() and cursor > 1 and #text == #previous + 1 and text:sub(cursor - 1, cursor - 1) == "\n" then
        local line = text:sub(1, cursor - 2):match("[^\n]*$") or ""
        local indent = line:match("^%s*") or ""
        if line:match(":%s*$") then indent ..= "    " end
        if #indent > 0 then
            text = text:sub(1, cursor - 1) .. indent .. text:sub(cursor)
            changedByEditor = true
            source.Text = text
            source.CursorPosition = cursor + #indent
            changedByEditor = false
        end
    end
    previous = text
    markup.Text = Editor.highlight(text)
    local lines, widest = {}, 0
    for index, line in text:split("\n") do
        lines[index] = tostring(index)
        widest = math.max(widest, #line)
    end
    local height = math.max(scrolling.AbsoluteSize.Y - 12, #lines * 20 + 16)
    local width = math.max(scrolling.AbsoluteSize.X - 60, widest * 11 + 12)
    markup.Size = UDim2.fromOffset(width, height)
    source.Size = markup.Size
    lineNumbers.Size = UDim2.fromOffset(34, height)
    lineNumbers.Text = table.concat(lines, "\n")
    scrolling.CanvasSize = UDim2.fromOffset(width + 57, height + 12)
end
source:GetPropertyChangedSignal("Text"):Connect(updateSource)
scrolling:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSource)

local controls = square(layout, "Controls", UDim2.new(0, 0, 1, -46), UDim2.new(1, 0, 0, 46), palette.black)
local verdict = label(controls, "Verdict", "", UDim2.fromScale(0, 0), UDim2.new(0.38, -8, 1, 0), 14, palette.mute)
local samples = button(controls, "Samples", "RUN SAMPLES", UDim2.fromScale(0.39, 0), UDim2.new(0.18, -3, 1, 0))
local submit = button(controls, "Submit", "SUBMIT", UDim2.fromScale(0.58, 0), UDim2.new(0.17, -3, 1, 0), palette.amber)
local toggle = button(controls, "Toggle", "PROBLEM", UDim2.fromScale(0.76, 0), UDim2.new(0.11, -3, 1, 0))
local leave = button(controls, "Leave", "EXIT", UDim2.fromScale(0.88, 0), UDim2.fromScale(0.12, 1))
local compact, showProblem = false, false
local function resize()
    compact = shell.AbsoluteSize.X < 760
    statement.Visible = not compact or showProblem
    workspacePanel.Visible = not compact or not showProblem
    statement.Size = UDim2.new(compact and 1 or 0.38, compact and 0 or -6, 1, -57)
    workspacePanel.Position = UDim2.fromScale(compact and 0 or 0.38, 0)
    workspacePanel.Size = UDim2.new(compact and 1 or 0.62, 0, 1, -57)
    if compact then
        controls.Position = UDim2.new(0, 0, 1, -68)
        controls.Size = UDim2.new(1, 0, 0, 68)
        for index, button in {samples, submit, toggle, leave} do
            button.Position = UDim2.new((index - 1) * 0.25, 2, 0, 24)
            button.Size = UDim2.new(0.25, -4, 0, 44)
            button.TextSize = 12
        end
        verdict.Size = UDim2.new(1, -10, 0, 22)
        statement.Size -= UDim2.fromOffset(0, 20)
        workspacePanel.Size -= UDim2.fromOffset(0, 20)
    else
        controls.Position = UDim2.new(0, 0, 1, -46)
        controls.Size = UDim2.new(1, 0, 0, 46)
        local positions = {0.39, 0.58, 0.76, 0.88}
        local widths = {0.18, 0.17, 0.11, 0.12}
        for index, button in {samples, submit, toggle, leave} do
            button.Position = UDim2.fromScale(positions[index], 0)
            button.Size = UDim2.new(widths[index], -3, 1, 0)
            button.TextSize = 14
        end
        verdict.Size = UDim2.new(0.38, -8, 1, 0)
    end
    toggle.Visible = compact
    toggle.Text = showProblem and "CODE" or "PROBLEM"
    hero.Visible = not compact
    title.Size = UDim2.fromScale(compact and 0.86 or 0.55, 0.37)
    intro.Size = UDim2.fromScale(compact and 0.81 or 0.49, 0.15)
    title.TextSize = compact and 31 or 49
    intro.TextSize = compact and 14 or 17
end
shell:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
toggle.Activated:Connect(function() showProblem = not showProblem resize() end)
samples.Activated:Connect(function() send("Samples", source.Text) end)
submit.Activated:Connect(function()
    if state.phase == "Practice" and state.solved then send("Practice") else send("Submit", source.Text) end
end)
leave.Activated:Connect(function() send("Leave") end)

local fight = square(gui, "FightHud", UDim2.fromScale(0.5, 0.055), UDim2.new(0.9, 0, 0, 101), palette.black)
fight.AnchorPoint = Vector2.new(0.5, 0)
round(fight, 12)
outlined(fight, palette.amber, 0.55)
new("UISizeConstraint", fight, {MaxSize = Vector2.new(760, 101)})
local headline = label(fight, "Match", "", UDim2.fromOffset(12, 5), UDim2.new(1, -24, 0, 29), 16, palette.ink, Enum.TextXAlignment.Center)
local function meter(name, x, color)
    local track = square(fight, name, UDim2.new(x, 0, 0, 57), UDim2.new(0.4, 0, 0, 13), palette.tile)
    track.ScaleType = Enum.ScaleType.Stretch
    round(track, 6)
    local fill = square(track, "Health", UDim2.new(), UDim2.fromScale(1, 1), color)
    fill.ScaleType = Enum.ScaleType.Stretch
    local text = label(fight, name .. "Label", "", UDim2.new(x, 0, 0, 34), UDim2.new(0.4, 0, 0, 20), 13, color)
    return fill, text
end
local myBar, myHp = meter("Player", 0.035, palette.amber)
local enemyBar, enemyHp = meter("Rival", 0.565, palette.oxide)
local event = label(fight, "Event", "", UDim2.fromOffset(8, 70), UDim2.new(1, -16, 0, 26), 13, palette.gold, Enum.TextXAlignment.Center)

local actions = square(gui, "Actions", UDim2.fromScale(0.5, 0.965), UDim2.new(0.93, 0, 0, 64), palette.black)
actions.AnchorPoint = Vector2.new(0.5, 1)
round(actions, 12)
new("UISizeConstraint", actions, {MaxSize = Vector2.new(770, 64)})
local special
for index, action in {"Light", "Heavy", "Dash", "Block", "Special"} do
    local texts = {Light = "STRIKE [F]", Heavy = "HEAVY [R]", Dash = "DASH [E]", Block = "BLOCK [G]", Special = "OVERCLOCK [Q]"}
    local control = button(actions, action, texts[action], UDim2.new((index - 1) / 5, 4, 0, 6), UDim2.new(0.2, -8, 0, 52), action == "Special" and palette.gold or nil)
    control.Activated:Connect(function() send(action) end)
    if action == "Special" then special = control end
end
local keys = {F = "Light", R = "Heavy", E = "Dash", G = "Block", Q = "Special"}
Input.InputBegan:Connect(function(input, processed)
    local action = keys[input.KeyCode.Name]
    if not processed and action and state.phase == "Combat" then send(action) end
end)

local outcome = square(gui, "Outcome", UDim2.fromScale(0.5, 0.95), UDim2.new(0.87, 0, 0, 207), palette.panel)
outcome.AnchorPoint = Vector2.new(0.5, 1)
round(outcome, 14)
outlined(outcome, palette.gold, 0.45)
new("UISizeConstraint", outcome, {MaxSize = Vector2.new(530, 207)})
local resultTitle = label(outcome, "Winner", "", UDim2.fromOffset(16, 7), UDim2.new(1, -32, 0, 55), 25, palette.ink, Enum.TextXAlignment.Center)
local stats = label(outcome, "Stats", "", UDim2.fromOffset(16, 65), UDim2.new(1, -32, 0, 76), 15, palette.mute, Enum.TextXAlignment.Center)
local rematch = button(outcome, "Rematch", "QUEUE REMATCH", UDim2.new(0.08, 0, 0, 150), UDim2.new(0.52, 0, 0, 44), palette.amber)
rematch.Activated:Connect(function() send("Queue") end)
local lobbyExit = button(outcome, "Lobby", "LOBBY", UDim2.new(0.62, 0, 0, 150), UDim2.new(0.3, 0, 0, 44))
lobbyExit.Activated:Connect(function() send("Leave") end)

local motion = true
local motionButton = button(banner, "Motion", "FX ON", UDim2.new(0.52, -25, 0, 4), UDim2.fromOffset(58, 44))
status.Position = UDim2.new(0.62, 0, 0, 0)
status.Size = UDim2.new(0.38, -15, 1, 0)
signature.Size = UDim2.new(0.48, -12, 1, 0)
motionButton.Activated:Connect(function()
    motion = not motion
    motionButton.Text = motion and "FX ON" or "FX OFF"
end)
local flash = square(gui, "ImpactFlash", UDim2.new(), UDim2.fromScale(1, 1), palette.gold)
flash.BackgroundTransparency = 1
flash.ZIndex = 0
local impact = new("Sound", gui, {SoundId = "rbxasset://sounds/impact_explosion_03.mp3", Volume = 0.23})
local combatCamera = false
local startingFov
RunService.RenderStepped:Connect(function(dt)
    local phase = state.phase
    local camera = workspace.CurrentCamera
    if not camera then return end
    if phase ~= "Combat" and phase ~= "Round" and phase ~= "Result" then
        if combatCamera then
            combatCamera = false
            camera.CameraType = Enum.CameraType.Custom
            camera.FieldOfView = startingFov or 70
        end
        return
    end
    local playerRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not playerRoot then return end
    local rivalRoot = state.rival and state.rival:FindFirstChild("HumanoidRootPart")
    local other = rivalRoot and rivalRoot.Position or playerRoot.Position + playerRoot.CFrame.LookVector * 12
    local distance = (other - playerRoot.Position).Magnitude
    local center = (other + playerRoot.Position) / 2 + Vector3.new(0, 1.2, 0)
    local eye = center + Vector3.new(0, 10 + distance * 0.27, 14 + distance * 0.65)
    local target = CFrame.lookAt(eye, center)
    if not combatCamera then
        combatCamera = true
        startingFov = camera.FieldOfView
        camera.CameraType = Enum.CameraType.Scriptable
        camera.FieldOfView = 60
        camera.CFrame = target
    else
        camera.CFrame = camera.CFrame:Lerp(target, 1 - math.exp(-dt * 10))
    end
    camera.Focus = CFrame.new(center)
end)

local function render(old)
    local phase = state.phase
    if phase == "Combat" and old.phase == "Combat" and old.hp and state.hp < old.hp then
        impact:Play()
        if motion then
            flash.BackgroundTransparency = 0.92
            Tween:Create(flash, TweenInfo.new(0.24), {BackgroundTransparency = 1}):Play()
        end
    end
    local coding = phase == "Code" or phase == "Practice" or phase == "Judging"
    shell.Visible = coding or phase == "Lobby"
    lobby.Visible, layout.Visible = phase == "Lobby", coding
    fight.Visible = phase == "Combat" or phase == "Round" or phase == "Result"
    actions.Visible = phase == "Combat"
    outcome.Visible = phase == "Round" or phase == "Result"
    outcome.Size = UDim2.new(0.87, 0, 0, phase == "Round" and 60 or 207)
    stats.Visible = phase == "Result"
    queueButton.Text = state.queued and "LEAVE QUEUE" or "PVP DUEL"
    spar.Text = state.botQueued and "CANCEL BOT" or "QUICK SPAR"
    if state.problem and (old.roundId ~= state.roundId or not old.problem) then
        local problem = state.problem
        source.Text = problem.starter
        fields[1].Text = problem.name .. " / " .. problem.level
        fields[2].Text = problem.statement
        fields[3].Text = "INPUT\n" .. problem.input
        fields[4].Text = "OUTPUT\n" .. problem.output
        fields[5].Text = "SAMPLE INPUT\n" .. problem.exampleIn .. "\n\nSAMPLE OUTPUT\n" .. problem.exampleOut
        showProblem = true
        resize()
        updateSource()
    end
    local running = state.verdict == "Judging..."
    verdict.Text = (state.verdict or "PYTHON 3") .. (state.detail and "\n" .. state.detail or "")
    verdict.TextColor3 = state.solved and palette.amber or palette.mute
    samples.Visible = coding and phase ~= "Judging" and not running
    submit.Visible = samples.Visible and (not state.solved or phase == "Practice")
    submit.Text = phase == "Practice" and state.solved and "NEXT PROBLEM" or "SUBMIT"
    leave.Visible = phase == "Practice" or phase == "Code" or phase == "Judging"
    leave.Text = phase == "Practice" and "EXIT" or "FORFEIT"
    lobbyExit.Visible = phase == "Result"
    if fight.Visible then
        local function updateBar(bar, value)
            Tween:Create(bar, TweenInfo.new(0.18), {Size = UDim2.fromScale(value / 100, 1)}):Play()
        end
        updateBar(myBar, state.hp)
        updateBar(enemyBar, state.enemyHp)
        myHp.Text = "YOU   " .. state.hp .. " HP  /  " .. state.wins .. " W"
        enemyHp.Text = state.opponent .. "   " .. state.enemyHp .. " HP  /  " .. state.enemyWins .. " W"
        event.Text = state.hit or (state.spar and "QUICK SPAR / BOTH FIGHTERS HAVE OVERCLOCK" or state.first and ("First AC  /  " .. state.first) or "Base kits only")
        special.Text = state.skill and "OVERCLOCK [Q]" or "OVERCLOCK LOCKED"
        special.Active = state.skill == true
        resultTitle.Text = state.result or ""
        stats.Text = state.spar and string.format("Quick Spar / %d damage dealt", state.damage) or string.format("First AC: %s\n%d submissions   /   %d damage",
            state.first and string.format("%s in %.1fs", state.first, state.firstTime) or "No solve",
            state.attempts, state.damage)
        rematch.Visible = phase == "Result"
        rematch.Text = state.rematchQueued and "QUEUED" or "REMATCH"
    end
end

RunService.Heartbeat:Connect(function()
    local phase = state.phase
    local remaining = state.deadline and math.max(0, math.ceil(state.deadline - workspace:GetServerTimeNow()))
    if phase == "Lobby" then
        status.Text = state.botQueued and "BOT MATCH QUEUED" or state.queued and "WAITING FOR A RIVAL" or "1V1  /  PYTHON"
    elseif phase == "Practice" then
        status.Text = "SOLO PRACTICE"
    elseif phase == "Code" or phase == "Judging" then
        status.Text = string.format("ROUND %d   /   %ds%s", state.round, remaining, state.enemySolved and "   /   RIVAL AC" or "")
    else
        headline.Text = string.format("%s  /  R%d  /  %s", state.map, state.round,
            phase == "Combat" and (remaining .. "s") or phase)
    end
end)
channel.OnClientEvent:Connect(function(snapshot)
    local old = state
    state = snapshot
    render(old)
end)
resize()
render({})
channel:FireServer("Sync")
