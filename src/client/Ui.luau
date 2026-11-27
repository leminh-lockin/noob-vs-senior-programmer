-- Small UI kit for the Neon Arcade look: chunky glossy buttons, rounded cards, gradients, and bouncy tweens.
local Tween = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Ui = {}

Ui.colors = {
    void = Color3.fromRGB(12, 9, 30),
    bg = Color3.fromRGB(20, 15, 46),
    card = Color3.fromRGB(36, 29, 80),
    raised = Color3.fromRGB(52, 43, 112),
    line = Color3.fromRGB(8, 5, 22),
    text = Color3.fromRGB(255, 255, 255),
    mute = Color3.fromRGB(184, 174, 236),
    dim = Color3.fromRGB(120, 110, 180),
    cyan = Color3.fromRGB(40, 225, 255),
    blue = Color3.fromRGB(60, 120, 255),
    pink = Color3.fromRGB(255, 64, 160),
    red = Color3.fromRGB(255, 70, 90),
    gold = Color3.fromRGB(255, 205, 50),
    orange = Color3.fromRGB(255, 140, 40),
    lime = Color3.fromRGB(110, 240, 90),
    green = Color3.fromRGB(40, 200, 110),
    violet = Color3.fromRGB(150, 90, 255),
}
local C = Ui.colors

Ui.fonts = {
    display = Font.new("rbxasset://fonts/families/LuckiestGuy.json"),
    ui = Font.new("rbxasset://fonts/families/FredokaOne.json"),
    body = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold),
    bodyRegular = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium),
    mono = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Medium),
}

function Ui.new(class, parent, fields)
    local instance = Instance.new(class)
    if fields then
        for key, value in fields do instance[key] = value end
    end
    instance.Parent = parent
    return instance
end
local new = Ui.new

function Ui.tween(object, time, goal, style, direction)
    local tween = Tween:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
    tween:Play()
    return tween
end

function Ui.corner(object, radius)
    return new("UICorner", object, {CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, radius or 12)})
end

function Ui.stroke(object, color, thickness, transparency)
    return new("UIStroke", object, {
        Color = color or C.line, Thickness = thickness or 3, Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round,
    })
end

function Ui.gradient(object, top, bottom, rotation)
    return new("UIGradient", object, {
        Color = typeof(top) == "ColorSequence" and top or ColorSequence.new(top, bottom or top),
        Rotation = rotation or 90,
    })
end

function Ui.padding(object, all, horizontal)
    return new("UIPadding", object, {
        PaddingTop = UDim.new(0, all), PaddingBottom = UDim.new(0, all),
        PaddingLeft = UDim.new(0, horizontal or all), PaddingRight = UDim.new(0, horizontal or all),
    })
end

function Ui.scale(object)
    return object:FindFirstChildOfClass("UIScale") or new("UIScale", object)
end

function Ui.darken(color, amount)
    return color:Lerp(Color3.new(0, 0, 0), amount or 0.35)
end

function Ui.lighten(color, amount)
    return color:Lerp(Color3.new(1, 1, 1), amount or 0.35)
end

function Ui.text(parent, fields)
    local label = new("TextLabel", parent, {
        BackgroundTransparency = 1, FontFace = fields.font or Ui.fonts.ui, TextColor3 = fields.color or C.text,
        TextSize = fields.size or 18, Text = fields.text or "", TextWrapped = fields.wrap ~= false,
        TextXAlignment = fields.align or Enum.TextXAlignment.Left, TextYAlignment = fields.valign or Enum.TextYAlignment.Center,
        Position = fields.position or UDim2.new(), Size = fields.dimensions or UDim2.fromScale(1, 1),
        AnchorPoint = fields.anchor or Vector2.zero, Name = fields.name or "Label", RichText = fields.rich or false,
        ZIndex = fields.z or 1, AutomaticSize = fields.auto or Enum.AutomaticSize.None, TextScaled = fields.scaled or false,
    })
    if fields.outline ~= false then
        new("UIStroke", label, {
            Color = fields.outlineColor or C.line, Thickness = fields.outline or 2,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round,
        })
    end
    if fields.scaled then
        new("UITextSizeConstraint", label, {MaxTextSize = fields.size or 18})
    end
    return label
end

-- Rounded card with a soft drop shadow and gentle vertical sheen.
function Ui.card(parent, fields)
    local holder = new("Frame", parent, {
        Name = fields.name or "Card", BackgroundTransparency = 1, Position = fields.position or UDim2.new(),
        Size = fields.dimensions or UDim2.fromScale(1, 1), AnchorPoint = fields.anchor or Vector2.zero,
        ZIndex = fields.z or 1, Visible = fields.visible ~= false, LayoutOrder = fields.order or 0,
    })
    local radius = fields.radius or 18
    local shadow = new("Frame", holder, {
        Name = "Shadow", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = fields.shadow or 0.55,
        Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), ZIndex = holder.ZIndex,
    })
    Ui.corner(shadow, radius)
    local face = new("Frame", holder, {
        Name = "Face", BackgroundColor3 = fields.color or C.card, Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = fields.transparency or 0, ZIndex = holder.ZIndex, ClipsDescendants = fields.clip or false,
    })
    Ui.corner(face, radius)
    Ui.stroke(face, fields.strokeColor or C.line, fields.strokeThickness or 3)
    if fields.sheen ~= false then
        Ui.gradient(face, ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 185, 215)),
        }), nil, 90)
    end
    return holder, face
end

local clickSound = new("Sound", SoundService, {Name = "UiClick", SoundId = "rbxasset://sounds/volume_slider.ogg", Volume = 0.35, PlaybackSpeed = 1.4})
local hoverSound = new("Sound", SoundService, {Name = "UiHover", SoundId = "rbxasset://sounds/volume_slider.ogg", Volume = 0.12, PlaybackSpeed = 2.2})

-- A glossy 3D button. Returns a table with holder, face, label, and helpers; connect to .Activated.
function Ui.button(parent, fields)
    local color = fields.color or C.raised
    local radius = fields.radius or 14
    local depth = fields.depth or 5
    local holder = new("Frame", parent, {
        Name = fields.name or "Button", BackgroundTransparency = 1, Position = fields.position or UDim2.new(),
        Size = fields.dimensions or UDim2.fromOffset(160, 52), AnchorPoint = fields.anchor or Vector2.zero,
        ZIndex = fields.z or 1, LayoutOrder = fields.order or 0, Visible = fields.visible ~= false,
    })
    local scale = new("UIScale", holder)
    local base = new("Frame", holder, {
        Name = "Base", BackgroundColor3 = Ui.darken(color, 0.45), Position = UDim2.fromOffset(0, depth),
        Size = UDim2.new(1, 0, 1, -depth), ZIndex = holder.ZIndex,
    })
    Ui.corner(base, radius)
    Ui.stroke(base, C.line, 3)
    local face = new("TextButton", holder, {
        Name = "Face", BackgroundColor3 = color, Size = UDim2.new(1, 0, 1, -depth), Text = "", AutoButtonColor = false,
        ZIndex = holder.ZIndex + 1, Selectable = true,
    })
    Ui.corner(face, radius)
    Ui.stroke(face, C.line, 3)
    local sheen = Ui.gradient(face, ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 235, 235)),
        ColorSequenceKeypoint.new(0.52, Color3.fromRGB(205, 205, 210)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 185, 195)),
    }), nil, 90)
    local gloss = new("Frame", face, {
        Name = "Gloss", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78,
        Position = UDim2.new(0, 6, 0, 4), Size = UDim2.new(1, -12, 0.34, 0), ZIndex = face.ZIndex,
    })
    Ui.corner(gloss, radius - 4)
    local label = Ui.text(face, {
        name = "Text", text = fields.text or "", size = fields.textSize or 20, align = Enum.TextXAlignment.Center,
        color = fields.textColor or C.text, font = fields.font or Ui.fonts.ui, z = face.ZIndex + 1, outline = 2.5,
        scaled = fields.scaled,
    })
    if fields.icon then
        label.Text = fields.icon .. "  " .. (fields.text or "")
    end
    local object = {holder = holder, face = face, label = label, base = base, scale = scale, enabled = true, color = color, sheen = sheen}
    object.Activated = face.Activated
    local hovering = false
    local function settle()
        if not object.enabled then
            Ui.tween(scale, 0.12, {Scale = 1})
            return
        end
        Ui.tween(scale, 0.18, {Scale = hovering and 1.06 or 1}, Enum.EasingStyle.Back)
        Ui.tween(face, 0.08, {Position = UDim2.new()})
    end
    face.MouseEnter:Connect(function()
        hovering = true
        if object.enabled then hoverSound:Play() end
        settle()
    end)
    face.MouseLeave:Connect(function() hovering = false settle() end)
    face.MouseButton1Down:Connect(function()
        if not object.enabled then return end
        Ui.tween(scale, 0.06, {Scale = 0.95})
        Ui.tween(face, 0.06, {Position = UDim2.fromOffset(0, depth - 1)})
    end)
    face.MouseButton1Up:Connect(settle)
    face.Activated:Connect(function()
        if object.enabled then clickSound:Play() end
        settle()
    end)
    function object:setText(words)
        label.Text = fields.icon and (fields.icon .. "  " .. words) or words
    end
    function object:setColor(newColor)
        object.color = newColor
        face.BackgroundColor3 = object.enabled and newColor or C.dim
        base.BackgroundColor3 = Ui.darken(object.enabled and newColor or C.dim, 0.45)
    end
    function object:setEnabled(enabled)
        if object.enabled == enabled then return end
        object.enabled = enabled
        face.Interactable = enabled
        face.Active = enabled
        face.BackgroundColor3 = enabled and object.color or Color3.fromRGB(88, 82, 120)
        base.BackgroundColor3 = Ui.darken(face.BackgroundColor3, 0.45)
        label.TextTransparency = enabled and 0 or 0.35
        settle()
    end
    function object:setVisible(visible)
        holder.Visible = visible
    end
    return object
end

-- Small rounded pill for tags such as "STARTER" or "ROUND 2".
function Ui.pill(parent, fields)
    local frame = new("Frame", parent, {
        Name = fields.name or "Pill", BackgroundColor3 = fields.color or C.raised, Position = fields.position or UDim2.new(),
        Size = fields.dimensions or UDim2.fromOffset(110, 30), AnchorPoint = fields.anchor or Vector2.zero,
        ZIndex = fields.z or 1, AutomaticSize = fields.auto or Enum.AutomaticSize.None, LayoutOrder = fields.order or 0,
    })
    Ui.corner(frame, UDim.new(1, 0))
    Ui.stroke(frame, C.line, 2.5)
    local label = Ui.text(frame, {
        text = fields.text or "", size = fields.textSize or 15, align = Enum.TextXAlignment.Center,
        color = fields.textColor or C.text, z = frame.ZIndex + 1, auto = fields.auto,
    })
    if fields.auto then
        label.Size = UDim2.fromScale(0, 1)
        Ui.padding(frame, 0, 14)
    end
    return frame, label
end

-- Responsive layouts store their fitted scale in the "Fit" attribute so pops settle back to it.
function Ui.fit(object, value)
    object:SetAttribute("Fit", value)
    Ui.scale(object).Scale = value
end

-- Pops an element in with an overshoot.
function Ui.pop(object, from, time)
    local scale = Ui.scale(object)
    local fit = object:GetAttribute("Fit") or 1
    scale.Scale = (from or 0.6) * fit
    return Ui.tween(scale, time or 0.35, {Scale = fit}, Enum.EasingStyle.Back)
end

-- Quick horizontal shake for errors. Overlapping calls are ignored so the element never drifts.
function Ui.jolt(object, strength)
    if object:GetAttribute("Jolting") then return end
    object:SetAttribute("Jolting", true)
    local origin = object.Position
    task.spawn(function()
        for i = 1, 6 do
            local offset = (i % 2 == 0 and 1 or -1) * (strength or 8) * (1 - i / 7)
            object.Position = origin + UDim2.fromOffset(offset, 0)
            task.wait(0.03)
        end
        object.Position = origin
        object:SetAttribute("Jolting", nil)
    end)
end

-- Rotating rainbow gradient used on ready ultimates and the logo.
function Ui.shimmer(gradient, speed)
    task.spawn(function()
        while gradient.Parent do
            gradient.Rotation = (gradient.Rotation + (speed or 90) * task.wait()) % 360
        end
    end)
end

function Ui.headshot(image, userId)
    task.spawn(function()
        local ok, content = pcall(function()
            return game:GetService("Players"):GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
        end)
        if ok and image.Parent then image.Image = content end
    end)
end

return Ui
