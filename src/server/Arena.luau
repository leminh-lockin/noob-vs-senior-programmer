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

local function addMap(name, center, floorColor, wallColor)
    local model = Instance.new("Model")
    model.Name = name
    local floor = part(model, "Floor", Vector3.new(56, 2, 38), center, floorColor)
    floor.Material = Enum.Material.Slate
    for _, side in {-1, 1} do
        part(model, "Side Wall", Vector3.new(2, 12, 38), center + Vector3.new(side * 28, 6, 0), wallColor)
        part(model, "End Wall", Vector3.new(56, 12, 2), center + Vector3.new(0, 6, side * 19), wallColor)
    end
    model.Parent = workspace
    return {model = model, center = center}
end

function Arena.build()
    local debugPit = addMap("Debug Pit", Vector3.zero, Color3.fromRGB(44, 54, 72), Color3.fromRGB(87, 104, 137))
    local stackYard = addMap("Stack Yard", Vector3.new(80, 0, 0), Color3.fromRGB(75, 55, 46), Color3.fromRGB(145, 97, 62))
    for _, side in {-1, 1} do
        local crate = part(stackYard.model, "Cover Crate", Vector3.new(7, 6, 6),
            stackYard.center + Vector3.new(side * 5, 4, side * 9), Color3.fromRGB(207, 146, 82))
        crate.Material = Enum.Material.WoodPlanks
    end

    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "Lobby Spawn"
    spawn.Size = Vector3.new(24, 1, 20)
    spawn.Position = Vector3.new(0, 2, 43)
    spawn.Anchored = true
    spawn.Duration = 0
    spawn.Neutral = true
    spawn.Parent = workspace

    return {debugPit, stackYard}, spawn
end

function Arena.place(map, character, slot)
    local x = slot == 1 and -12 or 12
    local position = map.center + Vector3.new(x, 5, 0)
    character:PivotTo(CFrame.lookAt(position, map.center + Vector3.new(-x, 5, 0)))
end

return Arena
