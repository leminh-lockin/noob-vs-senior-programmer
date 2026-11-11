local Http = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Judge = {}

function Judge.evaluate(problem, code, samples)
    local endpoint = script:GetAttribute("Endpoint")
    if not endpoint and RunService:IsStudio() then
        endpoint = "http://127.0.0.1:3782/judge"
    end
    if not endpoint then
        return {verdict = "Judge unavailable"}
    end
    local ok, result = pcall(function()
        local response = Http:RequestAsync({
            Url = endpoint,
            Method = "POST",
            Headers = {["Content-Type"] = "application/json"},
            Body = Http:JSONEncode({problem = problem, code = code, samples = samples}),
        })
        local decoded = Http:JSONDecode(response.Body)
        assert(type(decoded.verdict) == "string")
        return decoded
    end)
    return ok and result or {verdict = "Judge unavailable"}
end

return Judge
