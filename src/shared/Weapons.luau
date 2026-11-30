-- Weapons are earned in the coding race: the faster your Accepted submission, the better the weapon.
-- Every weapon tweaks Strike/Heavy and adds a signature skill on [T]. Nobody solving means bare fists.
local Weapons = {}

Weapons.order = {"Fists", "Hammer", "Blade", "Staff"}

Weapons.list = {
    Fists = {
        id = "Fists", name = "Bare Fists", tier = "BASIC", tierColor = Color3.fromRGB(150, 140, 190),
        color = Color3.fromRGB(245, 244, 255), icon = "FIST",
        Light = {damage = 0, range = 0}, Heavy = {damage = 0, range = 0, knockback = 1},
    },
    Hammer = {
        id = "Hammer", name = "Debug Hammer", tier = "RARE", tierColor = Color3.fromRGB(60, 160, 255),
        color = Color3.fromRGB(255, 140, 40), icon = "HMR",
        Light = {damage = 1, range = 1}, Heavy = {damage = 8, range = 1, knockback = 1.45},
        skill = {
            name = "Ground Slam", kind = "slam", pose = "Heavy", windup = 0.4, recovery = 0.9, cooldown = 7,
            damage = 16, range = 13, knockback = 55, lift = 26,
        },
    },
    Blade = {
        id = "Blade", name = "Lambda Blade", tier = "EPIC", tierColor = Color3.fromRGB(170, 90, 255),
        color = Color3.fromRGB(40, 225, 255), icon = "λ",
        Light = {damage = 4, range = 3}, Heavy = {damage = 3, range = 2, knockback = 1},
        skill = {
            name = "Lambda Lunge", kind = "lunge", pose = "Light", windup = 0.12, recovery = 0.7, cooldown = 6,
            damage = 17, range = 9, dash = 70, knockback = 35, lift = 6,
        },
    },
    Staff = {
        id = "Staff", name = "Recursion Staff", tier = "LEGENDARY", tierColor = Color3.fromRGB(255, 205, 50),
        color = Color3.fromRGB(255, 205, 50), icon = "f(f)",
        Light = {damage = 2, range = 4}, Heavy = {damage = 4, range = 3, knockback = 1.1},
        skill = {
            name = "Stack Overflow", kind = "bolts", pose = "Special", windup = 0.3, recovery = 0.8, cooldown = 7,
            damage = 6, range = 36, bolts = 3, spacing = 0.18, knockback = 12, lift = 3,
        },
    },
}

-- Solve-time ladder shown on the coding screen.
Weapons.ladder = {
    {seconds = 30, weapon = "Staff"},
    {seconds = 55, weapon = "Blade"},
    {seconds = math.huge, weapon = "Hammer"},
}

function Weapons.forSolveTime(seconds)
    if not seconds then return "Fists" end
    for _, step in Weapons.ladder do
        if seconds <= step.seconds then return step.weapon end
    end
    return "Hammer"
end

function Weapons.get(id)
    return Weapons.list[id] or Weapons.list.Fists
end

return Weapons
