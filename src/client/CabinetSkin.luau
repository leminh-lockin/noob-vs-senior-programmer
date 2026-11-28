local AssetService = game:GetService("AssetService")
local Encoding = game:GetService("EncodingService")
local Tween = game:GetService("TweenService")
local art = require(script.Parent:WaitForChild("CabinetPixels"))

local CabinetSkin = {}
local textures = {}
local fallback = {
    panel = Color3.fromRGB(43, 27, 19),
    button = Color3.fromRGB(89, 50, 27),
    primary = Color3.fromRGB(226, 131, 43),
}

local function textureFor(kind)
    if textures[kind] == nil then
        local entry = art[kind]
        local ok, result = pcall(function()
            local image = assert(AssetService:CreateEditableImage({Size = entry.size}))
            local packed = Encoding:Base64Decode(buffer.fromstring(entry.rgba))
            local padded = Encoding:DecompressBuffer(packed, Enum.CompressionAlgorithm.Zstd)
            image:WritePixelsBuffer(Vector2.zero, entry.size, padded)
            return Content.fromObject(image)
        end)
        textures[kind] = ok and result or false
    end
    return textures[kind]
end

function CabinetSkin.apply(image, kind)
    local entry = art[kind]
    if not entry then return end
    image.ScaleType = kind == "hero" and Enum.ScaleType.Fit or Enum.ScaleType.Slice
    image.SliceCenter = entry.slice
    image.SliceScale = 0.7
    if entry.id then
        image.Image = "rbxassetid://" .. entry.id
    else
        local content = textureFor(kind)
        if content then
            image.ImageContent = content
        elseif fallback[kind] then
            image.BackgroundTransparency = 0
            image.BackgroundColor3 = fallback[kind]
            local line = Instance.new("UIStroke")
            line.Color = Color3.fromRGB(164, 102, 50)
            line.Parent = image
        end
    end
end

function CabinetSkin.decorateButton(button, plate, audio)
    local normal = Color3.new(1, 1, 1)
    local hover = Color3.fromRGB(255, 241, 211)
    local pressed = Color3.fromRGB(212, 170, 123)
    local original = plate.Position
    local active = nil
    local function animate(color, offset)
        if active then active:Cancel() end
        active = Tween:Create(plate, TweenInfo.new(0.09, Enum.EasingStyle.Quad), {
            ImageColor3 = color, Position = original + UDim2.fromOffset(0, offset),
        })
        active:Play()
    end
    button.MouseEnter:Connect(function() animate(hover, 0) end)
    button.MouseLeave:Connect(function() animate(normal, 0) end)
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            animate(pressed, 2)
        end
    end)
    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            animate(normal, 0)
        end
    end)
    button.Activated:Connect(function() audio:Play() end)
    button:GetPropertyChangedSignal("Visible"):Connect(function() plate.Visible = button.Visible end)
    button:GetPropertyChangedSignal("Position"):Connect(function()
        original = button.Position
        plate.Position = original
    end)
    button:GetPropertyChangedSignal("Size"):Connect(function() plate.Size = button.Size end)
end

return CabinetSkin
