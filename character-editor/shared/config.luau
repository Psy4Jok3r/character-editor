-- Settings. This file is also sent to the players: put nothing secret in here.
CE_CONFIG = {
    command = "character",      -- /character opens the editor
    language = "auto",          -- "auto": language of the game; or fixed: en de fr it es es-MX pt-BR pl ru ko zh-CN zh-TW ja
    open_on_first_join = false, -- true: new players without a saved character see the editor right away
    location = false,           -- false: the editor opens where the player stands. Fixed place: { x = 120.5, y = -340.2, z = 31.0, heading = 90 }
                                -- (stand there as an admin and type /characterspot: it gives you this line)
    location_return = true,     -- fixed place only: afterwards bring the player back to where they were
    restore_on_join = true,     -- put the saved character back on after joining and after death
    restore_delay_ms = 5000,    -- wait after loading (so that the resource "save" finishes first)
    slots = 6,                  -- save slots per player (kept on the player's PC)
    people_per_style = 2,       -- man and woman: this many people per style are read ONCE; the server keeps them for everyone
    gather_people = 10,         -- this many of them at a time (1 to 10)
    scan_people = 7,            -- only "Other characters": variants read per round (1 to 15)
    auto_rounds = 6,            -- only "Other characters": rounds at most (0 = never)
    preview_height = 0,         -- meters; adjust if the preview character floats or sinks in
    camera_side = -0.14,        -- moves the character sideways: smaller = further left, larger = further right
    start_light = 2,            -- light mood the editor opens with (2 = Studio, so you can see something at night)
    lights = {                  -- light moods in the editor; without colour the light of the surroundings stays
        { name = "Ambient" },
        { name = "Studio", colour = { 236, 244, 248 }, intensity = 4 },
        { name = "Warm", colour = { 255, 205, 150 }, intensity = 4 },
        { name = "Cool", colour = { 150, 200, 255 }, intensity = 4 },
    },
    default_model = "fbf1dae41545b75d",
    base = { m = "fbf1dae41545b75d", f = "6b13b6b43f959856" }, -- "Man" is Jason, "Woman" is Lucia
    most_styles = 4,            -- how many foreign styles a look may mix (more = changing takes longer)
    donor_distance = 40,        -- meters: how far away the characters stand that the clothing comes from
    others_wait = 8,            -- seconds of head start for other players to load the clothing before the change
    others_range = 500,         -- meters: clothing is kept ready for players within this range
    others_most = 8,            -- styles kept for other players at the same time, at most
    renew_for_joiners = true,   -- new players would otherwise see those nearby in default clothing; they are changed again briefly
}

-- Characters that clothing from CE_STYLES fits (checked in game: Jason and Lucia).
CE_HEROES = { ["fbf1dae41545b75d"] = "m", ["6b13b6b43f959856"] = "f" }

-- Wardrobe: each line is a street character whose clothing is on offer. Delete a line = style gone.
CE_STYLES = {
    m = {
        { "37e46824de0001a9", "Business" },      -- a_m_m_aa_corporate_formal_mixed_high_00
        { "f383e91505db5484", "Elegant" },       -- a_m_x_aa_daywearelegant_mixed_mixed_high_00
        { "667ac671eed6c152", "Country club" },  -- a_m_x_aa_daywearcountryclubcasual_mixed_mixed_high_00
        { "6f4a92e77592f563", "Everyday" },        -- a_m_x_aa_genpop_casual_mixed_mid_00
        { "d8ab84d6e479a62a", "Shopping" },      -- a_m_x_aa_shopping_mixed_mixed_high_00
        { "0323ea959daf6d5c", "Leisure" },      -- a_m_x_aa_activewear_casual_mixed_low_00
        { "2d0764b63ae0cb7e", "Streetwear" },    -- a_m_y_aa_streetwear_casual_mixed_mid_00
        { "e3a0f6a3a5986648", "Hypebeast" },     -- a_m_y_aa_hypebeast_casual_mixed_high_00
        { "2a183feb65e84a8c", "Hip-hop" },       -- a_m_y_aa_hiphop_casual_mixed_mid_00
        { "f1b508c8730603af", "Skater" },        -- a_m_y_aa_skatewear_casual_mixed_mid_00
        { "68c7e4e2f56ce1fc", "Hipster" },       -- a_m_y_aa_hipsterarty_casual_mixed_mid_00
        { "b2e0d4ce7c575834", "Nightlife" },      -- a_m_y_aa_localnightlife_casual_mixed_mid_00
        { "b197486ab760eb5d", "Rave" },          -- a_m_y_aa_raver_nightlife_mixed_mid_00
        { "4554dd7544d4916d", "Sport" },         -- a_m_x_aa_activewear_sport_mixed_mid_00
        { "22eac394b6342fa6", "Basketball" },    -- a_m_y_aa_basketball_sport_mixed_mid_00
        { "84a9f662acae3344", "Golf" },          -- a_m_x_aa_golfer_sport_mixed_mid_00
        { "0ba6fe494dc3d7f6", "Beach" },        -- a_m_x_aa_localbeachpop_mixed_mixed_mid_00
        { "00541a3823676e19", "Swim" },         -- a_m_x_aa_local_swim_mixed_mid_00
        { "a2efdcfd54060a34", "Yacht" },         -- a_m_x_aa_yachtwear_mixed_mixed_mid_00
        { "3276f5c8fe1c1571", "Biker" },         -- a_m_x_aa_motorcycleclassic_casual_mixed_mid_00
        { "b50ecc15b661fde5", "Outdoor" },       -- a_m_x_aa_hiker_casual_mixed_mid_00
        { "042b52bf761bde7f", "Hunting" },          -- a_m_x_aa_recreationalhunters_casual_mixed_mid_00
        { "7a6604249727b63f", "Tourist" },       -- a_m_x_aa_tourist_casual_mixed_low_00
        { "964e50d3f75b1144", "Trailer park" },   -- a_m_x_aa_trailerpark_mixed_mixed_low_00
    },
    f = {
        { "05fe32fb3876d61d", "Business" },      -- a_f_m_aa_corporate_formal_mixed_high_00
        { "14025792e77e3cf0", "Elegant" },       -- a_f_x_aa_daywearelegant_mixed_mixed_high_00
        { "33306c8f7a86f8f4", "Country club" },  -- a_f_x_aa_daywearcountryclubcasual_mixed_mixed_high_00
        { "359c45c3dc9c9e9c", "Everyday" },        -- a_f_x_aa_genpop_casual_mixed_mid_00
        { "bf16595f51750238", "Shopping" },      -- a_f_x_aa_shopping_mixed_mixed_high_00
        { "58130cfe9073cd8a", "Leisure" },      -- a_f_x_aa_activewear_casual_mixed_low_00
        { "da38b803052ade88", "Streetwear" },    -- a_f_y_aa_streetwear_casual_mixed_mid_00
        { "3e2b31c15c7bd04d", "Hypebeast" },     -- a_f_y_aa_hypebeast_casual_mixed_high_00
        { "09ba59df13c72376", "Hip-hop" },       -- a_f_y_aa_hiphop_casual_mixed_mid_00
        { "0fffdd3e009c810b", "Skater" },        -- a_f_y_aa_skatewear_casual_mixed_mid_00
        { "8c3e134c5c6799ee", "Hipster" },       -- a_f_y_aa_hipsterarty_casual_mixed_mid_00
        { "307fdbb5e2d7b09b", "Nightlife" },      -- a_f_y_aa_localnightlife_casual_mixed_mid_00
        { "2eba96a1a9ca9c32", "Rave" },          -- a_f_y_aa_raver_nightlife_mixed_mid_00
        { "71458d0b04b43be6", "Sport" },         -- a_f_x_aa_activewear_sport_mixed_mid_00
        { "3cc27ad79a486c74", "Basketball" },    -- a_f_y_aa_basketball_sport_mixed_mid_00
        { "8f1dd017599745f8", "Golf" },          -- a_f_x_aa_golfer_sport_mixed_mid_00
        { "c344fdf0550b8b3f", "Beach" },        -- a_f_x_aa_localbeachpop_mixed_mixed_mid_00
        { "a6ffe863ff226dff", "Swim" },         -- a_f_x_aa_local_swim_mixed_mid_00
        { "f445696978a971d6", "Yacht" },         -- a_f_x_aa_yachtwear_mixed_mixed_mid_00
        { "18d8649a7495b197", "Biker" },         -- a_f_x_aa_motorcycleclassic_casual_mixed_mid_00
        { "dd02db0f61e4bb6f", "Outdoor" },       -- a_f_x_aa_hiker_casual_mixed_mid_00
        { "dc7b96063b7de949", "Hunting" },          -- a_f_x_aa_recreationalhunters_casual_mixed_mid_00
        { "f6d07de836d2458b", "Tourist" },       -- a_f_x_aa_tourist_casual_mixed_low_00
        { "1d63da0dcfa98a51", "Trailer park" },   -- a_f_x_aa_trailerpark_mixed_mixed_low_00
    },
}

-- Name of the style if the character donor may supply clothing for model, otherwise nil.
function CE_STYLE_NAME(model, donor)
    for _, row in ipairs(CE_STYLES[CE_HEROES[model] or ""] or {}) do if row[1] == donor then return row[2] end end
    return nil
end

-- Sliders for the body shape: name in ped.shape, label, section
CE_SHAPE = {
    { "belly_fat", "Belly fat", "Belly and hips" }, { "belly_round", "Belly roundness", "Belly and hips" }, { "belly_muscle", "Abs", "Belly and hips" },
    { "love_handles", "Love handles", "Belly and hips" }, { "hip_width", "Hip width", "Belly and hips" }, { "hip_fat", "Hip fat", "Belly and hips" },
    { "butt_size", "Butt size", "Belly and hips" }, { "butt_muscle", "Butt muscles", "Belly and hips" },
    { "chest_fat", "Chest fat", "Upper body" }, { "chest_muscle", "Chest muscles", "Upper body" }, { "breast_size", "Bust", "Upper body" },
    { "back_fat", "Back fat", "Upper body" }, { "back_muscle", "Back muscles", "Upper body" },
    { "neck_fat", "Neck fat", "Upper body" }, { "neck_muscle", "Neck muscles", "Upper body" },
    { "shoulder_fat", "Shoulder fat", "Arms" }, { "shoulder_muscle", "Shoulder muscles", "Arms" }, { "upper_arm_fat", "Upper arm fat", "Arms" },
    { "biceps", "Biceps", "Arms" }, { "triceps", "Triceps", "Arms" }, { "forearm_fat", "Forearm fat", "Arms" }, { "forearm_muscle", "Forearm muscles", "Arms" },
    { "thigh_fat", "Thigh fat", "Legs" }, { "thigh_muscle", "Thigh muscles", "Legs" },
    { "calf_fat", "Calf fat", "Legs" }, { "calf_muscle", "Calf muscles", "Legs" },
}
CE_SHAPE_MOST = 1.5             -- largest value of a slider; the game itself limits it once more

-- Build with one click: fat and muscle, spread over all matching sliders. Can be fine-tuned afterwards.
CE_BUILDS = {
    { "Slim", -0.5, -0.3 }, { "Normal", 0, 0 }, { "Athletic", -0.3, 0.5 }, { "Muscular", -0.2, 1.2 },
    { "Sturdy", 0.5, 0.6 }, { "Curvy", 0.7, 0 }, { "Heavy", 1.3, 0 },
}

function CE_BUILD_SHAPE(index)
    local build = CE_BUILDS[index]
    if not build then return nil end
    local out = {}
    for _, row in ipairs(CE_SHAPE) do
        local name = row[1]
        if string.find(name, "_fat", 1, true) or name == "love_handles" then out[name] = build[2]
        elseif string.find(name, "muscle", 1, true) or name == "biceps" or name == "triceps" then out[name] = build[3]
        elseif name == "belly_round" then out[name] = math.max(0, build[2]) end
    end
    return out
end

-- Checks a body shape; returns a clean copy or nil.
function CE_CLEAN_SHAPE(raw)
    if type(raw) ~= "table" then return nil end
    local out, any = {}, false
    local function take(name, low, high, neutral)
        local v = raw[name]
        if type(v) == "number" and v == v then
            v = math.floor(math.max(low, math.min(high, v)) * 1000 + 0.5) / 1000
            if v ~= neutral then out[name] = v; any = true end
        end
    end
    for _, row in ipairs(CE_SHAPE) do take(row[1], -CE_SHAPE_MOST, CE_SHAPE_MOST, 0) end
    take("size", 0.942, 1.15, 1)
    if any then return out end
    return nil
end

-- Checks a collected item "item|category|0 or 1"; returns item, category, clothing or nil.
function CE_READ_PART(text)
    if type(text) ~= "string" or #text > 60 then return nil end
    local piece, category, clothes = string.match(text, "^([%x:]+)|([%w_]+)|([01])$")
    if not piece or #category > 32 then return nil end
    if not (string.find(piece, "^%x%x%x%x%x%x%x%x$") or string.find(piece, "^%x%x%x%x%x%x%x%x:%x%x%x%x%x%x%x%x$")) then return nil end
    return string.lower(piece), category, clothes == "1"
end

-- "m" or "f" if people (face, skin, outfit) of this character may be offered, otherwise nil.
function CE_PEOPLE_SEX(model)
    if type(model) ~= "string" then return nil end
    if CE_HEROES[model] then return CE_HEROES[model] end
    for hero, sex in pairs(CE_HEROES) do if CE_STYLE_NAME(hero, model) then return sex end end
    return nil
end

-- Checks a person that was read: list of "item|category|0 or 1" with head and body. Clean copy or nil.
function CE_CLEAN_PERSON(raw)
    if type(raw) ~= "table" then return nil end
    local out, seen, head, body = {}, {}, false, false
    for i, text in ipairs(raw) do
        if i > 64 then return nil end
        local piece, category, clothes = CE_READ_PART(text)
        if not piece or seen[string.sub(piece, 1, 8)] then return nil end
        seen[string.sub(piece, 1, 8)] = true
        if category == "378ad10c" then head = true elseif category == "bodyuppers" or category == "basetops" then body = true end
        out[i] = piece .. "|" .. category .. "|" .. (clothes and "1" or "0")
    end
    table.sort(out)
    return head and body and out or nil
end

local function is_hex(text, digits)
    return type(text) == "string" and #text == digits and string.find(text, "^%x+$") ~= nil
end

-- Checks the list of characters that clothing comes from; returns a copy or nil.
function CE_CLEAN_DONORS(model, raw)
    if type(raw) ~= "table" then return nil end
    local out, seen = {}, {}
    for i, donor in ipairs(raw) do
        if i > CE_CONFIG.most_styles or type(donor) ~= "string" or seen[donor] or not CE_STYLE_NAME(model, donor) then return nil end
        seen[donor] = true
        out[i] = donor
    end
    return #out > 0 and out or nil
end

-- Checks a look {model, preset?, pieces?, donors?, from?, shape?}. from[i] says which style in donors item i
-- comes from (0 = own item). Returns a clean copy, or nil and the reason.
function CE_CLEAN_LOOK(raw)
    if type(raw) ~= "table" then return nil, "No look" end
    if not is_hex(raw.model, 16) then return nil, "Invalid character" end
    local model = string.lower(raw.model)
    if not CE_MODELS[model] then return nil, "This character is not allowed here" end
    local out = { model = model, shape = CE_CLEAN_SHAPE(raw.shape) }
    if raw.pieces ~= nil then
        if type(raw.pieces) ~= "table" then return nil, "Invalid items" end
        local pieces, seen = {}, {}
        for i, piece in ipairs(raw.pieces) do
            if i > 64 then return nil, "Too many items" end
            if type(piece) ~= "string" then return nil, "Invalid item" end
            local base, state = string.sub(piece, 1, 8), string.sub(piece, 10)
            local plain = is_hex(piece, 8)
            local with_state = #piece == 17 and string.sub(piece, 9, 9) == ":" and is_hex(base, 8) and is_hex(state, 8)
            if not (plain or with_state) then return nil, "Invalid item" end
            base = string.lower(base)
            if seen[base] then return nil, "Duplicate item" end
            seen[base] = true
            pieces[#pieces + 1] = string.lower(piece)
        end
        if #pieces == 0 then return nil, "No items" end
        out.pieces = pieces
        if raw.donors ~= nil then
            local donors = CE_CLEAN_DONORS(model, raw.donors)
            if not donors then return nil, "This clothing style isn't allowed here" end
            if type(raw.from) ~= "table" then return nil, "Item source is missing" end
            local from = {}
            for i = 1, #pieces do
                local n = raw.from[i]
                if type(n) ~= "number" or n % 1 ~= 0 or n < 0 or n > #donors then return nil, "Item source is missing" end
                from[i] = n
            end
            out.donors, out.from = donors, from
        end
    elseif is_hex(raw.preset, 8) then
        out.preset = string.lower(raw.preset)
    else
        return nil, "Look is incomplete"
    end
    return out
end
