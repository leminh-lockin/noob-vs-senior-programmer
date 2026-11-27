return {
    STARTING_HP = 100,
    CODE_SECONDS = 100,
    GRACE_SECONDS = 12,
    SETTLE_SECONDS = 11,
    READY_SECONDS = 3.4,
    COMBAT_SECONDS = 38,
    ROUND_SECONDS = 5,
    MAX_ROUNDS = 3,
    RESULTS_SECONDS = 14,
    DASH_COOLDOWN = 2,
    BLOCK_COOLDOWN = 1.55,
    ATTACKS = {
        Light = {name = "Quick Strike", damage = 9, range = 8, recovery = 0.45, windup = 0.07, knockback = 10},
        Heavy = {name = "Breaker", damage = 19, range = 11, recovery = 1.15, windup = 0.32, knockback = 42},
        Special = {name = "Overclock", damage = 30, range = 15, recovery = 1.45, windup = 0.45, knockback = 70},
    },
    -- Session rewards. Coins and XP are cosmetic progression only and never change combat stats.
    REWARDS = {
        roundWin = {xp = 40, coins = 15},
        duelWin = {xp = 120, coins = 50},
        duelLoss = {xp = 45, coins = 12},
        firstAccepted = {xp = 60, coins = 20},
        knockout = {xp = 25, coins = 10},
        practiceSolve = {xp = 50, coins = 15},
    },
    XP_PER_LEVEL = 200,
}
