local Editor = {}
local keywords = {}
for word in ("and break continue def elif else False for if in is None not or pass return True while"):split(" ") do
    keywords[word] = true
end
local function escape(text)
    return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function Editor.highlight(source)
    local parts = {}
    local i = 1
    while i <= #source do
        local char = source:sub(i, i)
        local token = source:match("^[_%a][_%w]*", i) or source:match("^%d+%.?%d*", i)
        local color
        if token then
            color = keywords[token] and "#ca9dff" or token:match("^%d") and "#ffbf81"
        elseif char == "#" then
            token = source:match("^[^\n]*", i)
            color = "#8293b8"
        elseif char == '"' or char == "'" then
            local ending = source:find(char, i + 1, true)
            local newline = source:find("\n", i + 1, true)
            if ending and (not newline or ending < newline) then
                token = source:sub(i, ending)
                color = "#85e6a7"
            end
        end
        token = token or char
        local rich = escape(token)
        table.insert(parts, color and ('<font color="' .. color .. '">' .. rich .. "</font>") or rich)
        i += #token
    end
    return table.concat(parts)
end

return Editor
