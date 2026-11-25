local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local channel = ReplicatedStorage:WaitForChild("MatchChannel")
local state = {phase = "Lobby"}

local ink = Color3.fromRGB(240, 240, 225)
local panelColor = Color3.fromRGB(24, 31, 45)
local teal = Color3.fromRGB(130, 242, 196)
local amber = Color3.fromRGB(255, 182, 105)

local gui = Instance.new("ScreenGui")
gui.Name = "MatchHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function frame(name, x, y, width, height)
    local box = Instance.new("Frame")
    box.Name = name
    box.AnchorPoint = Vector2.new(0.5, 0)
    box.Position = UDim2.new(0.5, x, y, 0)
    box.Size = UDim2.new(0.92, 0, 0, height)
    box.BackgroundColor3 = panelColor
    box.BackgroundTransparency = 0.06
    box.BorderSizePixel = 0
    box.Parent = gui
    local cap = Instance.new("UISizeConstraint")
    cap.MaxSize = Vector2.new(width, height)
    cap.Parent = box
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = box
    return box
end

local function text(parent, name, y, height, size, interactive)
    local item = Instance.new(interactive and "TextButton" or "TextLabel")
    item.Name = name
    item.Position = UDim2.new(0, 12, 0, y)
    item.Size = UDim2.new(1, -24, 0, height)
    item.BackgroundColor3 = Color3.fromRGB(48, 61, 82)
    item.BackgroundTransparency = interactive and 0 or 1
    item.BorderSizePixel = 0
    item.Font = Enum.Font.GothamMedium
    item.TextColor3 = ink
    item.TextSize = size
    item.TextWrapped = true
    item.Parent = parent
    if interactive then
        local corner = Instance.new("UICorner")
        corner.Parent = item
    end
    return item
end

local top = frame("Scoreboard", 0, 0.025, 500, 84)
local title = text(top, "Title", 7, 30, 20)
title.TextColor3 = teal
local health = text(top, "Health", 39, 35, 15)

local detail = frame("Quiz", 0, 0.22, 490, 286)
local prompt = text(detail, "Prompt", 8, 70, 18)
local options = {}
local feedback = text(detail, "Feedback", 242, 40, 14)
feedback.TextColor3 = amber

local function send(action, value)
    channel:FireServer(action, value, state.roundId)
end

for index = 1, 4 do
    local button = text(detail, "Option" .. index, 82 + (index - 1) * 39, 34, 16, true)
    options[index] = button
    button.Activated:Connect(function()
        if state.phase == "Choose" and not state.question then
            send("Choose", index == 1 and "Easy" or "Medium")
        elseif state.phase == "Quiz" and not state.answered then
            send("Answer", index)
        end
    end)
end

local attacks = frame("Combat", 0, 1, 460, 108)
attacks.AnchorPoint = Vector2.new(0.5, 1)
attacks.Position = UDim2.new(0.5, 0, 1, -16)
local hint = text(attacks, "CombatHint", 4, 37, 14)
local basic = text(attacks, "Basic", 48, 46, 16, true)
basic.Size = UDim2.new(0.5, -18, 0, 46)
basic.Text = "Slap  [F]"
local special = text(attacks, "Special", 48, 46, 16, true)
special.Position = UDim2.new(0.5, 6, 0, 48)
special.Size = basic.Size

basic.Activated:Connect(function()
    send("Basic")
end)
special.Activated:Connect(function()
    if state.skill then
        send("Special")
    end
end)
UserInputService.InputBegan:Connect(function(input, processed)
    if processed or state.phase ~= "Combat" then
        return
    end
    if input.KeyCode == Enum.KeyCode.F then
        send("Basic")
    elseif input.KeyCode == Enum.KeyCode.Q and state.skill then
        send("Special")
    end
end)

local function render()
    local phase = state.phase
    local question = state.question
    detail.Visible = phase == "Choose" or phase == "Quiz"
    attacks.Visible = phase == "Combat"
    for index, button in options do
        button.Visible = false
        if phase == "Choose" and not question and index <= 2 then
            button.Visible = true
            button.Text = index == 1 and "Easy / Double Slap" or "Medium / Divide by Two"
        elseif phase == "Quiz" and question and not state.answered then
            button.Visible = true
            button.Text = question.choices[index]
        end
    end
    if phase == "Choose" then
        prompt.Text = question and "Waiting for your opponent..." or "Pick a question"
    elseif phase == "Quiz" then
        prompt.Text = question and question.prompt or "Waiting for a question..."
    end

    local quizMessage = ""
    if phase == "Quiz" and state.answered then
        quizMessage = (state.skill and ("Unlocked " .. state.skill .. ". ") or "Incorrect. ") .. state.feedback
    elseif phase == "Choose" and not question then
        quizMessage = "Easy is selected when the timer runs out."
    end
    feedback.Text = quizMessage
    health.Text = phase == "Lobby" and "Waiting for two players" or string.format(
        "You  %d HP     /     %s  %d HP", state.hp, state.opponent, state.enemyHp)
    hint.Text = state.hit or "Move close to land a hit."
    special.Text = state.skill and (state.skill .. "  [Q]") or "No special available"
    special.TextColor3 = state.skill and teal or Color3.fromRGB(155, 161, 175)
    special.Active = state.skill ~= nil
end

RunService.Heartbeat:Connect(function()
    if state.phase == "Lobby" then
        title.Text = "Noob vs Senior Programmer"
    elseif state.phase == "Result" then
        title.Text = state.result
    else
        local seconds = math.max(0, math.ceil(state.deadline - workspace:GetServerTimeNow()))
        title.Text = string.format("%s  /  R%d  /  %s  /  %ds", state.map, state.round, state.phase, seconds)
    end
end)

channel.OnClientEvent:Connect(function(snapshot)
    state = snapshot
    render()
end)
render()
channel:FireServer("Sync")
