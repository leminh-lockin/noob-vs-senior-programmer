local GameConfig = {
    STARTING_HP = 100,
    CHOOSE_SECONDS = 10,
    QUIZ_SECONDS = 25,
    COMBAT_SECONDS = 45,
    MAX_ROUNDS = 5,
    RESULT_SECONDS = 8,
    SKILLS = {
        Easy = {name = "Double Slap", damage = 15, range = 12, color = Color3.fromRGB(80, 230, 165)},
        Medium = {name = "Divide by Two", damage = 28, range = 16, color = Color3.fromRGB(255, 160, 85)},
    },
}

return GameConfig
