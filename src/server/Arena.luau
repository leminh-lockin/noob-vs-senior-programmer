local Arena = {}

local function part(parent, name, size, position, color)
    local block = Instance.new("Part")
    block.Name = name
    block.Size = size
    block.Position = position
    block.Color = color
    block.Anchored = true
    block.Parent = parent
    return block
end

function Arena.build()
    local model = Instance.new("Model")
    model.Name = "Debug Pit"
    local floor = part(model, "Floor", Vector3.new(56, 2, 38), Vector3.zero, Color3.fromRGB(44, 54, 72))
    floor.Material = Enum.Material.Slate

    local wall = Color3.fromRGB(87, 104, 137)
    for _, side in {-1, 1} do
        part(model, "Side Wall", Vector3.new(2, 12, 38), Vector3.new(side * 28, 6, 0), wall)
        part(model, "End Wall", Vector3.new(56, 12, 2), Vector3.new(0, 6, side * 19), wall)
    end

    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "Lobby Spawn"
    spawn.Size = Vector3.new(24, 1, 20)
    spawn.Position = Vector3.new(0, 2, 43)
    spawn.Anchored = true
    spawn.Duration = 0
    spawn.Neutral = true
    spawn.Parent = model

    model.Parent = workspace
    return model
end

function Arena.place(character, slot)
    local x = slot == 1 and -12 or 12
    local position = Vector3.new(x, 5, 0)
    character:PivotTo(CFrame.lookAt(position, Vector3.new(-x, 5, 0)))
end

return Arena
