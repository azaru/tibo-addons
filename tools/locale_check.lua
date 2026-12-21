-- Checks an addon's Spanish against the texts its code reads, for an addon whose Locale.lua makes ns.L as
-- TiboHekiliPacks' does: the English sentence is its own key, and one block sets the Spanish for esES and esMX.
-- The keys are every L["..."] in the addon's .lua files but Locale.lua and those under tools/, tmp/, dist/ and docs/,
-- each string read as Lua reads it, string literals joined with ".." taken as one key. The Spanish is what
-- Locale.lua puts in ns.L itself (not what its metatable answers), loaded with TiboKit.Language() and GetLocale
-- answering "esES", then "esMX" (the language chosen, else the client's: TiboKit's). One line per problem:
--   a key the code uses that has no Spanish (esES);
--   a Spanish entry whose key the code never uses;
--   a translation whose placeholders (%s, %d, %.1f, %%, ...) are not its key's, in the same order;
--   a key esMX gets another text for than esES, or none: the file is meant to give both the same.
-- An L[...] whose key is not a literal is counted, not checked. The last line counts what was read.
--
-- Usage, from the repository root (needs LuaJIT or Lua 5.1):
--   luajit tools/locale_check.lua <addon folder>
--
-- Exits 0 when clean, 1 on a problem, 2 on a wrong command, and 77 with the reason on its last line, a skip for
-- tools/check.sh, when the addon has no Locale.lua or keeps its languages in Locales/ (TiboRoleBind, which its own
-- tools/test.lua checks).

local SKIP = 77

local function Usage(reason)
    if reason then
        io.stderr:write("locale_check: " .. reason .. "\n")
    end
    io.stderr:write("usage: luajit tools/locale_check.lua <addon folder>\n")
    os.exit(2)
end

local function Read(path)
    local file = io.open(path, "rb")
    if not file then
        return nil
    end
    local text = file:read("*a")
    file:close()
    return text
end

local folder = arg[1]
if not folder or arg[2] then
    Usage()
end
folder = folder:gsub("/+$", "")
local name = folder:match("[^/]+$")
if not name or not Read(folder .. "/" .. name .. ".toc") then
    Usage(folder .. " is not an addon folder (no " .. tostring(name) .. ".toc in it)")
end
if not Read(folder .. "/Locale.lua") then
    print(name .. " has no Locale.lua")
    os.exit(SKIP)
end

-- The addon's .lua files, relative to its folder, sorted: { "Core.lua", "Data/Items.lua", ... }.
local files = {}
local pipe = assert(io.popen("cd '" .. folder:gsub("'", "'\\''") .. "' && find . \\( -path ./tools -o -path ./tmp"
    .. " -o -path ./dist -o -path ./docs \\) -prune -o -type f -name '*.lua' -print | LC_ALL=C sort"))
for path in pipe:lines() do
    files[#files + 1] = path:gsub("^%./", "")
end
pipe:close()
for _, path in ipairs(files) do
    if path:find("^Locales/") then
        print(name .. " keeps its languages in Locales/, which its own test checks")
        os.exit(SKIP)
    end
end

-- Reading the code -----------------------------------------------------------

-- The tokens of Lua source, comments and spaces left out: { kind = "string" | "name" | "other", text = its source,
-- line = the line it starts on }. A name token also holds numbers; an "other" is one character, or ".." or "...".
local function Tokens(source)
    local tokens, i, line = {}, 1, 1
    local function Take(kind, last)
        local text = source:sub(i, last)
        if kind then
            tokens[#tokens + 1] = { kind = kind, text = text, line = line }
        end
        line = line + select(2, text:gsub("\n", ""))
        i = last + 1
    end
    while i <= #source do
        local c = source:sub(i, i)
        local level = source:match("^%-%-%[(=*)%[", i)
        if level then
            Take(nil, select(2, source:find("]" .. level .. "]", i, true)) or #source)
        elseif source:find("^%-%-", i) then
            Take(nil, (source:find("\n", i, true) or #source + 1) - 1)
        elseif source:find("^%[=*%[", i) then
            level = source:match("^%[(=*)%[", i)
            Take("string", select(2, source:find("]" .. level .. "]", i, true)) or #source)
        elseif c == '"' or c == "'" then
            local j = i + 1
            while j <= #source do
                local d = source:sub(j, j)
                if d == "\\" then
                    j = j + 2
                elseif d == c or d == "\n" then
                    break
                else
                    j = j + 1
                end
            end
            Take("string", j)
        elseif c:find("%s") then
            Take(nil, select(2, source:find("^%s+", i)))
        elseif c:find("[%w_]") then
            Take("name", select(2, source:find("^[%w_]+", i)))
        else
            Take("other", select(2, source:find("^%.%.%.?", i)) or i)
        end
    end
    return tokens
end

-- Calls `See(key, line)` for each L["..."] of `tokens` whose key is string literals (one, or several joined with
-- ".."), the key read by Lua itself. Returns how many L[...] have another key.
local function Uses(tokens, path, See)
    local others = 0
    for t = 1, #tokens - 1 do
        if tokens[t].kind == "name" and tokens[t].text == "L" and tokens[t + 1].text == "[" then
            -- The key's tokens run from t + 2 to the "]" that closes t + 1.
            local depth, k, parts, literal = 1, t + 2, {}, true
            while k <= #tokens do
                local token = tokens[k]
                if token.kind == "other" then
                    if token.text == "[" or token.text == "(" or token.text == "{" then
                        depth = depth + 1
                    elseif token.text == "]" or token.text == ")" or token.text == "}" then
                        depth = depth - 1
                        if depth == 0 then
                            break
                        end
                    end
                end
                if (k - t) % 2 == 0 then
                    literal = literal and token.kind == "string"
                    parts[#parts + 1] = token.text
                else
                    literal = literal and token.text == ".."
                end
                k = k + 1
            end
            if literal and (k - t) % 2 == 1 then
                local chunk = assert(loadstring("return " .. table.concat(parts, " .. "), "=" .. path))
                See(chunk(), tokens[t].line)
            else
                others = others + 1
            end
        end
    end
    return others
end

-- The keys the code uses, in the order first seen: { key, ... }, and where: { [key] = "UI.lua:42" }.
local used, usedOrder, others = {}, {}, 0
for _, path in ipairs(files) do
    if path ~= "Locale.lua" then
        others = others + Uses(Tokens(Read(folder .. "/" .. path)), path, function(key, line)
            if not used[key] then
                used[key] = path .. ":" .. line
                usedOrder[#usedOrder + 1] = key
            end
        end)
    end
end

-- Where Locale.lua sets each key: { [key] = line }.
local defined = {}
Uses(Tokens(Read(folder .. "/Locale.lua")), "Locale.lua", function(key, line)
    defined[key] = defined[key] or line
end)

-- Reporting -------------------------------------------------------------------

local problems = 0
local function Problem(where, text)
    print(folder .. "/" .. where .. ": " .. text)
    problems = problems + 1
end

local function Quote(text)
    if text == nil then
        return "nothing"
    end
    return '"' .. tostring(text):gsub('[%c"\\]', function(c)
        if c == "\n" then
            return "\\n"
        elseif c == '"' or c == "\\" then
            return "\\" .. c
        end
        return "\\" .. c:byte()
    end) .. '"'
end

local function InLocale(key)
    return defined[key] and "Locale.lua:" .. defined[key] or "Locale.lua"
end

-- The texts ns.L holds itself once Locale.lua has run in language `locale` (TiboKit.Language's, a stand-in for the
-- kit, and the client's): { [key] = text }; nil and the error when it fails.
local function Texts(locale)
    local chunk, err = loadfile(folder .. "/Locale.lua")
    if not chunk then
        return nil, err
    end
    local function Locale() return locale end
    setfenv(chunk, setmetatable({ GetLocale = Locale, TiboKit = { Language = Locale } }, { __index = _G }))
    local ns = {}
    local ok, failure = pcall(chunk, name, ns)
    if not ok then
        return nil, failure
    elseif type(ns.L) ~= "table" then
        return nil, "it makes no ns.L"
    end
    local texts = {}
    for key, text in pairs(ns.L) do
        texts[key] = text
    end
    return texts
end

-- The format specifiers of `text` in order, as string.format reads them: { "%s", "%.1f", "%%" }; a "%" that
-- starts none is listed alone. The space flag is left out, so that a "%" in prose ("% of", "% del") stays a "%".
local function Placeholders(text)
    local found, i = {}, 1
    while true do
        local first = text:find("%", i, true)
        if not first then
            return found
        end
        local spec = text:match("^%%%%", first) or text:match("^%%[-+#0]*%d*%.?%d*[aAcdeEfgGioqsuxX]", first) or "%"
        found[#found + 1] = spec
        i = first + #spec
    end
end

-- Keys in Locale.lua's order, then by name.
local function Sorted(...)
    local keys, seen = {}, {}
    for _, texts in ipairs({ ... }) do
        for key in pairs(texts) do
            if not seen[key] then
                seen[key] = true
                keys[#keys + 1] = key
            end
        end
    end
    table.sort(keys, function(a, b)
        local la, lb = defined[a] or math.huge, defined[b] or math.huge
        if la ~= lb then
            return la < lb
        end
        return tostring(a) < tostring(b)
    end)
    return keys
end

local spanish, err = Texts("esES")
if not spanish then
    Problem("Locale.lua", "fails on an esES client: " .. tostring(err))
    os.exit(1)
end
local mexican
mexican, err = Texts("esMX")
if not mexican then
    Problem("Locale.lua", "fails on an esMX client: " .. tostring(err))
    mexican = spanish
end

for _, key in ipairs(usedOrder) do
    if spanish[key] == nil then
        Problem(used[key], "no Spanish for " .. Quote(key))
    end
end

local entries = Sorted(spanish)
for _, key in ipairs(entries) do
    if not used[key] then
        Problem(InLocale(key), "Spanish for " .. Quote(key) .. ", a key the code never uses")
    end
    if type(key) == "string" and type(spanish[key]) == "string" then
        local wanted = table.concat(Placeholders(key), " ")
        local got = table.concat(Placeholders(spanish[key]), " ")
        if got ~= wanted then
            Problem(InLocale(key), ("the Spanish of %s has placeholders [%s] where its key has [%s]")
                :format(Quote(key), got, wanted))
        end
    end
end

for _, key in ipairs(Sorted(spanish, mexican)) do
    if spanish[key] ~= mexican[key] then
        Problem(InLocale(key), ("esMX gets %s for %s, esES %s"):format(Quote(mexican[key]), Quote(key),
            Quote(spanish[key])))
    end
end

print(("%s: %d keys used, %d Spanish entries, %d L[...] whose key is not a literal (not checked), %d problems")
    :format(name, #usedOrder, #entries, others, problems))
os.exit(problems > 0 and 1 or 0)
