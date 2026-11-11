local QuestionBank = require(script.Parent.QuestionBank)

local Quiz = {}
local random = Random.new()

function Quiz.choose(fighter, difficulty)
    if fighter.question or (difficulty ~= "Easy" and difficulty ~= "Medium") then
        return false
    end
    local question = QuestionBank.GetRandom(difficulty, fighter.usedQuestions, random)
    if not question then
        return false
    end
    fighter.question = question
    fighter.usedQuestions[question.id] = true
    fighter.prompt = QuestionBank.ToClientPayload(question)
    return true
end

function Quiz.answer(fighter, choice)
    local question = fighter.question
    if not question or fighter.answered or type(choice) ~= "number" or question.choices[choice] == nil then
        return false
    end
    fighter.answered = true
    if choice == question.correctIndex then
        fighter.skill = question.difficulty
    end
    fighter.feedback = question.explanation
    return true
end

return Quiz
