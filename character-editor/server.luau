-- Character editor, server: checks and saves the active character, shares body shapes.
local shapes = {}     -- player id -> body shape
local next_save = {}  -- player id -> earliest next time to save
local next_hello = {}

local donors_of = {}   -- player id -> characters their clothing comes from
local cast_sent = {}   -- player id -> list sent last
local renewed = {}     -- player id -> when they last changed again for a new player
local joined = {}      -- player id -> true once they have loaded the others' clothing

local function look_key(p) return "look:" .. p.key end

local function set_shape(id, shape)
    if shape == nil and shapes[id] == nil then return end
    shapes[id] = shape
    net.emit(-1, "chared:shape", id, shape or false)
end

----------------------------------------------------------------------------------------------------
-- Foreign clothing: a game only knows it while a character it belongs to is standing there. So every
-- player learns in advance which characters they need for the people nearby.

-- Who else wears foreign clothing and is close enough, nearest first.
local function dressed_near(id)
    local own, out = player(id), {}
    for _, p in ipairs(players()) do
        if p.id ~= id and donors_of[p.id] then
            local gap = 0                               -- without a position rather load too much than too little
            if own and own.pos and p.pos then
                gap = math.sqrt((own.pos.x - p.pos.x) ^ 2 + (own.pos.y - p.pos.y) ^ 2)
            end
            if gap <= CE_CONFIG.others_range then out[#out + 1] = { id = p.id, gap = gap } end
        end
    end
    table.sort(out, function(a, b) if a.gap ~= b.gap then return a.gap < b.gap end return a.id < b.id end)
    return out
end

local function update_cast()
    for _, p in ipairs(players()) do
        local list, seen = {}, {}
        for _, near in ipairs(dressed_near(p.id)) do
            for _, donor in ipairs(donors_of[near.id]) do
                if not seen[donor] and #list < CE_CONFIG.others_most then seen[donor] = true; list[#list + 1] = donor end
            end
        end
        table.sort(list)
        local text = table.concat(list, ",")
        if (cast_sent[p.id] or "") ~= text then
            cast_sent[p.id] = text
            net.emit(p.id, "chared:cast", list)
        end
    end
end

set_interval(2000, update_cast)

local next_dress, next_ready = {}, {}

-- Shortly before changing: gives the others time to load the clothing.
net.on("chared:dress", function(sender, model, raw)
    if now() < (next_dress[sender] or 0) then return end
    next_dress[sender] = now() + 1
    donors_of[sender] = type(model) == "string" and CE_CLEAN_DONORS(model, raw) or nil
    update_cast()
end)

-- A new player has now loaded the clothing of those nearby, but mostly built their characters without it.
net.on("chared:cast_ready", function(sender)
    if now() < (next_ready[sender] or 0) or joined[sender] then return end
    next_ready[sender], joined[sender] = now() + 5, true
    if not CE_CONFIG.renew_for_joiners then return end
    for _, near in ipairs(dressed_near(sender)) do
        if now() >= (renewed[near.id] or 0) then
            renewed[near.id] = now() + 60
            net.emit(near.id, "chared:renew")
        end
    end
end)

local function answer(id, text)
    if id == 0 then print(text) else net.emit(id, "chared:note", text) end
end

----------------------------------------------------------------------------------------------------
-- Characters of the players

net.on("chared:hello", function(sender)
    local p = player(sender)
    if not p or not p.key then return end
    if now() < (next_hello[sender] or 0) then return end
    next_hello[sender] = now() + 2

    -- Check saved data again: the list of models may have changed.
    local look = CE_CLEAN_LOOK(store.get(look_key(p)))
    local list = {}
    for id, shape in pairs(shapes) do
        if id ~= sender then list[#list + 1] = { id = id, shape = shape } end
    end
    net.emit(sender, "chared:state", look or false, list)
    if look then set_shape(sender, look.shape) end
    -- The new player is about to get dressed: the others load the clothing right now.
    donors_of[sender] = look and look.donors or nil
    cast_sent[sender], joined[sender] = nil, nil
    update_cast()
end)

net.on("chared:save", function(sender, raw)
    local p = player(sender)
    if not p or not p.key then return end
    if now() < (next_save[sender] or 0) then
        return net.emit(sender, "chared:saved", false, "Please wait a moment")
    end
    next_save[sender] = now() + 2

    local look, why = CE_CLEAN_LOOK(raw)
    if not look then return net.emit(sender, "chared:saved", false, why) end
    local ok, err = pcall(store.set, look_key(p), look)
    if not ok then
        print("Saving failed:", err)
        return net.emit(sender, "chared:saved", false, "The server could not save")
    end
    set_shape(sender, look.shape)
    donors_of[sender] = look.donors
    update_cast()
    net.emit(sender, "chared:saved", true)
end)

net.on("chared:clear", function(sender)
    local p = player(sender)
    if not p or not p.key then return end
    if now() < (next_save[sender] or 0) then
        return net.emit(sender, "chared:saved", false, "Please wait a moment")
    end
    next_save[sender] = now() + 2
    local ok = pcall(store.set, look_key(p), nil)
    set_shape(sender, nil)
    donors_of[sender] = nil
    update_cast()
    net.emit(sender, "chared:saved", ok, "The server could not save")
end)

-- Collected items per character, for all players. What a player reports is only checked for its form; whether the
-- item really exists is checked by each game itself before it shows up in the editor.
local MOST_PARTS = 600
local next_parts, next_ask = {}, {}

net.on("chared:parts_get", function(sender, model)
    if type(model) ~= "string" or not CE_MODELS[model] or now() < (next_ask[sender] or 0) then return end
    next_ask[sender] = now() + 0.3
    local list = store.get("parts:" .. model)
    if list then net.emit(sender, "chared:parts", model, list) end
end)

net.on("chared:parts_add", function(sender, model, raw)
    if type(model) ~= "string" or not CE_MODELS[model] or type(raw) ~= "table" then return end
    if now() < (next_parts[sender] or 0) then return end
    next_parts[sender] = now() + 0.5
    local list, seen, grown = store.get("parts:" .. model) or {}, {}, false
    for _, text in ipairs(list) do seen[string.sub(text, 1, 8)] = true end
    for i, text in ipairs(raw) do
        if i > 60 or #list >= MOST_PARTS then break end
        local piece, category, clothes = CE_READ_PART(text)
        if piece and not seen[string.sub(piece, 1, 8)] then
            seen[string.sub(piece, 1, 8)] = true
            list[#list + 1] = piece .. "|" .. category .. "|" .. (clothes and "1" or "0")
            grown = true
        end
    end
    if grown then
        local ok, err = pcall(store.set, "parts:" .. model, list)
        if not ok then print("Items not saved:", err) end
    end
end)

-- People to choose from (face, skin, outfit): read once from one player's game, then saved for everyone.
local next_people, next_person = {}, {}

-- People that were read again come first, otherwise the supplied ones from people.luau count.
local function people_of(model)
    return store.get("people:" .. model) or (CE_PEOPLE or {})[model]
end

local function people_models(sex)
    local out = {}
    for hero, s in pairs(CE_HEROES) do if s == sex then out[1] = hero end end
    for _, row in ipairs(CE_STYLES[sex]) do out[#out + 1] = row[1] end
    return out
end

net.on("chared:people_get", function(sender, sex)
    if (sex ~= "m" and sex ~= "f") or now() < (next_people[sender] or 0) then return end
    next_people[sender] = now() + 1
    for _, model in ipairs(people_models(sex)) do
        local list = people_of(model)
        local full = store.get("people_full:" .. model) == true
        if list or full then net.emit(sender, "chared:people", model, list or {}, full) end
    end
    net.emit(sender, "chared:people_done", sex)
end)

net.on("chared:people_add", function(sender, model, raw)
    if not CE_PEOPLE_SEX(model) or now() < (next_person[sender] or 0) then return end
    next_person[sender] = now() + 0.3
    local person = CE_CLEAN_PERSON(raw)
    if not person then return end
    local list = people_of(model) or {}
    if #list >= (CE_HEROES[model] and 1 or CE_CONFIG.people_per_style) then return end
    local sig = table.concat(person, ",")
    for _, other in ipairs(list) do if table.concat(other, ",") == sig then return end end
    list[#list + 1] = person
    local ok, err = pcall(store.set, "people:" .. model, list)
    if not ok then print("Person not saved:", err) end
end)

-- This character brings nobody new even after several tries: never search there again.
net.on("chared:people_full", function(sender, models)
    if type(models) ~= "table" then return end
    for i, model in ipairs(models) do
        if i > 30 then break end
        if CE_PEOPLE_SEX(model) and not store.get("people_full:" .. model) then pcall(store.set, "people_full:" .. model, true) end
    end
end)

-- The line for "location" in shared/config.luau: where this admin stands and looks right now
register_command("characterspot", function(source)
    if not is_admin(source) then return end
    local p = source ~= 0 and player(source)
    if not p or not p.pos then return answer(source, "Type /characterspot in the game, at the place you want") end
    local line = string.format("location = { x = %.2f, y = %.2f, z = %.2f, heading = %.0f },", p.pos.x, p.pos.y, p.pos.z, (p.heading or 0) % 360)
    print("Character editor, for shared/config.luau: " .. line)
    answer(source, line)
end, { restricted = true, help = "Shows this place as the location setting of the character editor", usage = "/characterspot" })

register_command("resetpeople", function(source, args)
    if not is_admin(source) then return end
    local sex = ({ man = "m", woman = "f" })[args[1] or ""]
    if not sex then return answer(source, "Usage: /resetpeople man or /resetpeople woman") end
    for _, model in ipairs(people_models(sex)) do
        pcall(store.set, "people:" .. model, {})      -- empty instead of gone: otherwise the supplied ones would come back
        pcall(store.set, "people_full:" .. model, nil)
    end
    net.emit(-1, "chared:people_reset", sex)
    answer(source, "Faces and outfits will be read again the next time the editor is opened")
end, { restricted = true, help = "Reads the faces and outfits of the character editor again", usage = "/resetpeople man|woman", complete = { "man", "woman" } })

on("player_left", function(p)
    next_people[p.id], next_person[p.id] = nil, nil
    next_parts[p.id], next_ask[p.id], next_dress[p.id], next_ready[p.id] = nil, nil, nil, nil
    donors_of[p.id], cast_sent[p.id], renewed[p.id], joined[p.id] = nil, nil, nil, nil
    set_shape(p.id, nil)
    next_save[p.id] = nil
    next_hello[p.id] = nil
end)
