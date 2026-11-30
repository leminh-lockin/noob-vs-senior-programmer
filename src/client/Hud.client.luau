local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
for _, kind in {Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat, Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack} do
    pcall(function() StarterGui:SetCoreGuiEnabled(kind, false) end)
end

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Editor = require(script.Parent:WaitForChild("Editor"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Juice = require(script.Parent:WaitForChild("Juice"))
local Weapons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Weapons"))
local Music = require(script.Parent:WaitForChild("Music"))
local channel = ReplicatedStorage:WaitForChild("MatchChannel")
local fxChannel = ReplicatedStorage:WaitForChild("CombatFx")

local C, F = Ui.colors, Ui.fonts
local new, text, tween = Ui.new, Ui.text, Ui.tween
local state = {phase = "Lobby"}
local function now() return workspace:GetServerTimeNow() end
local function send(action, value)
    channel:FireServer(action, value, state.roundId)
end

local gui = new("ScreenGui", player:WaitForChild("PlayerGui"), {
    Name = "DuelHud", ResetOnSpawn = false, DisplayOrder = 4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = false,
})
Juice.init(gui)
fxChannel.OnClientEvent:Connect(function(kind, data) Juice.combat(kind, data) end)

local function screen(name)
    return new("Frame", gui, {Name = name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false})
end

-- Toasts slide in under the top bar for small events.
local toasts = new("Frame", gui, {
    Name = "Toasts", BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(620, 200), ZIndex = 40,
})
-- Toasts stack upward from just above the ability bar so they never cover the countdown in the middle.
new("UIListLayout", toasts, {Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder})
local toastCount = 0
local function toast(words, color, duration)
    toastCount += 1
    local frame, label = Ui.pill(toasts, {text = words, color = color or C.raised, auto = Enum.AutomaticSize.X,
        dimensions = UDim2.fromOffset(0, 38), textSize = 19, z = 41, order = toastCount})
    label.FontFace = F.ui
    Ui.pop(frame, 0.5, 0.3)
    task.delay(duration or 2.2, function()
        if not frame.Parent then return end
        tween(Ui.scale(frame), 0.2, {Scale = 0}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        task.delay(0.22, function() frame:Destroy() end)
    end)
end

local function rewardToasts(rewards)
    for index, gained in rewards or {} do
        task.delay(index * 0.35, function()
            toast(string.format("+%d XP   +%d   %s", gained.xp, gained.coins, gained.label or ""), C.violet, 2.6)
            Juice.sound("ding", 1 + index * 0.08)
            if gained.levelUp then
                task.delay(0.4, function()
                    Juice.banner("LEVEL UP!", C.gold, {hold = 1.1, size = 90})
                    Juice.confetti(50)
                end)
            end
        end)
    end
end

-- LOBBY
local lobby = screen("Lobby")
-- Opaque synthwave scene so the lobby never shows stray characters or the raw world behind it.
-- Extends under the Roblox top bar so no 3D world peeks through above the scene.
local backdrop = new("Frame", lobby, {Name = "Scene", BackgroundColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(0, -80),
    Size = UDim2.new(1, 0, 1, 80), ClipsDescendants = true})
Ui.gradient(backdrop, ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 8, 44)),
    ColorSequenceKeypoint.new(0.42, Color3.fromRGB(70, 22, 120)),
    ColorSequenceKeypoint.new(0.62, Color3.fromRGB(200, 50, 140)),
    ColorSequenceKeypoint.new(0.63, Color3.fromRGB(20, 10, 46)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 6, 30)),
}), nil, 90)
local scene = {stars = {}, glyphs = {}, grid = {}, rays = {}}
local starRandom = Random.new(7)
for index = 1, 70 do
    local size = starRandom:NextInteger(2, 4)
    local star = new("Frame", backdrop, {BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(starRandom:NextNumber(), starRandom:NextNumber(0, 0.5)), Size = UDim2.fromOffset(size, size)})
    Ui.corner(star, UDim.new(1, 0))
    scene.stars[index] = {frame = star, seed = starRandom:NextNumber(0, 6.28)}
end
-- Striped retro sun sitting on the horizon.
local sun = new("Frame", backdrop, {Name = "Sun", BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.fromScale(0.5, 0.625), Size = UDim2.fromScale(0.3, 0.3), ClipsDescendants = true})
new("UIAspectRatioConstraint", sun, {AspectRatio = 1})
Ui.corner(sun, UDim.new(1, 0))
Ui.gradient(sun, Color3.fromRGB(255, 230, 90), Color3.fromRGB(255, 60, 150))
for stripe = 1, 6 do
    new("Frame", sun, {BackgroundColor3 = Color3.fromRGB(120, 30, 120), BorderSizePixel = 0,
        Position = UDim2.fromScale(0, 0.48 + stripe * 0.08), Size = UDim2.new(1, 0, 0, stripe * 2 + 1)})
end
local sunGlow = new("Frame", backdrop, {BackgroundColor3 = Color3.fromRGB(255, 120, 200), BackgroundTransparency = 0.82, AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.46, 0.46), ZIndex = 0})
new("UIAspectRatioConstraint", sunGlow, {AspectRatio = 1})
Ui.corner(sunGlow, UDim.new(1, 0))
-- Mountain silhouettes made of rotated squares.
for index, peak in {{0.06, 0.26, 0.2}, {0.2, 0.18, 0.15}, {0.33, 0.22, 0.12}, {0.68, 0.24, 0.14}, {0.82, 0.18, 0.2}, {0.95, 0.26, 0.16}} do
    local mountain = new("Frame", backdrop, {BackgroundColor3 = index % 2 == 0 and Color3.fromRGB(46, 18, 90) or Color3.fromRGB(34, 12, 72),
        BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(peak[1], 0.63), Size = UDim2.fromScale(peak[3], peak[3]), Rotation = 45, ZIndex = 1})
    new("UIAspectRatioConstraint", mountain, {AspectRatio = 1})
    new("UIStroke", mountain, {Color = index % 2 == 0 and C.pink or C.cyan, Thickness = 2, Transparency = 0.3})
end
local floor = new("Frame", backdrop, {Name = "Floor", BackgroundColor3 = Color3.fromRGB(16, 8, 40), BorderSizePixel = 0,
    Position = UDim2.fromScale(0, 0.63), Size = UDim2.fromScale(1, 0.37), ZIndex = 2, ClipsDescendants = true})
Ui.gradient(floor, Color3.fromRGB(60, 20, 100), Color3.fromRGB(10, 6, 30))
new("Frame", floor, {BackgroundColor3 = C.pink, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 3), ZIndex = 4})
for column = -12, 12 do
    scene.rays[column] = new("Frame", floor, {BackgroundColor3 = C.cyan, BackgroundTransparency = 0.45, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3})
end
-- Fan the vertical lines out from the vanishing point at the top centre for a perspective grid.
local function layoutGrid()
    local size = floor.AbsoluteSize
    for column, ray in scene.rays do
        local dx = column * size.X * 0.11
        ray.Position = UDim2.fromOffset(size.X / 2 + dx / 2, size.Y / 2)
        ray.Size = UDim2.fromOffset(2, math.sqrt(dx * dx + size.Y * size.Y))
        ray.Rotation = -math.deg(math.atan2(dx, size.Y))
    end
end
floor:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutGrid)
task.defer(layoutGrid)
for row = 1, 8 do
    scene.grid[row] = new("Frame", floor, {BackgroundColor3 = C.pink, BackgroundTransparency = 0.35, BorderSizePixel = 0,
        Position = UDim2.fromScale(0, 0), Size = UDim2.new(1, 0, 0, 2), ZIndex = 3})
end
local glyphWords = {"{ }", "</>", "def", "if", "0101", "print()", "==", "AC", "for i", "[ ]", "λ", "#", "++", "return"}
for index = 1, 16 do
    local glyph = text(backdrop, {text = glyphWords[(index - 1) % #glyphWords + 1], font = F.mono, size = starRandom:NextInteger(16, 30),
        color = index % 3 == 0 and C.pink or index % 3 == 1 and C.cyan or C.gold, align = Enum.TextXAlignment.Center,
        anchor = Vector2.new(0.5, 0.5), dimensions = UDim2.fromOffset(120, 40), outline = false, wrap = false, z = 2})
    glyph.TextTransparency = 0.55
    scene.glyphs[index] = {label = glyph, x = starRandom:NextNumber(), speed = starRandom:NextNumber(0.015, 0.04), offset = starRandom:NextNumber(), sway = starRandom:NextNumber(0, 6.28)}
end
local function animateScene(t)
    for _, star in scene.stars do
        star.frame.BackgroundTransparency = 0.25 + (math.sin(t * 2 + star.seed) + 1) * 0.3
    end
    for row, line in scene.grid do
        -- Rows slide toward the viewer and spread apart, like driving over the grid.
        local progress = ((row - 1) / #scene.grid + t * 0.12) % 1
        line.Position = UDim2.fromScale(0, progress ^ 2)
        line.BackgroundTransparency = 0.85 - progress * 0.6
    end
    for _, glyph in scene.glyphs do
        local y = 1.05 - ((glyph.offset + t * glyph.speed) % 1.15)
        glyph.label.Position = UDim2.fromScale(glyph.x + math.sin(t * 0.6 + glyph.sway) * 0.02, y)
    end
    sunGlow.BackgroundTransparency = 0.8 + math.sin(t * 1.5) * 0.05
end

-- Profile chip.
local profileCard, profileFace = Ui.card(lobby, {name = "Profile", position = UDim2.fromOffset(18, 16), dimensions = UDim2.fromOffset(330, 84), color = C.card})
local avatarRing = new("Frame", profileFace, {BackgroundColor3 = C.cyan, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(64, 64), ZIndex = 2})
Ui.corner(avatarRing, UDim.new(1, 0))
Ui.stroke(avatarRing, C.line, 3)
local avatar = new("ImageLabel", avatarRing, {BackgroundColor3 = C.raised, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = 3})
Ui.corner(avatar, UDim.new(1, 0))
Ui.headshot(avatar, player.UserId)
local levelBadge, levelText = Ui.pill(profileFace, {text = "LV 1", color = C.gold, textColor = C.line, position = UDim2.fromOffset(46, 54), dimensions = UDim2.fromOffset(52, 24), textSize = 14, z = 4})
levelText.FontFace = F.ui
levelText:FindFirstChildOfClass("UIStroke").Enabled = false
text(profileFace, {text = player.DisplayName, size = 21, position = UDim2.fromOffset(86, 8), dimensions = UDim2.new(1, -96, 0, 26), z = 2, wrap = false})
local xpTrack = new("Frame", profileFace, {BackgroundColor3 = C.void, Position = UDim2.fromOffset(86, 38), Size = UDim2.new(1, -100, 0, 14), ZIndex = 2})
Ui.corner(xpTrack, UDim.new(1, 0))
Ui.stroke(xpTrack, C.line, 2)
local xpFill = new("Frame", xpTrack, {BackgroundColor3 = C.violet, Size = UDim2.fromScale(0, 1), ZIndex = 3})
Ui.corner(xpFill, UDim.new(1, 0))
Ui.gradient(xpFill, Ui.lighten(C.violet, 0.4), C.violet)
local walletText = text(profileFace, {text = "0 coins / 0 streak / 0 wins", size = 16, color = C.mute, position = UDim2.fromOffset(86, 56), dimensions = UDim2.new(1, -96, 0, 22), z = 2, wrap = false})

local onlinePill, onlineText = Ui.pill(lobby, {text = "1 online", color = C.card, anchor = Vector2.new(1, 0), position = UDim2.new(1, -18, 0, 20), dimensions = UDim2.fromOffset(150, 34), textSize = 16})

-- Logo.
local logo = new("Frame", lobby, {Name = "Logo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.29, 0.44), Size = UDim2.fromOffset(520, 330)})
local logoInner = new("Frame", logo, {Name = "Bob", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)})
local logoScale = new("UIScale", logoInner)
local function logoWord(words, color, y, size, tilt)
    local label = text(logoInner, {text = words, size = size, font = F.display, align = Enum.TextXAlignment.Center, outline = 8,
        position = UDim2.new(0, 0, 0, y), dimensions = UDim2.new(1, 0, 0, size + 6), wrap = false})
    label.Rotation = tilt
    Ui.gradient(label, ColorSequence.new({
        ColorSequenceKeypoint.new(0, Ui.lighten(color, 0.6)),
        ColorSequenceKeypoint.new(0.5, color),
        ColorSequenceKeypoint.new(1, Ui.darken(color, 0.3)),
    }), nil, 90)
    return label
end
logoWord("NOOB", C.cyan, 0, 104, -5)
logoWord("VS", C.gold, 100, 70, 4)
logoWord("SENIOR", C.pink, 162, 104, -3)
local tagline = Ui.pill(logoInner, {text = "</> PROGRAMMER DUELS", color = C.violet, anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0, 280), dimensions = UDim2.fromOffset(290, 40), textSize = 21})
tagline.Rotation = 2
local blurb = text(lobby, {text = "Race to <font color=\"#6ef05a\">Accepted</font>, earn <font color=\"#ffcd32\">Overclock</font>, then smack your rival in the arena.",
    rich = true, size = 20, color = C.mute, align = Enum.TextXAlignment.Center, anchor = Vector2.new(0.5, 0),
    position = UDim2.new(0.29, 0, 0.44, 180), dimensions = UDim2.fromOffset(470, 54)})

-- Mode picker.
local modes, modesFace = Ui.card(lobby, {name = "Modes", anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -28, 0.52, 0), dimensions = UDim2.fromOffset(430, 470), color = C.card})
local modeTitle = text(modesFace, {text = "CHOOSE YOUR MODE", font = F.display, size = 30, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(0, 12), dimensions = UDim2.new(1, 0, 0, 36), outline = 3, z = 2})
local modeList = new("ScrollingFrame", modesFace, {
    BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 56),
    Size = UDim2.new(1, -24, 1, -66), ZIndex = 2, CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollBarThickness = 4, ScrollBarImageColor3 = C.violet,
})
new("UIListLayout", modeList, {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder})

local function modeButton(order, icon, words, sub, color, height)
    local object = Ui.button(modeList, {text = "", color = color, dimensions = UDim2.new(1, 0, 0, height or 78), order = order, z = 3})
    object.label.Visible = false
    local iconLabel = text(object.face, {text = icon, size = 34, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(10, 0), dimensions = UDim2.new(0, 54, 1, 0), z = 5, outline = false})
    local title = text(object.face, {text = words, font = F.display, size = 28, position = UDim2.fromOffset(70, 6), dimensions = UDim2.new(1, -80, 0.55, 0), z = 5, outline = 3, wrap = false})
    local caption = text(object.face, {text = sub, size = 15, color = Color3.new(1, 1, 1), position = UDim2.new(0, 70, 0.52, 0), dimensions = UDim2.new(1, -80, 0.42, -4), z = 5, outline = 2})
    object.title, object.caption, object.icon = title, caption, iconLabel
    return object
end
local sparButton = modeButton(1, ">>", "QUICK SPAR", "Instant bot fight · Overclock ready", C.green, 84)
local pvpButton = modeButton(2, "VS", "PVP DUEL", "Race a friend to Accepted, then fight", C.pink)
local botRow = new("Frame", modeList, {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 92), LayoutOrder = 3, ZIndex = 3})
text(botRow, {text = "CHALLENGE A COMPILER BOT", size = 16, color = C.mute, dimensions = UDim2.new(1, 0, 0, 22), z = 3})
local botButtons = {}
for index, info in {{"Rookie", "★", C.cyan}, {"Rival", "★★", C.orange}, {"Expert", "★★★", C.red}} do
    local object = Ui.button(botRow, {text = string.upper(info[1]), color = info[3], position = UDim2.new((index - 1) / 3, index == 1 and 0 or 4, 0, 26),
        dimensions = UDim2.new(1 / 3, -6, 0, 64), textSize = 19, z = 3})
    object.label.Size = UDim2.fromScale(1, 0.62)
    local stars = text(object.face, {text = info[2], size = 15, color = C.gold, align = Enum.TextXAlignment.Center, position = UDim2.fromScale(0, 0.5), dimensions = UDim2.fromScale(1, 0.45), z = 5})
    object.stars = stars
    object.Activated:Connect(function() send("Bot", info[1]) end)
    botButtons[index] = object
end
local practiceButton = modeButton(4, "PY", "SOLO PRACTICE", "No timer, no rival - just you and the judge", C.blue, 72)

sparButton.Activated:Connect(function() send(state.botQueued and "Leave" or "Spar") end)
pvpButton.Activated:Connect(function() send(state.queued and "Leave" or "Queue") end)
practiceButton.Activated:Connect(function() send("Practice") end)

-- How to play.
local steps = new("Frame", lobby, {Name = "Steps", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(760, 44)})
new("UIListLayout", steps, {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center})
for index, words in {"1  Write Python", "2  First AC wins Overclock", "3  Faster AC = better weapon · F R E G T Q"} do
    local pill = Ui.pill(steps, {text = words, color = index == 2 and C.violet or C.card, auto = Enum.AutomaticSize.X, dimensions = UDim2.fromOffset(0, 38), textSize = 17, order = index})
end

-- Matchmaking overlay.
local searching = new("Frame", lobby, {Name = "Searching", BackgroundColor3 = C.void, BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 20})
local searchCard, searchFace = Ui.card(searching, {anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5), dimensions = UDim2.fromOffset(400, 250), color = C.card, z = 21})
local spinner = text(searchFace, {text = "...", size = 54, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(0, 18), dimensions = UDim2.new(1, 0, 0, 70), z = 22, outline = false})
local searchTitle = text(searchFace, {text = "FINDING A RIVAL", font = F.display, size = 32, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(0, 92), dimensions = UDim2.new(1, 0, 0, 38), z = 22, outline = 3})
local searchHint = text(searchFace, {text = "Ask a friend to press PVP DUEL", size = 16, color = C.mute, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(20, 132), dimensions = UDim2.new(1, -40, 0, 24), z = 22})
local cancelSearch = Ui.button(searchFace, {text = "CANCEL", color = C.red, anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0, 172), dimensions = UDim2.fromOffset(180, 56), z = 22})
cancelSearch.Activated:Connect(function() send("Leave") end)

-- CODING
local coding = screen("Coding")
local shellHolder, shell = Ui.card(coding, {name = "Shell", anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.52), dimensions = UDim2.fromScale(0.95, 0.9), color = C.bg, radius = 22, sheen = false})
new("UISizeConstraint", shellHolder, {MaxSize = Vector2.new(1260, 780)})

local header = new("Frame", shell, {Name = "Header", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 48), ZIndex = 2})
local roundPill, roundText = Ui.pill(header, {text = "ROUND 1", color = C.violet, dimensions = UDim2.fromOffset(120, 40), textSize = 19, z = 3})
roundText.FontFace = F.display
local problemTitle = text(header, {text = "", font = F.display, size = 28, position = UDim2.fromOffset(134, 0), dimensions = UDim2.new(0.5, -134, 1, 0), z = 3, outline = 3, wrap = false})
problemTitle.TextTruncate = Enum.TextTruncate.AtEnd
local rivalChip, rivalText = Ui.pill(header, {text = "Rival coding...", color = C.card, anchor = Vector2.new(1, 0), position = UDim2.new(1, -236, 0, 0), dimensions = UDim2.fromOffset(220, 40), textSize = 16, z = 3})
local timerHolder = new("Frame", header, {BackgroundColor3 = C.void, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(224, 40), ZIndex = 3})
Ui.corner(timerHolder, UDim.new(1, 0))
Ui.stroke(timerHolder, C.line, 3)
local timerFill = new("Frame", timerHolder, {BackgroundColor3 = C.lime, Size = UDim2.fromScale(1, 1), ZIndex = 3})
Ui.corner(timerFill, UDim.new(1, 0))
Ui.gradient(timerFill, Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200))
local timerText = text(timerHolder, {text = "100s", size = 21, align = Enum.TextXAlignment.Center, z = 5, outline = 3})

local body = new("Frame", shell, {Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 72), Size = UDim2.new(1, -32, 1, -150), ZIndex = 2})
local problemHolder, problemFace = Ui.card(body, {name = "Problem", dimensions = UDim2.new(0.38, -8, 1, 0), color = C.card, radius = 16, z = 2})
local statement = new("ScrollingFrame", problemFace, {
    Name = "Statement", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = C.violet, ZIndex = 3,
})
Ui.padding(statement, 16)
new("UIListLayout", statement, {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder})
local levelPill, levelPillText = Ui.pill(statement, {text = "STARTER", color = C.green, dimensions = UDim2.fromOffset(120, 28), textSize = 14, z = 4, order = 1})
local function section(order, heading, color)
    local holder = new("Frame", statement, {BackgroundTransparency = 1, Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 3})
    new("UIListLayout", holder, {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
    if heading then
        text(holder, {text = heading, size = 15, color = color or C.cyan, dimensions = UDim2.new(1, 0, 0, 20), z = 4})
    end
    local content = text(holder, {text = "", size = 17, font = F.bodyRegular, color = C.text, dimensions = UDim2.new(1, 0, 0, 0), auto = Enum.AutomaticSize.Y, z = 4, outline = false, valign = Enum.TextYAlignment.Top})
    content.LayoutOrder = 2
    content.LineHeight = 1.1
    return content, holder
end
local statementText = section(2, nil)
statementText.TextSize = 19
local inputText = section(3, "INPUT", C.cyan)
local outputText = section(4, "OUTPUT", C.pink)
local sampleHolder = new("Frame", statement, {BackgroundColor3 = C.void, Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 5, ZIndex = 3})
Ui.corner(sampleHolder, 12)
Ui.stroke(sampleHolder, C.violet, 2, 0.4)
Ui.padding(sampleHolder, 10)
new("UIListLayout", sampleHolder, {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
text(sampleHolder, {text = "SAMPLE", size = 15, color = C.gold, dimensions = UDim2.new(1, 0, 0, 20), z = 4})
local sampleText = text(sampleHolder, {text = "", size = 16, font = F.mono, color = C.text, dimensions = UDim2.new(1, 0, 0, 0), auto = Enum.AutomaticSize.Y, z = 4, outline = false, rich = true, valign = Enum.TextYAlignment.Top})
sampleText.LayoutOrder = 2

local editorHolder, editorFace = Ui.card(body, {name = "Editor", position = UDim2.fromScale(0.38, 0), dimensions = UDim2.new(0.62, 0, 1, 0), color = Color3.fromRGB(16, 13, 36), radius = 16, sheen = false, z = 2, clip = true})
local titleBar = new("Frame", editorFace, {BackgroundColor3 = C.card, Size = UDim2.new(1, 0, 0, 38), ZIndex = 3})
Ui.corner(titleBar, 16)
new("Frame", titleBar, {BackgroundColor3 = C.card, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -16), Size = UDim2.new(1, 0, 0, 16), ZIndex = 3})
for index, color in {C.red, C.gold, C.lime} do
    local dot = new("Frame", titleBar, {BackgroundColor3 = color, Position = UDim2.fromOffset(14 + (index - 1) * 20, 12), Size = UDim2.fromOffset(14, 14), ZIndex = 4})
    Ui.corner(dot, UDim.new(1, 0))
    Ui.stroke(dot, C.line, 1.5)
end
local tab = new("Frame", titleBar, {BackgroundColor3 = Color3.fromRGB(16, 13, 36), Position = UDim2.fromOffset(84, 6), Size = UDim2.fromOffset(150, 32), ZIndex = 4})
Ui.corner(tab, 10)
text(tab, {text = "solution.py", size = 15, color = C.gold, align = Enum.TextXAlignment.Center, z = 5, outline = false})
local codeStarts, lockedTiers = {}, {}
local langPill = text(titleBar, {rich = true, text = "PYTHON 3", size = 13, color = C.dim, align = Enum.TextXAlignment.Right, position = UDim2.new(0, 0, 0, 0), dimensions = UDim2.new(1, -14, 1, 0), z = 4, outline = false})

local scrolling = new("ScrollingFrame", editorFace, {
    Name = "Source", Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, -4, 1, -44),
    CanvasSize = UDim2.new(), ScrollBarThickness = 6, ScrollBarImageColor3 = C.violet, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3,
})
local gutter = new("Frame", editorFace, {BackgroundColor3 = Color3.fromRGB(24, 20, 52), Position = UDim2.fromOffset(0, 38), Size = UDim2.new(0, 46, 1, -38), ZIndex = 2, BorderSizePixel = 0})
local monoFont = Font.new("rbxasset://fonts/families/RobotoMono.json")
local lineNumbers = new("TextLabel", scrolling, {
    Name = "Lines", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 8), Size = UDim2.fromOffset(38, 30), FontFace = monoFont,
    TextSize = 17, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, Text = "", ZIndex = 4,
})
local markup = new("TextLabel", scrolling, {
    Name = "Highlight", BackgroundTransparency = 1, Position = UDim2.fromOffset(56, 8), Size = UDim2.fromOffset(400, 30), FontFace = monoFont,
    TextSize = 17, TextColor3 = Color3.fromRGB(235, 232, 255), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    RichText = true, TextWrapped = false, Text = "", ZIndex = 4,
})
local source = new("TextBox", scrolling, {
    Name = "Code", Position = markup.Position, Size = markup.Size, Text = "", MultiLine = true, ClearTextOnFocus = false,
    BackgroundTransparency = 1, TextTransparency = 1, FontFace = monoFont, TextColor3 = C.text, TextSize = 17,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = false, ZIndex = 5,
})
local changedByEditor = false
local previous = ""
local function updateSource()
    if changedByEditor then return end
    local code = source.Text
    if #code > 6000 then
        code = code:sub(1, 6000)
        changedByEditor = true
        source.Text = code
        changedByEditor = false
    end
    local cursor = source.CursorPosition
    if source:IsFocused() and cursor > 1 and #code == #previous + 1 and code:sub(cursor - 1, cursor - 1) == "\n" then
        local line = code:sub(1, cursor - 2):match("[^\n]*$") or ""
        local indent = line:match("^%s*") or ""
        if line:match(":%s*$") then indent ..= "    " end
        if #indent > 0 then
            code = code:sub(1, cursor - 1) .. indent .. code:sub(cursor)
            changedByEditor = true
            source.Text = code
            source.CursorPosition = cursor + #indent
            changedByEditor = false
        end
    end
    previous = code
    markup.Text = Editor.highlight(code)
    local lines, widest = {}, 0
    for index, line in code:split("\n") do
        lines[index] = tostring(index)
        widest = math.max(widest, #line)
    end
    local height = math.max(scrolling.AbsoluteSize.Y - 12, #lines * 20 + 16)
    local width = math.max(scrolling.AbsoluteSize.X - 70, widest * 11 + 12)
    markup.Size = UDim2.fromOffset(width, height)
    source.Size = markup.Size
    lineNumbers.Size = UDim2.fromOffset(38, height)
    lineNumbers.Text = table.concat(lines, "\n")
    scrolling.CanvasSize = UDim2.fromOffset(width + 66, height + 12)
end
source:GetPropertyChangedSignal("Text"):Connect(updateSource)
scrolling:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSource)
source.Focused:Connect(function() tween(editorFace:FindFirstChildOfClass("UIStroke"), 0.15, {Color = C.violet}) end)
source.FocusLost:Connect(function() tween(editorFace:FindFirstChildOfClass("UIStroke"), 0.15, {Color = C.line}) end)

local footer = new("Frame", shell, {Name = "Footer", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -12), Size = UDim2.new(1, -32, 0, 62), ZIndex = 2})
local verdictPill = new("Frame", footer, {BackgroundColor3 = C.card, Size = UDim2.new(0.38, -8, 0, 54), ZIndex = 3})
Ui.corner(verdictPill, 14)
Ui.stroke(verdictPill, C.line, 3)
local verdictIcon = text(verdictPill, {text = "PY", size = 17, align = Enum.TextXAlignment.Center, dimensions = UDim2.new(0, 48, 1, 0), z = 4, outline = false})
local verdictTitle = text(verdictPill, {text = "READY TO CODE", size = 19, position = UDim2.fromOffset(48, 4), dimensions = UDim2.new(1, -56, 0, 24), z = 4, wrap = false})
local verdictDetail = text(verdictPill, {text = "Run the samples, then submit", size = 14, color = C.mute, font = F.body, position = UDim2.fromOffset(48, 27), dimensions = UDim2.new(1, -56, 0, 22), z = 4, outline = 1.5})
verdictDetail.TextTruncate = Enum.TextTruncate.AtEnd
local runButton = Ui.button(footer, {text = "RUN", color = C.cyan, textColor = C.text, position = UDim2.fromScale(0.39, 0), dimensions = UDim2.new(0.18, -4, 0, 58), z = 3})
local submitButton = Ui.button(footer, {text = "SUBMIT", color = C.green, position = UDim2.fromScale(0.58, 0), dimensions = UDim2.new(0.2, -4, 0, 58), z = 3})
local toggleButton = Ui.button(footer, {text = "PROBLEM", color = C.violet, position = UDim2.fromScale(0.79, 0), dimensions = UDim2.new(0.1, -4, 0, 58), z = 3, textSize = 16})
local exitButton = Ui.button(footer, {text = "FORFEIT", color = C.red, position = UDim2.fromScale(0.9, 0), dimensions = UDim2.new(0.1, 0, 0, 58), z = 3, textSize = 16})

local compact, showProblem = false, false
local function layoutCoding()
    compact = shell.AbsoluteSize.X < 780
    problemHolder.Visible = not compact or showProblem
    editorHolder.Visible = not compact or not showProblem
    problemHolder.Size = UDim2.new(compact and 1 or 0.38, compact and 0 or -8, 1, 0)
    editorHolder.Position = UDim2.fromScale(compact and 0 or 0.38, 0)
    editorHolder.Size = UDim2.new(compact and 1 or 0.62, 0, 1, 0)
    rivalChip.Visible = not compact and state.phase ~= "Practice"
    local edge = compact and 78 or 134
    local timerWidth = compact and 82 or 224
    local reserved = timerWidth + (rivalChip.Visible and 232 or 0)
    roundPill.Size = UDim2.fromOffset(compact and 72 or 120, 40)
    roundText.TextSize = compact and 14 or 19
    timerHolder.Size = UDim2.fromOffset(timerWidth, 40)
    timerText.TextSize = compact and 15 or 21
    problemTitle.Position = UDim2.fromOffset(edge, 0)
    problemTitle.Size = UDim2.new(1, -edge - reserved - 8, 1, 0)
    problemTitle.TextSize = compact and 17 or 28
    toggleButton.holder.Visible = compact
    if compact then
        footer.Size = UDim2.new(1, -32, 0, 106)
        body.Size = UDim2.new(1, -32, 1, -184)
        verdictPill.Size = UDim2.new(1, 0, 0, 44)
        for index, object in {runButton, submitButton, toggleButton, exitButton} do
            object.holder.Position = UDim2.new((index - 1) * 0.25, 2, 0, 50)
            object.holder.Size = UDim2.new(0.25, -4, 0, 56)
            object.label.TextSize = 13
        end
    else
        footer.Size = UDim2.new(1, -32, 0, 62)
        body.Size = UDim2.new(1, -32, 1, -150)
        verdictPill.Size = UDim2.new(0.38, -8, 0, 54)
        local slots = {{0.39, 0.18}, {0.58, 0.2}, {0.79, 0.1}, {0.79, 0.21}}
        for index, object in {runButton, submitButton, toggleButton, exitButton} do
            local slot = slots[index]
            object.holder.Position = UDim2.fromScale(slot[1], 0)
            object.holder.Size = UDim2.new(slot[2], -4, 0, 58)
            object.label.TextSize = 20
        end
    end
    toggleButton:setText(showProblem and "CODE" or "PROBLEM")
end
shell:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutCoding)
toggleButton.Activated:Connect(function() showProblem = not showProblem layoutCoding() end)
runButton.Activated:Connect(function() send("Samples", source.Text) end)
submitButton.Activated:Connect(function()
    if state.phase == "Practice" and state.solved then send("Practice") else send("Submit", source.Text) end
end)
exitButton.Activated:Connect(function() send("Leave") end)

-- FIGHT HUD
local fight = screen("Fight")
local topBar = new("Frame", fight, {Name = "TopBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.new(0.96, 0, 0, 104)})
new("UISizeConstraint", topBar, {MaxSize = Vector2.new(980, 104)})

local function plate(side)
    local mirrored = side == 1
    local color = mirrored and C.pink or C.cyan
    local holder = new("Frame", topBar, {BackgroundTransparency = 1, AnchorPoint = Vector2.new(mirrored and 1 or 0, 0),
        Position = UDim2.fromScale(mirrored and 1 or 0, 0), Size = UDim2.new(0.5, -52, 1, 0)})
    local ring = new("Frame", holder, {BackgroundColor3 = color, AnchorPoint = Vector2.new(mirrored and 1 or 0, 0),
        Position = UDim2.new(mirrored and 1 or 0, 0, 0, 4), Size = UDim2.fromOffset(76, 76), ZIndex = 3})
    Ui.corner(ring, UDim.new(1, 0))
    Ui.stroke(ring, C.line, 3)
    local picture = new("ImageLabel", ring, {BackgroundColor3 = C.raised, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = 4})
    Ui.corner(picture, UDim.new(1, 0))
    local botFace = text(picture, {text = "BOT", size = 18, align = Enum.TextXAlignment.Center, z = 5, outline = false})
    botFace.Visible = false
    local name = text(holder, {text = "", size = 22, align = mirrored and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left,
        position = UDim2.new(0, mirrored and 0 or 86, 0, 0), dimensions = UDim2.new(1, -86, 0, 28), wrap = false, z = 3, outline = 3})
    name.TextTruncate = Enum.TextTruncate.AtEnd
    local track = new("Frame", holder, {BackgroundColor3 = C.void, Position = UDim2.new(0, mirrored and 0 or 86, 0, 30), Size = UDim2.new(1, -86, 0, 30), ZIndex = 3, ClipsDescendants = true})
    Ui.corner(track, 9)
    local trackStroke = Ui.stroke(track, C.line, 3)
    local anchor = Vector2.new(mirrored and 1 or 0, 0)
    local x = mirrored and 1 or 0
    local ghost = new("Frame", track, {BackgroundColor3 = Color3.fromRGB(255, 240, 240), AnchorPoint = anchor, Position = UDim2.fromScale(x, 0), Size = UDim2.fromScale(1, 1), ZIndex = 3})
    Ui.corner(ghost, 9)
    local fill = new("Frame", track, {BackgroundColor3 = color, AnchorPoint = anchor, Position = UDim2.fromScale(x, 0), Size = UDim2.fromScale(1, 1), ZIndex = 4})
    Ui.corner(fill, 9)
    Ui.gradient(fill, ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(235, 235, 235)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(190, 190, 190)), ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 160, 160)),
    }), nil, 90)
    for tick = 1, 9 do
        new("Frame", track, {BackgroundColor3 = C.line, BackgroundTransparency = 0.55, BorderSizePixel = 0, Position = UDim2.new(tick / 10, -1, 0, 0), Size = UDim2.new(0, 2, 1, 0), ZIndex = 5})
    end
    local hpText = text(track, {text = "100", size = 20, align = mirrored and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right,
        position = UDim2.fromOffset(mirrored and 10 or 0, 0), dimensions = UDim2.new(1, -10, 1, 0), z = 6, outline = 3})
    local pips = new("Frame", holder, {BackgroundTransparency = 1, Position = UDim2.new(0, mirrored and 0 or 86, 0, 66), Size = UDim2.new(1, -86, 0, 26), ZIndex = 3})
    new("UIListLayout", pips, {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
        HorizontalAlignment = mirrored and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder})
    local stars = {}
    for index = 1, 2 do
        stars[index] = text(pips, {text = "★", size = 26, color = C.void, dimensions = UDim2.fromOffset(26, 26), align = Enum.TextXAlignment.Center, z = 4, outline = 2})
        stars[index].LayoutOrder = mirrored and (3 - index) or index
    end
    local weaponPill, weaponText = Ui.pill(pips, {text = "BARE FISTS", color = C.raised, dimensions = UDim2.fromOffset(150, 24), textSize = 13, z = 4, order = mirrored and -1 or 6})
    local overclock, overclockText = Ui.pill(pips, {text = "OVERCLOCK", color = C.gold, textColor = C.line, dimensions = UDim2.fromOffset(120, 24), textSize = 13, z = 4, order = mirrored and 0 or 5})
    overclockText:FindFirstChildOfClass("UIStroke").Enabled = false
    overclock.Visible = false
    local object = {holder = holder, picture = picture, bot = botFace, name = name, fill = fill, ghost = ghost, hp = hpText, stars = stars,
        overclock = overclock, weaponPill = weaponPill, weaponText = weaponText, track = track, stroke = trackStroke, ring = ring, value = 100, color = color}
    function object:set(value, instant)
        local fraction = math.clamp(value / Config.STARTING_HP, 0, 1)
        hpText.Text = tostring(value)
        local lost = value < self.value
        self.value = value
        if instant then
            fill.Size, ghost.Size = UDim2.fromScale(fraction, 1), UDim2.fromScale(fraction, 1)
        else
            tween(fill, 0.12, {Size = UDim2.fromScale(fraction, 1)})
            task.delay(0.45, function()
                if self.value == value then tween(ghost, 0.4, {Size = UDim2.fromScale(fraction, 1)}) end
            end)
        end
        fill.BackgroundColor3 = fraction <= 0.3 and C.red or color
        if lost and not instant then
            Ui.jolt(holder, 6)
            fill.BackgroundColor3 = Color3.new(1, 1, 1)
            task.delay(0.07, function() fill.BackgroundColor3 = self.value / Config.STARTING_HP <= 0.3 and C.red or color end)
        end
    end
    function object:wins(count)
        for index, star in stars do
            local lit = index <= count
            local was = star.TextColor3 == C.gold
            star.TextColor3 = lit and C.gold or C.void
            if lit and not was then Ui.pop(star, 2.2, 0.45) end
        end
    end
    return object
end
local mine = plate(0)
local rival = plate(1)
mine.name.Text = player.DisplayName
Ui.headshot(mine.picture, player.UserId)

local clock = new("Frame", topBar, {BackgroundColor3 = C.card, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(88, 88), ZIndex = 4})
Ui.corner(clock, UDim.new(1, 0))
local clockStroke = Ui.stroke(clock, C.gold, 4)
local clockText = text(clock, {text = "38", font = F.display, size = 44, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(0, 6), dimensions = UDim2.new(1, 0, 0, 50), z = 5, outline = 3})
local clockRound = text(clock, {text = "R1", size = 15, color = C.mute, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(0, 54), dimensions = UDim2.new(1, 0, 0, 20), z = 5})
local mapPill, mapText = Ui.pill(topBar, {text = "DEBUG PIT", color = C.violet, anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0, 92), dimensions = UDim2.fromOffset(150, 26), textSize = 14, z = 4})

-- Combo counter.
local comboHolder = new("Frame", fight, {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 30, 0.42, 0), Size = UDim2.fromOffset(240, 120), Visible = false})
local comboNumber = text(comboHolder, {text = "x2", font = F.display, size = 86, color = Color3.new(1, 1, 1), dimensions = UDim2.new(1, 0, 0, 86), outline = 6})
comboNumber.Rotation = -8
Ui.gradient(comboNumber, Ui.lighten(C.gold, 0.5), C.orange)
local comboWord = text(comboHolder, {text = "COMBO!", font = F.display, size = 34, color = C.text, position = UDim2.fromOffset(16, 78), dimensions = UDim2.new(1, 0, 0, 36), outline = 4})
comboWord.Rotation = -8
local counterBadge, counterText = Ui.pill(fight, {text = "COUNTER READY +8", color = C.pink, anchor = Vector2.new(0.5, 1), position = UDim2.new(0.5, 0, 1, -150), dimensions = UDim2.fromOffset(240, 36), textSize = 17})
counterBadge.Visible = false

-- Ability buttons.
local abilityBar = new("Frame", fight, {Name = "Abilities", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(680, 116)})
new("UIListLayout", abilityBar, {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder})
local abilities = {}
local useAbility
local abilitySpecs = {
    {"Light", "F", "STRIKE", C.cyan},
    {"Heavy", "R", "HEAVY", C.orange},
    {"Dash", "E", "DASH", C.lime},
    {"Block", "G", "BLOCK", C.blue},
    {"Skill", "T", "WEAPON", C.pink},
    {"Special", "Q", "OVERCLOCK", C.gold},
}
for index, spec in abilitySpecs do
    local action, key, words, color = table.unpack(spec)
    local size = action == "Special" and 96 or 80
    local holder = new("Frame", abilityBar, {BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size + 22), LayoutOrder = index})
    local scale = new("UIScale", holder)
    local base = new("Frame", holder, {BackgroundColor3 = Ui.darken(color, 0.5), Position = UDim2.fromOffset(0, 5), Size = UDim2.fromOffset(size, size), ZIndex = 2})
    Ui.corner(base, UDim.new(1, 0))
    Ui.stroke(base, C.line, 3)
    local face = new("TextButton", holder, {BackgroundColor3 = color, Size = UDim2.fromOffset(size, size), Text = "", AutoButtonColor = false, ZIndex = 3, ClipsDescendants = true})
    Ui.corner(face, UDim.new(1, 0))
    local faceStroke = Ui.stroke(face, C.line, 3)
    Ui.gradient(face, ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(225, 225, 225)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 165, 175)),
    }), nil, 90)
    local glyph = text(face, {text = key, size = action == "Special" and 46 or 38, align = Enum.TextXAlignment.Center, z = 5, outline = false})
    local shade = new("Frame", face, {BackgroundColor3 = C.void, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 6, BorderSizePixel = 0})
    local timer = text(face, {text = "", font = F.display, size = 30, align = Enum.TextXAlignment.Center, z = 7, outline = 3})
    local caption = text(holder, {text = words, size = 15, align = Enum.TextXAlignment.Center, position = UDim2.new(0, -10, 0, size + 4), dimensions = UDim2.new(1, 20, 0, 20), z = 3, outline = 2.5, wrap = false})
    local rainbow
    if action == "Special" then
        rainbow = new("UIGradient", faceStroke, {Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C.gold), ColorSequenceKeypoint.new(0.33, C.pink),
            ColorSequenceKeypoint.new(0.66, C.cyan), ColorSequenceKeypoint.new(1, C.gold)})})
        Ui.shimmer(rainbow, 180)
    end
    local object = {holder = holder, face = face, shade = shade, timer = timer, scale = scale, color = color, glyph = glyph, stroke = faceStroke, caption = caption, base = base,
        total = 1, readyAt = 0, locked = false, wasReady = true}
    face.Activated:Connect(function()
        useAbility(action)
    end)
    abilities[action] = object
end
local keys = {F = "Light", R = "Heavy", E = "Dash", G = "Block", Q = "Special", T = "Skill"}
local function hasSkill() return Weapons.get(state.weapon).skill ~= nil end
Input.InputBegan:Connect(function(input, processed)
    local action = keys[input.KeyCode.Name]
    if not processed and action and state.phase == "Combat" then
        useAbility(action)
    end
end)

-- Combat mouse-look: during a fight the mouse steers the camera (no right-drag needed) and the fighter faces
-- where you look. Left click strikes, right click hits heavy, and holding Left Alt frees the cursor.
local GuiService = game:GetService("GuiService")
local GameSettings = UserSettings():GetService("UserGameSettings")
local mouseLook, savedRotation = false, nil
local crosshair = new("Frame", gui, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(8, 8), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, Visible = false, ZIndex = 50})
Ui.corner(crosshair, UDim.new(1, 0))
Ui.stroke(crosshair, C.void, 2)
local function freeCursor()
    return Input:IsKeyDown(Enum.KeyCode.LeftAlt) or Input:IsKeyDown(Enum.KeyCode.RightAlt) or GuiService.MenuIsOpen
end
local function setMouseLook(on)
    if on == mouseLook then return end
    mouseLook = on
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if on then
        savedRotation = GameSettings.RotationType
        pcall(function() GameSettings.RotationType = Enum.RotationType.CameraRelative end)
        if humanoid then humanoid.CameraOffset = Vector3.new(1.75, 0.4, 0) end
    else
        pcall(function() GameSettings.RotationType = savedRotation or Enum.RotationType.MovementRelative end)
        if humanoid then humanoid.CameraOffset = Vector3.zero end
        Input.MouseBehavior = Enum.MouseBehavior.Default
    end
end
RunService:BindToRenderStep("CombatMouseLook", Enum.RenderPriority.Camera.Value + 1, function()
    setMouseLook(state.phase == "Combat" and Input.MouseEnabled)
    local locked = mouseLook and not freeCursor()
    if mouseLook then
        Input.MouseBehavior = locked and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
    end
    crosshair.Visible = locked
end)
Input.InputBegan:Connect(function(input, processed)
    if processed or not mouseLook or freeCursor() then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        useAbility("Light")
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        useAbility("Heavy")
    end
end)

local function readyTimes()
    local attack = math.max(state.attackAt or 0, state.guardUntil or 0)
    return {
        Light = attack, Heavy = attack, Special = attack,
        Dash = math.max(state.dashAt or 0, attack),
        Block = math.max(state.blockAt or 0, state.attackAt or 0),
        Skill = math.max(state.skillAt or 0, attack),
    }
end

useAbility = function(action)
    if state.phase ~= "Combat" or (action == "Special" and not state.skill) or (action == "Skill" and not hasSkill())
        or now() < readyTimes()[action] then return end
    send(action)
    Ui.pop(abilities[action].holder, 0.85, 0.2)
end

local function updateAbilities()
    local times = readyTimes()
    local t = now()
    for action, object in abilities do
        local readyAt = times[action]
        if readyAt ~= object.readyAt then
            object.readyAt = readyAt
            object.total = math.max(0.1, readyAt - t)
        end
        local left = readyAt - t
        local locked = action == "Special" and not state.skill or action == "Skill" and not hasSkill()
        if locked then
            object.shade.Size = UDim2.fromScale(1, 1)
            object.timer.Text = "-"
        elseif left > 0 then
            object.shade.Size = UDim2.fromScale(1, math.clamp(left / object.total, 0, 1))
            object.timer.Text = left >= 1 and tostring(math.ceil(left)) or ""
        else
            object.shade.Size = UDim2.fromScale(1, 0)
            object.timer.Text = ""
        end
        local ready = not locked and left <= 0
        if ready and not object.wasReady then Ui.pop(object.holder, 1.18, 0.25) end
        object.wasReady = ready
        if object.face.Interactable ~= ready then object.face.Interactable = ready end
        if action == "Skill" then
            local weapon = Weapons.get(state.weapon)
            local color = weapon.skill and weapon.color or C.dim
            if object.face.BackgroundColor3 ~= color then
                object.face.BackgroundColor3 = color
                object.base.BackgroundColor3 = Ui.darken(color, 0.5)
            end
            object.caption.Text = weapon.skill and string.upper(weapon.skill.name) or "NO WEAPON"
        end
        if action == "Special" then
            object.holder.Rotation = ready and math.sin(os.clock() * 8) * 4 or 0
            object.stroke.Thickness = ready and 5 or 3
        end
    end
end

-- RESULTS
local results = screen("Results")
new("Frame", results, {BackgroundColor3 = C.void, BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1)})
local resultHolder, resultFace = Ui.card(results, {anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.53), dimensions = UDim2.fromOffset(600, 520), color = C.card, radius = 24, z = 2})
new("UISizeConstraint", resultHolder, {MaxSize = Vector2.new(600, 520)})
local resultTitle = text(resultFace, {text = "VICTORY!", font = F.display, size = 76, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(0, -48), dimensions = UDim2.new(1, 0, 0, 90), z = 4, outline = 7, wrap = false})
resultTitle.Rotation = -3
local resultGradient = Ui.gradient(resultTitle, Ui.lighten(C.gold, 0.6), C.orange)
local resultSub = text(resultFace, {text = "", size = 20, color = C.mute, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(20, 44), dimensions = UDim2.new(1, -40, 0, 26), z = 3})
local scoreLine = text(resultFace, {text = "2 - 1", font = F.display, size = 54, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(0, 74), dimensions = UDim2.new(1, 0, 0, 58), z = 3, outline = 4, rich = true})
local statGrid = new("Frame", resultFace, {BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 142), Size = UDim2.new(1, -48, 0, 150), ZIndex = 3})
local resultGrid = new("UIGridLayout", statGrid, {CellSize = UDim2.new(0.5, -6, 0, 68), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder})
local statTiles = {}
for index, info in {{"DMG", "DAMAGE"}, {"x", "BEST COMBO"}, {"AC", "FIRST AC"}, {"#", "SUBMISSIONS"}} do
    local tile = new("Frame", statGrid, {BackgroundColor3 = C.raised, LayoutOrder = index, ZIndex = 3})
    Ui.corner(tile, 14)
    Ui.stroke(tile, C.line, 2.5)
    text(tile, {text = info[1], size = 16, align = Enum.TextXAlignment.Center, dimensions = UDim2.new(0, 56, 1, 0), z = 4, outline = false})
    text(tile, {text = info[2], size = 14, color = C.mute, position = UDim2.fromOffset(56, 8), dimensions = UDim2.new(1, -62, 0, 18), z = 4})
    statTiles[index] = text(tile, {text = "0", size = 26, position = UDim2.fromOffset(56, 28), dimensions = UDim2.new(1, -62, 0, 32), z = 4, wrap = false})
end
local rewardLine = text(resultFace, {text = "", size = 22, color = C.gold, align = Enum.TextXAlignment.Center, position = UDim2.fromOffset(20, 302), dimensions = UDim2.new(1, -40, 0, 30), z = 3})
local resultXpTrack = new("Frame", resultFace, {BackgroundColor3 = C.void, Position = UDim2.new(0, 60, 0, 340), Size = UDim2.new(1, -120, 0, 22), ZIndex = 3})
Ui.corner(resultXpTrack, UDim.new(1, 0))
Ui.stroke(resultXpTrack, C.line, 2.5)
local resultXpFill = new("Frame", resultXpTrack, {BackgroundColor3 = C.violet, Size = UDim2.fromScale(0, 1), ZIndex = 4})
Ui.corner(resultXpFill, UDim.new(1, 0))
Ui.gradient(resultXpFill, Ui.lighten(C.violet, 0.45), C.violet)
local resultLevel = text(resultXpTrack, {text = "LV 1", size = 15, align = Enum.TextXAlignment.Center, z = 5})
local rematchButton = Ui.button(resultFace, {text = "REMATCH", color = C.green, position = UDim2.new(0, 40, 1, -98), dimensions = UDim2.new(0.55, -50, 0, 70), textSize = 24, z = 3})
local lobbyButton = Ui.button(resultFace, {text = "LOBBY", color = C.violet, position = UDim2.new(0.55, 0, 1, -98), dimensions = UDim2.new(0.45, -40, 0, 70), textSize = 24, z = 3})
rematchButton.Activated:Connect(function() send("Queue") end)
lobbyButton.Activated:Connect(function() send("Leave") end)

-- SETTINGS
local fxButton = Ui.button(gui, {text = "FX ON", color = C.card, anchor = Vector2.new(1, 1), position = UDim2.new(1, -14, 1, -14), dimensions = UDim2.fromOffset(118, 50), textSize = 16, z = 30})
fxButton.Activated:Connect(function()
    Juice.motion = not Juice.motion
    fxButton:setText(Juice.motion and "FX ON" or "FX OFF")
end)

local musicButton = Ui.button(gui, {text = "MUSIC ON", color = C.card, anchor = Vector2.new(1, 1), position = UDim2.new(1, -140, 1, -14), dimensions = UDim2.fromOffset(118, 50), textSize = 16, z = 30})
musicButton.Activated:Connect(function()
    musicButton:setText(Music.toggle(state.phase) and "MUSIC ON" or "MUSIC OFF")
end)
Music.update(state.phase)

-- RENDER
local function setVerdict()
    local verdict = state.verdict
    local solved = state.solved
    local color, icon, title, detail = C.card, "PY", "READY TO CODE", "Run the samples, then submit"
    if verdict == "Judging..." then
        color, icon, title, detail = C.violet, "...", "JUDGING...", "Your code is running on the test machine"
    elseif verdict == "Accepted" then
        color, icon, title, detail = C.green, "AC", "ACCEPTED!", state.phase == "Practice" and "Nice! Grab the next problem" or "Overclock is yours if you were first"
    elseif verdict == "Samples passed" then
        color, icon, title, detail = Color3.fromRGB(30, 150, 170), "OK", "SAMPLES PASSED", "Looking good - now submit it"
    elseif verdict then
        color, icon, title, detail = Color3.fromRGB(170, 40, 70), "!", string.upper(verdict), state.detail or "Check the edge cases"
    end
    if solved and verdict ~= "Accepted" then
        color, icon, title = C.green, "AC", "ACCEPTED!"
    end
    if verdict and verdict ~= "Accepted" and verdict ~= "Judging..." and state.detail then detail = state.detail end
    verdictPill.BackgroundColor3 = color
    verdictIcon.Text = icon
    verdictTitle.Text = title
    verdictDetail.Text = (detail:gsub("\n", " "))
    -- Light lilac text was unreadable on the green/red verdict colours; use white whenever the pill is tinted.
    verdictDetail.TextColor3 = color == C.card and C.mute or Color3.new(1, 1, 1)
end

local function setProfile(profile)
    if not profile then return end
    levelText.Text = "LV " .. profile.level
    tween(xpFill, 0.5, {Size = UDim2.fromScale(profile.xp / profile.need, 1)})
    walletText.Text = string.format("%d coins / %d streak / %d wins", profile.coins, profile.streak, profile.wins)
    resultLevel.Text = string.format("LV %d  ·  %d / %d XP", profile.level, profile.xp, profile.need)
end

local function setRival()
    rival.name.Text = state.opponent or "Rival"
    if state.opponentId then
        rival.bot.Visible = false
        if rival.userId ~= state.opponentId then
            rival.userId = state.opponentId
            rival.picture.Image = ""
            Ui.headshot(rival.picture, state.opponentId)
        end
    else
        rival.userId = nil
        rival.picture.Image = ""
        rival.bot.Visible = true
    end
end

local lastCountdown
-- When a round starts the fighter is teleported, but the player camera keeps its old heading and can end up
-- buried in the coding desk. Swing it behind the fighter, facing the rival, for the first few frames.
local function frameFighter()
    local started = os.clock()
    local connection
    connection = RunService.RenderStepped:Connect(function()
        local camera = workspace.CurrentCamera
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if os.clock() - started > 0.35 or not camera or not root then
            connection:Disconnect()
            return
        end
        local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
        local eye = root.Position - look * 13 + Vector3.new(0, 6, 0)
        camera.CFrame = CFrame.lookAt(eye, root.Position + look * 8 + Vector3.new(0, 1, 0))
    end)
end
local function updateJudgeButtons()
    local phase = state.phase
    local available = phase ~= "Judging" and state.verdict ~= "Judging..."
    local ready = available and now() >= (state.runAt or 0)
    local nextProblem = phase == "Practice" and state.solved
    runButton:setEnabled(ready)
    submitButton:setEnabled((nextProblem and available) or (ready and not state.solved))
end

local function render(old)
    local phase = state.phase
    local changed = phase ~= old.phase
    local codingPhase = phase == "Code" or phase == "Practice" or phase == "Judging"
    local fighting = phase == "Ready" or phase == "Combat" or phase == "Round" or phase == "Result"
    if changed and (phase == "Lobby" or codingPhase) then Juice.clearBanners() end
    lobby.Visible = phase == "Lobby"
    coding.Visible = codingPhase
    fight.Visible = fighting and phase ~= "Result"
    results.Visible = phase == "Result"
    abilityBar.Visible = phase == "Combat"
    fxButton.holder.Visible = not codingPhase and (gui.AbsoluteSize.X >= 900 or phase == "Lobby")
    musicButton.holder.Visible = fxButton.holder.Visible
    Music.update(phase)
    setProfile(state.profile)

    if phase == "Lobby" then
        searching.Visible = state.queued or state.botQueued or false
        searchTitle.Text = state.botQueued and "LOADING BOT..." or "FINDING A RIVAL"
        searchHint.Text = state.botQueued and "Warming up the compiler" or "Ask a friend to press PVP DUEL"
        pvpButton.title.Text = state.queued and "LEAVE QUEUE" or "PVP DUEL"
        onlineText.Text = string.format("%d online", state.online or 1)
        if changed then
            Ui.pop(modes, 0.85, 0.4)
            Ui.pop(logo, 0.7, 0.5)
        end
    end

    if codingPhase then
        if state.problem and (old.roundId ~= state.roundId or not old.problem) then
            local problem = state.problem
            if phase ~= "Practice" and state.deadline and state.roundId then
                codeStarts[state.roundId] = codeStarts[state.roundId] or (state.deadline - Config.CODE_SECONDS)
            end
            langPill.Text = phase == "Practice" and "PYTHON 3" or '<font color="#ffcd32">&lt;30s LEGENDARY</font>   <font color="#aa5aff">&lt;55s EPIC</font>   <font color="#3ca0ff">AC = RARE</font>'
            source.Text = problem.starter
            problemTitle.Text = problem.name
            levelPillText.Text = problem.level
            levelPill.BackgroundColor3 = problem.level == "STARTER" and C.green or C.orange
            statementText.Text = problem.statement
            inputText.Text = problem.input
            outputText.Text = problem.output
            sampleText.Text = '<font color="#8fe9ff">IN</font>\n' .. problem.exampleIn .. '\n\n<font color="#ff8fca">OUT</font>\n' .. problem.exampleOut
            showProblem = true
            layoutCoding()
            updateSource()
            Ui.pop(shellHolder, 0.92, 0.35)
            if phase == "Code" then
                Juice.banner("ROUND " .. (state.round or 1), C.violet, {hold = 0.9, sub = "CODE FAST - FIRST ACCEPTED GETS OVERCLOCK", size = 96})
            end
        end
        roundText.Text = phase == "Practice" and "PRACTICE" or ("ROUND " .. (state.round or 1))
        roundPill.BackgroundColor3 = phase == "Practice" and C.blue or C.violet
        timerHolder.Visible = phase ~= "Practice"
        layoutCoding()
        if phase ~= "Practice" then
            local rivalName = state.opponent or "Rival"
            if state.enemySolved then
                rivalText.Text = "" .. rivalName .. " ACCEPTED!"
                rivalChip.BackgroundColor3 = C.pink
            else
                rivalText.Text = rivalName .. " coding..."
                rivalChip.BackgroundColor3 = C.card
            end
            if state.enemySolved and not old.enemySolved and old.phase then
                Juice.flash(C.pink, 0.2)
                Juice.sound("buzz")
                toast("" .. rivalName .. " got Accepted! Hurry!", C.pink, 3)
                Ui.pop(rivalChip, 1.3, 0.4)
            end
        end
        setVerdict()
        updateJudgeButtons()
        submitButton:setText(phase == "Practice" and state.solved and "NEXT" or state.solved and "DONE" or "SUBMIT")
        exitButton:setText(phase == "Practice" and "EXIT" or "FORFEIT")
        if state.verdict ~= old.verdict and old.roundId == state.roundId then
            if state.verdict == "Accepted" then
                Juice.banner("ACCEPTED!", C.lime, {hold = 1.1, sub = phase == "Practice" and "PROBLEM SOLVED" or "OVERCLOCK CHARGING..."})
                Juice.confetti(80)
                Juice.sound("ding", 1)
                Juice.sound("go", 1.8)
            elseif state.verdict == "Samples passed" then
                toast("Samples passed! Now hit SUBMIT", Color3.fromRGB(30, 150, 170), 2.4)
                Juice.sound("ding", 0.9)
            elseif state.verdict and state.verdict ~= "Judging..." then
                Ui.jolt(verdictPill, 10)
                Ui.jolt(editorHolder, 6)
                Juice.sound("buzz")
            end
        end
        if state.rewards and state.rewards ~= old.rewards and phase == "Practice" and state.verdict == "Accepted" and old.verdict ~= "Accepted" then
            rewardToasts(state.rewards)
        end
    end

    if fighting then
        setRival()
        mapText.Text = string.upper(state.map or "")
        clockRound.Text = "ROUND " .. (state.round or 1)
        local fresh = changed and phase == "Ready"
        mine:set(state.hp or 100, fresh)
        rival:set(state.enemyHp or 100, fresh)
        mine:wins(state.wins or 0)
        rival:wins(state.enemyWins or 0)
        for _, pair in {{mine, state.weapon}, {rival, state.enemyWeapon}} do
            local info = Weapons.get(pair[2])
            pair[1].weaponText.Text = info.tier .. "  " .. string.upper(info.name)
            pair[1].weaponPill.BackgroundColor3 = info.tierColor
        end
        mine.overclock.Visible = state.skill == true
        rival.overclock.Visible = state.enemySkill == true
        counterBadge.Visible = phase == "Combat" and (state.counterUntil or 0) > now()

        if changed and phase == "Ready" then
            lastCountdown = nil
            frameFighter()
            clockStroke.Color = C.gold
            clockText.TextColor3 = C.text
            Ui.scale(clock).Scale = 1
            Juice.clearBanners()
            if state.spar then
                toast("QUICK SPAR - both fighters have Overclock", C.gold, 2.6)
            elseif state.first then
                local mineFirst = state.skill
                toast(mineFirst and string.format("You were first! Overclock unlocked (%.1fs)", state.firstTime or 0)
                    or ("" .. state.first .. " got Overclock - block it!"), mineFirst and C.gold or C.pink, 3)
            else
                toast("Nobody solved it - base kits only", C.raised, 2.4)
            end
            local myWeapon = Weapons.get(state.weapon)
            if myWeapon.skill then
                local how = state.spar and "Spar loadout" or string.format("solved in %.1fs", state.solveTime or 0)
                task.delay(0.5, function()
                    toast(string.format("%s UNLOCKED: %s  (%s)  -  press T for %s", myWeapon.tier, string.upper(myWeapon.name), how, myWeapon.skill.name),
                        myWeapon.tierColor, 3.4)
                    Juice.sound("ding", 1.2)
                end)
            end
            local theirs = Weapons.get(state.enemyWeapon)
            if theirs.skill then
                task.delay(1, function()
                    toast(string.format("%s brings %s %s %s", state.opponent or "Rival", theirs.tier:match("^[AEIOU]") and "an" or "a", theirs.tier, string.upper(theirs.name)), C.raised, 3)
                end)
            end
            Ui.pop(topBar, 0.7, 0.4)
        end
        if changed and phase == "Combat" and Input.MouseEnabled and state.round == 1 then
            toast("MOUSE AIMS  -  CLICK STRIKE  -  RIGHT CLICK HEAVY  -  HOLD ALT FOR CURSOR", C.cyan, 3.4)
        end
        if changed and phase == "Combat" then
            Juice.banner("FIGHT!", C.gold, {hold = 0.6, size = 140, tilt = -6})
            Juice.sound("go", 1)
            Ui.pop(abilityBar, 0.6, 0.35)
        end
        if changed and phase == "Round" then
            local wonRound = (state.hp or 0) > (state.enemyHp or 0)
            local draw = state.hp == state.enemyHp
            local knockout = state.hp == 0 or state.enemyHp == 0
            local roundId = state.roundId
            task.delay(knockout and 1.4 or 0, function()
                if state.phase ~= "Round" or state.roundId ~= roundId then return end
                Juice.banner(draw and "DRAW" or wonRound and "ROUND WON!" or "ROUND LOST", draw and C.mute or wonRound and C.lime or C.pink,
                    {hold = 2, sub = string.format("%d  -  %d", state.wins or 0, state.enemyWins or 0)})
                if wonRound then Juice.confetti(40) end
            end)
        end
    end

    if phase == "Result" then
        local draw = (state.result or ""):find("drawn") ~= nil
        local won = state.won
        resultTitle.Text = draw and "DRAW!" or won and "VICTORY!" or "DEFEAT"
        resultGradient.Color = ColorSequence.new(Ui.lighten(draw and C.mute or won and C.gold or C.pink, 0.6), draw and C.violet or won and C.orange or C.red)
        resultSub.Text = state.result or ""
        scoreLine.Text = string.format('<font color="#28e1ff">%d</font>  -  <font color="#ff40a0">%d</font>', state.wins or 0, state.enemyWins or 0)
        statTiles[1].Text = tostring(state.damage or 0)
        statTiles[2].Text = "x" .. tostring(state.maxCombo or 0)
        statTiles[3].Text = state.spar and "Spar" or state.first and string.format("%.1fs", state.firstTime or 0) or "None"
        statTiles[4].Text = tostring(state.attempts or 0)
        local xp, coins = 0, 0
        for _, gained in state.rewards or {} do
            xp += gained.xp
            coins += gained.coins
        end
        rewardLine.Text = string.format("+%d XP      +%d coins", xp, coins)
        rematchButton:setText(state.rematchQueued and "QUEUED" or "REMATCH")
        rematchButton:setEnabled(not state.rematchQueued)
        if state.profile then
            tween(resultXpFill, 1, {Size = UDim2.fromScale(state.profile.xp / state.profile.need, 1)}, Enum.EasingStyle.Quint)
        end
        if changed then
            Ui.pop(resultHolder, 0.5, 0.5)
            Ui.pop(resultTitle, 2.2, 0.55)
            if won then
                Juice.confetti(120)
                Juice.sound("ding", 1)
                local roundId = state.roundId
                task.delay(0.6, function()
                    if state.phase == "Result" and state.roundId == roundId then Juice.confetti(80) end
                end)
            else
                Juice.sound("buzz")
            end
            local leveled = false
            for _, gained in state.rewards or {} do leveled = leveled or gained.levelUp end
            if leveled then
                local roundId = state.roundId
                task.delay(1, function()
                    if state.phase == "Result" and state.roundId == roundId then
                        Juice.banner("LEVEL UP!", C.gold, {hold = 1.3, size = 90, position = UDim2.fromScale(0.5, 0.12)})
                    end
                end)
            end
        end
    end
end

RunService.Heartbeat:Connect(function()
    local phase = state.phase
    if phase == "Code" or phase == "Judging" or phase == "Practice" then updateJudgeButtons() end
    local remaining = state.deadline and math.max(0, state.deadline - now()) or 0
    if phase == "Lobby" then
        animateScene(os.clock())
        logoInner.Rotation = math.sin(os.clock() * 1.2) * 1.5
        logoScale.Scale = 1 + math.sin(os.clock() * 2) * 0.015
        if searching.Visible then spinner.Rotation = (os.clock() * 220) % 360 end
    elseif phase == "Code" or phase == "Judging" then
        local seconds = math.ceil(remaining)
        local elapsed = Config.CODE_SECONDS - remaining
        if state.roundId and codeStarts[state.roundId] then elapsed = now() - codeStarts[state.roundId] end
        if state.solved and not lockedTiers[state.roundId] then lockedTiers[state.roundId] = Weapons.forSolveTime(elapsed) end
        local prize = Weapons.get(state.solved and lockedTiers[state.roundId] or Weapons.forSolveTime(elapsed))
        timerText.Text = phase == "Judging" and "JUDGING" or string.format("%ds  ·  %s", seconds, state.solved and "LOCKED IN" or prize.tier)
        timerHolder:FindFirstChildOfClass("UIStroke").Color = prize.tierColor
        local fraction = math.clamp(remaining / Config.CODE_SECONDS, 0, 1)
        timerFill.Size = UDim2.fromScale(fraction, 1)
        timerFill.BackgroundColor3 = fraction > 0.5 and C.lime or fraction > 0.2 and C.gold or C.red
        if seconds <= 10 and phase == "Code" then
            timerHolder.Rotation = math.sin(os.clock() * 30) * 2
        else
            timerHolder.Rotation = 0
        end
    elseif phase == "Ready" then
        local count = math.ceil(remaining)
        if count ~= lastCountdown then
            lastCountdown = count
            if count >= 1 and count <= 3 then
                Juice.banner(tostring(count), count == 1 and C.pink or count == 2 and C.gold or C.cyan, {hold = 0.55, size = 150, tilt = 0, exitScale = 1.6})
                Juice.sound("tick", 0.9 + (3 - count) * 0.15)
            elseif count > 3 then
                Juice.banner("ROUND " .. (state.round or 1), C.violet, {hold = 0.3, size = 100})
            end
        end
        clockText.Text = tostring(state.spar and 30 or Config.COMBAT_SECONDS)
    elseif phase == "Combat" then
        local seconds = math.ceil(remaining)
        clockText.Text = tostring(seconds)
        local hurry = seconds <= 10
        clockStroke.Color = hurry and C.red or C.gold
        clockText.TextColor3 = hurry and C.red or C.text
        Ui.scale(clock).Scale = hurry and (1 + math.max(0, math.sin(os.clock() * 10)) * 0.08) or 1
        updateAbilities()
        local combo = (state.comboUntil or 0) > now() and (state.combo or 0) or 0
        if combo > 1 then
            if not comboHolder.Visible or comboNumber.Text ~= ("x" .. combo) then
                comboNumber.Text = "x" .. combo
                comboHolder.Visible = true
                Ui.pop(comboHolder, 1.6, 0.3)
            end
        else
            comboHolder.Visible = false
        end
        counterBadge.Visible = (state.counterUntil or 0) > now()
    else
        comboHolder.Visible = false
    end
end)

-- RESPONSIVE
local function layoutLobby()
    local size = gui.AbsoluteSize
    local narrow = size.X < 900
    local stacked = size.X < 640
    local short = size.Y < 560
    profileCard.Visible = not narrow or (not stacked and size.Y >= 560)
    onlinePill.Visible = not narrow
    logo.Visible = not stacked or size.Y >= 580
    if stacked then
        logo.Position = UDim2.new(0.5, 0, 0, 156)
        Ui.fit(logo, 0.42)
        blurb.Visible = false
        modes.AnchorPoint = Vector2.new(0.5, 1)
        modes.Position = UDim2.new(0.5, 0, 1, -16)
        steps.Visible = false
    else
        logo.Position = UDim2.fromScale(narrow and 0.24 or 0.29, short and 0.46 or 0.44)
        Ui.fit(logo, narrow and 0.6 or short and 0.72 or 1)
        blurb.Visible = not narrow and not short
        modes.AnchorPoint = Vector2.new(1, 0.5)
        modes.Position = UDim2.new(1, -28, 0.52, 0)
        steps.Visible = not narrow and not short
    end
    Ui.fit(abilityBar, math.clamp(size.X / 760, 0.55, 1))
    Ui.fit(topBar, math.clamp(size.X / 760, 0.6, 1))
    local compactResult = size.X < 640 or size.Y < 520
    resultHolder.Size = compactResult and UDim2.new(0.94, 0, 0, math.clamp(size.Y - 30, 250, 340))
        or UDim2.fromOffset(600, 520)
    Ui.fit(resultHolder, compactResult and 1 or math.min(size.Y / 600, 1))
    resultTitle.Position = UDim2.fromOffset(0, compactResult and -14 or -48)
    resultTitle.Size = UDim2.new(1, 0, 0, compactResult and 50 or 90)
    resultTitle.TextSize = compactResult and 39 or 76
    resultSub.Position = UDim2.fromOffset(20, compactResult and 32 or 44)
    resultSub.TextSize = compactResult and 14 or 20
    scoreLine.Position = UDim2.fromOffset(0, compactResult and 53 or 74)
    scoreLine.Size = UDim2.new(1, 0, 0, compactResult and 34 or 58)
    scoreLine.TextSize = compactResult and 30 or 54
    statGrid.Position = UDim2.fromOffset(24, compactResult and 88 or 142)
    statGrid.Size = UDim2.new(1, -48, 0, compactResult and 102 or 150)
    statGrid.Visible = not compactResult or size.Y >= 290
    resultGrid.CellSize = UDim2.new(0.5, -6, 0, compactResult and 46 or 68)
    resultGrid.CellPadding = UDim2.fromOffset(12, compactResult and 6 or 12)
    for _, value in statTiles do
        value.Position = UDim2.fromOffset(56, compactResult and 20 or 28)
        value.Size = UDim2.new(1, -62, 0, compactResult and 22 or 32)
        value.TextSize = compactResult and 17 or 26
    end
    rewardLine.Visible = not compactResult or size.Y >= 340
    rewardLine.Position = UDim2.fromOffset(20, compactResult and 191 or 302)
    rewardLine.TextSize = compactResult and 15 or 22
    resultXpTrack.Visible = not compactResult
    for index, control in {rematchButton, lobbyButton} do
        control.holder.Position = UDim2.new(index == 1 and 0 or 0.55, index == 1 and (compactResult and 12 or 40) or 0, 1, compactResult and -63 or -98)
        control.holder.Size = UDim2.new(index == 1 and 0.55 or 0.45, compactResult and -14 or (index == 1 and -50 or -40), 0, compactResult and 56 or 70)
        control.label.TextSize = compactResult and 17 or 24
    end
    local lobbyWidth = math.min(430, stacked and size.X - 24 or size.X * 0.53)
    local lobbyHeight = math.min(470, size.Y - (stacked and logo.Visible and 240 or 36))
    modes.Size = UDim2.fromOffset(math.max(220, lobbyWidth), math.max(150, lobbyHeight))
    if stacked and not logo.Visible then
        modes.AnchorPoint = Vector2.new(0.5, 0.5)
        modes.Position = UDim2.fromScale(0.5, 0.5)
    end
    Ui.fit(searchCard, math.min(1, size.X / 430, size.Y / 280))
    fxButton.holder.AnchorPoint = narrow and Vector2.zero or Vector2.new(1, 1)
    fxButton.holder.Position = narrow and UDim2.fromOffset(12, 10) or UDim2.new(1, -14, 1, -14)
    local codingNow = state.phase == "Code" or state.phase == "Judging" or state.phase == "Practice"
    fxButton.holder.Visible = not codingNow and (not narrow or state.phase == "Lobby")
    musicButton.holder.AnchorPoint = fxButton.holder.AnchorPoint
    musicButton.holder.Position = narrow and UDim2.fromOffset(138, 10) or UDim2.new(1, -140, 1, -14)
    musicButton.holder.Visible = fxButton.holder.Visible
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutLobby)

channel.OnClientEvent:Connect(function(snapshot)
    local old = state
    state = snapshot
    render(old)
end)
layoutLobby()
layoutCoding()
render({})
channel:FireServer("Sync")
