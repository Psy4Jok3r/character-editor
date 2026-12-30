-- Character editor, client: preview character, camera, items, applying, restoring.
local CFG = CE_CONFIG

-- These categories may be empty. Everything else can only be swapped, never taken off.
local OPTIONAL = {}
for _, name in ipairs({
    "hats", "helmets", "masks", "shades", "goggles", "headphones", "haircaps", "hairaccessories",
    "bandanas", "neckwear", "necklaces", "rings", "watches", "piercings", "bracelets", "badges",
    "pins", "patches", "beltbuckles", "suspenders", "gloves", "holsters", "shoulderholsters",
    "legholsters", "backpacks", "handbags", "dufflebags", "slings", "armortorso", "armorarm", "armorleg",
}) do OPTIONAL[name] = true end
local BODY_LAYERS = { basetops = true, basebottoms = true, bodyuppers = true, bodylowers = true }

local VIEWS = { -- height above the ground, distance
    full = { 0.95, 3.1 }, face = { 1.62, 0.95 }, upper = { 1.3, 1.7 }, legs = { 0.5, 1.8 }, feet = { 0.15, 1.2 },
}

local open = false
local tab = "model"
local spot                    -- {x, y, z, heading}: where the player and the preview stand
local cam = { angle = 0, zoom = 1, view = "full" }
local look                    -- current look: {model, preset, parts = {{piece, category, clothes}}, left, custom}
local good                    -- last look that really stood there
local undo, redo = {}, {}
local remembered = false       -- true: the last step added an entry to undo
local lamp = 1                 -- light mood (index in CE_CONFIG.lights)
local pool                    -- collected items of the current character
local pools = {}              -- character -> pool, as long as the game runs
local shared = {}             -- character -> items known from the server (true = requested)
local outbox = {}             -- new items for the server: {character, text}
local want                    -- what peds.place should place next
local placed                  -- what was placed last
local last_place = -10
local shape = {}              -- body shape in the editor
local shape_ok = false
local saved                   -- look confirmed by the server
local applied                 -- {model, key}: what was put on in this session
local job                     -- change in progress
local busy_text = false
local bases = CFG.base        -- base characters {m, f}
local style                   -- character whose clothing is on offer; nil = own clothing
local style_at                -- since when it stands there
local others = {}             -- characters whose clothing nearby players wear
local stage_rows = {}         -- what peds.place accepted last
local spots, anchor = {}, nil -- fixed places of the background characters
local people = {}             -- sex -> people to choose from, see crowd()
local people_shown            -- for which sex the interface already has the selection
local people_out = {}         -- newly read people for the server: {character, texts}
local cast_since, cast_told   -- to tell the server that their clothing is loaded

local function my_id() local m = me(); return m and m.id end

local function copy(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for k, v in pairs(value) do out[k] = copy(v) end
    return out
end

local function hex(text, digits)
    if type(text) ~= "string" then return nil end
    text = string.gsub(string.lower(text), "^0x", "")
    if #text > digits or not string.find(text, "^%x+$") then return nil end
    return string.rep("0", digits - #text) .. text
end

local function base_of(piece) return string.sub(piece, 1, 8) end

-- Head and skin of the same person always match. A head on someone else's skin only fits sometimes (seen in the game).
local HEAD = { ["378ad10c"] = "heads", ["ea24b45e"] = "eyes", ["96edae5c"] = "teeth", ["864b03ae"] = "hair", ["44d2709f"] = "beard", ["de72533b"] = "eyelashes", ["38b84c7d"] = "hairstrands" }
local SKIN = "2b7f9bc8"
local function is_skin(part) return not part.clothes and (BODY_LAYERS[part.category] == true or hex(part.category, 8) == SKIN) end
local function is_head(part) return HEAD[hex(part.category, 8) or ""] ~= nil end
-- Can be swapped alone: hair, beard and skin tone. The tone is its own item and, going by pictures from the game, colors the face.
local LOOSE = { ["864b03ae"] = true, ["44d2709f"] = true, [SKIN] = true }

local function skin_parts(parts)
    local out = {}
    for _, part in ipairs(parts) do if is_skin(part) then out[#out + 1] = part end end
    return out
end

local function face_parts(parts)
    local out = {}
    for _, part in ipairs(parts) do if is_skin(part) or is_head(part) then out[#out + 1] = part end end
    return out
end

local function say(kind, text, ...)
    text = CE_T(text, ...)
    if open then SendNUIMessage({ action = "toast", kind = kind, text = text }) else ui.notify(text) end
end

----------------------------------------------------------------------------------------------------
-- Background characters: the game only knows an item while a character it belongs to is standing there.

local function clear_stage()
    peds.clear()
    stage_rows, last_place = {}, now()
end

local function place(list)
    local ok, done, why = pcall(peds.place, list)
    last_place = now()
    if ok and done then stage_rows = list end
    return ok, done, why
end

-- Every character keeps its place, so it is not rebuilt on every click. Far away, behind the player.
local function donor_row(model)
    local p = player(my_id())
    if not (p and p.pos) then return nil end
    if not anchor or math.sqrt((p.pos.x - anchor.x) ^ 2 + (p.pos.y - anchor.y) ^ 2) > 80 then
        anchor, spots = { x = p.pos.x, y = p.pos.y, z = p.pos.z, heading = p.heading or 0, count = 0 }, {}
    end
    if not spots[model] then
        local n = anchor.count
        anchor.count = n + 1
        local a = math.rad(anchor.heading + 180 + (n % 2 == 0 and 1 or -1) * math.ceil(n / 2) * 6)
        local far = CFG.donor_distance + math.floor(n / 16) * 3
        local x, y = anchor.x - math.sin(a) * far, anchor.y + math.cos(a) * far
        spots[model] = { x = x, y = y, z = (world.ground(x, y) or anchor.z - 1) + 1, heading = anchor.heading }
    end
    local s = spots[model]
    return { x = s.x, y = s.y, z = s.z, heading = s.heading, model = model }
end

-- rows, plus the characters in need and those for other players, 16 at most.
local function with_donors(rows, need)
    local out, seen = {}, {}
    for i, row in ipairs(rows) do out[i] = row end
    for _, list in ipairs({ need, others }) do
        for _, model in ipairs(list) do
            if not seen[model] and #out < 16 then
                seen[model] = true
                out[#out + 1] = donor_row(model)
            end
        end
    end
    return out
end

local function on_stage(model)
    local s = spots[model]
    for i, row in ipairs(stage_rows) do
        if s and row.model == model and row.x == s.x and row.y == s.y then return i end
    end
end

-- true when all foreign items are known. Otherwise their characters are placed too; keep stays in the meantime.
local function clothes_ready(foreign, donors, keep)
    local ready = true
    for _, piece in ipairs(foreign) do if not skin.states(string.sub(piece, 1, 8)) then ready = false end end
    if ready then return true end
    if now() - last_place >= 1.1 then
        for _, model in ipairs(donors) do
            if not on_stage(model) then place(with_donors(keep and { keep } or {}, donors)); break end
        end
    end
    return false
end

----------------------------------------------------------------------------------------------------
-- Camera

-- Studio light, only visible in your own game: from the camera at the front, plus a rim light from behind.
local function set_light(at, dist)
    if not light then return end
    local l = CFG.lights[lamp]
    if not (at and l and l.colour) then
        light.clear("front"); light.clear("rim")
        return
    end
    light.set("front", { x = at.x, y = at.y, z = at.z + 0.4, colour = l.colour, range = dist + 3, intensity = l.intensity })
    light.set("rim", {
        x = spot.x + (spot.x - at.x) * 0.4, y = spot.y + (spot.y - at.y) * 0.4, z = spot.ground + 2,
        colour = { 59, 201, 219 }, range = 4, intensity = l.intensity * 0.4,
    })
end

-- Measured pose of the character on screen. tall = height of the head bone above the ground.
local pose = {
    AVERAGE = 1.6,
    NAMES = { "head", "neck", "chest", "pelvis", "left_hand", "right_hand", "left_foot", "right_foot", "SKEL_L_Forearm", "SKEL_R_Forearm" },
    at = -1, bones_at = -1, known = {},
}

-- How far the camera can go back before something (a railing, a wall) is between it and the character.
-- A few lines side by side; props.ray is experimental, so without an answer everything stays as planned.
local function free_distance(at, look, dist)
    local ray = type(props) == "table" and props.ray
    if not ray then return dist end
    local near = 0.6 / dist
    for i = -4, 4 do
        local from = { x = look.x, y = look.y, z = math.max(spot.ground + 0.15, look.z + i * 0.19) }
        local to = { x = at.x, y = at.y, z = at.z + i * 0.07 }
        local dx, dy, dz = to.x - from.x, to.y - from.y, to.z - from.z
        local ok, hit = pcall(ray, from.x + dx * near, from.y + dy * near, from.z + dz * near, to.x, to.y, to.z)
        if ok and type(hit) == "table" and type(hit.x) == "number" and type(hit.y) == "number" then
            dist = math.min(dist, math.sqrt((hit.x - from.x) ^ 2 + (hit.y - from.y) ^ 2) - 0.25)
        end
    end
    return dist
end

local function aim_camera(ms)
    if not (open and spot) then return end
    local view = VIEWS[cam.view]
    local k = (pose.tall or pose.AVERAGE) / pose.AVERAGE
    -- Face and upper body follow the head, the rest grows with the height
    if cam.view == "face" then view = { view[1] + pose.AVERAGE * (k - 1), view[2] }
    elseif cam.view ~= "feet" then view = { view[1] * k, view[2] * k } end
    local dist = view[2] * cam.zoom
    local a = math.rad(spot.heading + cam.angle)
    local dx, dy = -math.sin(a), math.cos(a)            -- from the character to the camera
    local side = dist * CFG.camera_side                 -- puts the character in the gap between the two columns
    local lx, ly = spot.x + dy * side, spot.y - dx * side
    local z = spot.ground + view[1]
    local at, fov = { x = lx + dx * dist, y = ly + dy * dist, z = z + dist * 0.04 }, 45
    local free = math.max(free_distance(at, { x = lx, y = ly, z = z }, dist), math.min(dist, 0.8))
    if free < dist then      -- closer with a wider angle: the character stays the same size in the picture
        fov = math.min(85, math.deg(2 * math.atan(math.tan(math.rad(45 / 2)) * dist / free)))
        at = { x = lx + dx * free, y = ly + dy * free, z = z + free * 0.04 }
    end
    camera.set(at, { x = lx, y = ly, z = z }, fov, ms or 0)
    set_light(at, dist)
end

-- Height of the head of your own player's character, without their body height; nil if it can't be read right now.
-- FasterMP reads bones only of players, not of the preview character. So the editor measures a character once the
-- player wears it and remembers it; until then an average height counts.
function pose.measure(ground)
    if not ped.bone then return nil end
    local ok, head = pcall(ped.bone, "head")
    local fine, hips = pcall(ped.bone, "pelvis")
    if not (ok and fine and head and hips) then return nil end
    local size = shape and shape.size or 1
    local tall, low = (head.z - ground) / size, (hips.z - ground) / size
    if not (tall > 1 and tall < 2.3 and low > 0.5 and low < tall - 0.4) then return nil end      -- crouching, lying, falling or loading
    return tall
end

function pose.remember(model, tall)
    if not (model and tall) then return end
    local old = pose.known[model]
    if old and math.abs(old - tall) < 0.02 then return end
    pose.known[model] = tall
    if store then pcall(store.set, "tall:" .. model, math.floor(tall * 1000 + 0.5) / 1000) end
end

function pose.height(model)
    if not model then return pose.AVERAGE end
    if pose.known[model] == nil then
        local ok, tall = pcall(function() return store and store.get("tall:" .. model) end)
        pose.known[model] = ok and type(tall) == "number" and tall > 1 and tall < 2.3 and tall or false
    end
    if pose.known[model] then return pose.known[model] end
    local female = CE_HEROES[model] == "f" or string.find(CE_MODELS[model] or "", "_f_", 1, true)
    return female and pose.AVERAGE * 0.96 or pose.AVERAGE
end

-- 30 numbers relative to the spot and the ground, 0, 0, 0 = unknown; the interface then fills in the usual proportions.
-- nil if the character can't be read right now
function pose.read()
    local list = {}
    for i = 1, 30 do list[i] = 0 end
    if not CE_BARE.shown then
        list[3] = pose.height(look and look.model)
        return list
    end
    if not ped.bone then return nil end
    for i, name in ipairs(pose.NAMES) do
        local ok, at = pcall(ped.bone, name)
        if ok and at then list[i * 3 - 2], list[i * 3 - 1], list[i * 3] = at.x - spot.x, at.y - spot.y, at.z - spot.ground end
    end
    local head, pelvis = list[3], list[12]
    if not (head > 0.7 and head < 2.6 and pelvis > 0.3 and pelvis < head - 0.2) then return nil end      -- still lying, falling or loading
    return list
end

-- Sent to the interface all the time: the camera as it really is, and the bones. That keeps dots and lines
-- on the character, whatever its height and while the camera is moving.
function pose.tick()
    if not (open and spot and camera.get) then return end
    local t = now()
    if t - pose.at < 0.012 then return end
    pose.at = t
    local c = camera.get()
    if not c then return end
    local msg = { action = "pose", heading = spot.heading, cam = { c.x - spot.x, c.y - spot.y, c.z - spot.ground, c.heading, c.pitch, c.fov } }
    local moved = not pose.cam
    for i = 1, 6 do if not moved and math.abs(msg.cam[i] - pose.cam[i]) > 0.001 then moved = true end end
    if t - pose.bones_at >= 0.03 then
        pose.bones_at = t
        local list = pose.read()
        if list then
            pose.lost = nil
            local changed = not pose.bones
            for i = 1, 30 do if not changed and math.abs(list[i] - pose.bones[i]) > 0.002 then changed = true end end
            if changed then pose.bones, msg.bones, moved = list, list, true end
            -- Only move the camera when a character of another height stands there, not while breathing
            if math.abs(list[3] - (pose.tall or pose.AVERAGE)) > 0.03 then
                pose.since = pose.since or t
                if t - pose.since > 0.4 then pose.tall, pose.since = list[3], nil; aim_camera(300) end
            else pose.since = nil end
        elseif pose.bones then
            -- The character is missing for a moment while changing; the last pose counts until then
            pose.lost = pose.lost or t
            if t - pose.lost > 4 then pose.bones, pose.lost, msg.bones, moved = nil, nil, false, true end
        end
    end
    if moved then pose.cam = msg.cam; SendNUIMessage(msg) end
end
function pose.reset() pose.cam, pose.bones, pose.tall, pose.since, pose.lost = nil, nil, nil, nil, nil end

----------------------------------------------------------------------------------------------------
-- Items of the character

local function read_parts(list)
    local parts = {}
    for _, row in ipairs(list) do
        parts[#parts + 1] = { piece = string.lower(row.piece), category = row.category, clothes = row.clothes == true }
    end
    return parts
end

local function split(parts)
    local body, clothes = {}, {}
    for _, part in ipairs(parts) do
        if part.clothes then clothes[#clothes + 1] = part else body[#body + 1] = part end
    end
    return body, clothes
end

local function signature(parts)
    local names = {}
    for _, part in ipairs(parts) do names[#names + 1] = part.piece end
    table.sort(names)
    return table.concat(names, ",")
end

local function new_pool(model)
    pools[model] = pools[model] or { model = model, order = {}, cats = {}, faces = {}, skins = {}, outfits = {}, total = 0, rounds = 0, dry = 0 }
    return pools[model]
end

-- What is on offer right now: another style or the character's own clothing.
local function closet() return style and pools[style] or pool end
local function pool_now() return (tab == "face" or tab == "clothes" or tab == "extras") and closet() or pool end

local function stop_scanning() for _, p in pairs(pools) do p.scanning = false end end

local function donors_of(parts)
    local out, seen, foreign = {}, {}, {}
    for _, part in ipairs(parts) do
        if part.from then
            foreign[#foreign + 1] = part.piece
            if not seen[part.from] then seen[part.from] = true; out[#out + 1] = part.from end
        end
    end
    return out, foreign
end

-- Clothing catalog of story mode. Its items need no donor character (checked in game: 3003 of 3129 known for Jason).
local story_list, story_at
local function read_story()
    if story_list then return story_list end
    story_list, story_at = {}, {}
    for piece, cat, sex in string.gmatch(CE_STORY, "(%x+) (%d+) (%d)\n") do
        local item = { piece = piece, cat = tonumber(cat), sex = tonumber(sex) }
        story_list[#story_list + 1] = item
        story_at[piece] = item
    end
    return story_list
end

-- Makeup, nails and tattoos from the catalog: painted on, the game doesn't reliably list them as items.
local DRAWN = { [37] = true, [38] = true, [39] = true }
local TATTOO = 39
local function drawn_cat(part)
    read_story()
    local item = not part.from and story_at[base_of(part.piece)]
    return item and DRAWN[item.cat] and item.cat or nil
end

-- Carries the origin over to freshly read items. origin: item -> character.
local function mark(parts, origin)
    read_story()
    for _, part in ipairs(parts) do
        local base = base_of(part.piece)
        part.from = origin[base]
        -- Catalog items the character doesn't bring itself don't belong in its own selection.
        local own = pool and pool.cats[part.category]
        if not part.from and story_at[base] and not (own and own.seen[base]) then part.story = true end
    end
    return parts
end

local function origin_of(target)
    local out = {}
    for i, piece in ipairs(target and target.donors and target.pieces or {}) do out[base_of(piece)] = target.donors[target.from[i]] end
    return out
end

local function add_bundle(list, parts)
    if #parts == 0 then return end
    local sig = signature(parts)
    for _, item in ipairs(list) do if item.sig == sig then return end end
    if #list < 40 then list[#list + 1] = { sig = sig, parts = parts } end
end

-- Records everything a character wears. The selection grows with every variant seen.
local function take_in(parts, from_server, pool)
    for _, part in ipairs(parts) do
        local cat = pool.cats[part.category]
        if not cat then
            cat = { id = part.category, clothes = part.clothes, items = {}, seen = {} }
            pool.cats[part.category] = cat
            pool.order[#pool.order + 1] = part.category
        end
        local base = base_of(part.piece)
        if not cat.seen[base] and #cat.items < 150 then
            cat.seen[base] = true
            cat.items[#cat.items + 1] = part.piece
            pool.total = pool.total + 1
            if not from_server and part.category ~= "?" and #outbox < 2000 then
                outbox[#outbox + 1] = { pool.model, part.piece .. "|" .. part.category .. "|" .. (part.clothes and "1" or "0") }
            end
        end
    end
end

local function learn(parts, into)
    local body, clothes = split(parts)
    if into ~= pool then
        local usable = {}                       -- from other characters: clothing, hair, beard and skin tone one by one, the face together with its skin
        for _, part in ipairs(parts) do if part.clothes or LOOSE[part.category] then usable[#usable + 1] = part end end
        take_in(usable, false, into)
        add_bundle(into.faces, face_parts(parts))
        add_bundle(into.skins, skin_parts(parts))
        return add_bundle(into.outfits, clothes)
    end
    local own, mixed = {}, false
    local story = false
    for _, part in ipairs(parts) do
        if part.from or part.story then mixed = true else own[#own + 1] = part end
        if part.story and not part.clothes then story = true end
    end
    take_in(own, false, pool)
    if #donors_of(body) == 0 and not story then add_bundle(pool.faces, body); add_bundle(pool.skins, skin_parts(body)) end
    if not mixed then add_bundle(pool.outfits, clothes) end
end

-- Items other players found. Their catalog is only loaded, and each item testable, once the character stands there.
local function use_shared(into)
    local list = into and shared[into.model]
    if type(list) ~= "table" or into.has_shared then return end
    into.has_shared = true
    local parts = {}
    for _, text in ipairs(list) do
        local piece, category, clothes = CE_READ_PART(text)
        if piece and (clothes or LOOSE[category] or into == pool) and skin.states(base_of(piece)) then
            parts[#parts + 1] = { piece = piece, category = category, clothes = clothes }
        end
    end
    take_in(parts, true, into)
end

local function ask_shared(model)
    if shared[model] ~= nil then return end
    shared[model] = true
    net.emit("chared:parts_get", model)
end

-- Sends new items in small batches, one character per batch.
local function send_parts()
    if #outbox == 0 then return end
    local model, list, rest = outbox[1][1], {}, {}
    for _, row in ipairs(outbox) do
        if row[1] == model and #list < 60 then list[#list + 1] = row[2] else rest[#rest + 1] = row end
    end
    outbox = rest
    net.emit("chared:parts_add", model, list)
end

local function find_part(category)
    for i, part in ipairs(look.parts) do
        if part.category == category then return part, i end
    end
end

local function bundle_index(list, parts)
    local sig = signature(parts)
    for i, item in ipairs(list) do if item.sig == sig then return i end end
    return 0
end

local function state_info(piece)
    local states = skin.states(base_of(piece)) or {}
    local current = string.sub(piece, 10)
    if current == "" then return states, 1 end
    for i, state in ipairs(states) do if hex(state, 8) == current then return states, i end end
    return states, 0
end

-- What can't be worn together: pants, shorts and skirts; shoes and boots; a dress instead of pants.
local LOWER = { "pants", "shorts", "skirts" }
local FEET = { "shoes", "boots", "socks" }
local function is_one_of(category, words)
    for _, word in ipairs(words) do if string.find(category, word, 1, true) then return true end end
    return false
end
local function slot_of(category)
    if string.find(category, "dress", 1, true) or string.find(category, "costume", 1, true) then return "dress" end
    if is_one_of(category, LOWER) then return "lower" end
    if category == "shoes" or category == "boots" then return "shoes" end
end
local function clash(a, b)
    local x, y = slot_of(a), slot_of(b)
    return a ~= b and x ~= nil and y ~= nil and (x == y or (x ~= "shoes" and y ~= "shoes"))
end

-- Upper items worn over or under another top may be removed. Socks always.
local function is_top(part)
    return part.clothes and not OPTIONAL[part.category] and not BODY_LAYERS[part.category]
        and not slot_of(part.category) and not is_one_of(part.category, FEET)
end
local function removable(id)
    if OPTIONAL[id] or (LOOSE[id] and id ~= SKIN) or id == "socks" then return true end
    local worn, tops = find_part(id), 0
    if not worn or not is_top(worn) then return false end
    for _, part in ipairs(look.parts) do if is_top(part) then tops = tops + 1 end end
    return tops > 1
end

-- An item without the usual version is worn in its first one.
local function wearable(piece)
    local states = skin.states(piece)
    if not states or #states == 0 then return piece end
    for _, state in ipairs(states) do if hex(state, 8) == "44e21c90" then return piece end end
    return piece .. ":" .. hex(states[1], 8)
end

-- Catalog category -> place on the body and category in the game. For clothing the second is only a guess:
-- once the character stands there, the game tells the right one (settle_story).
local STORY_PLACE = {
    { "top", "tshirts" }, { "top", "shirts" }, { "top", "sweatshirts" }, { "top", "hoodies" }, { "outer", "jackets" }, { "outer", "vests" },
    { "top", "bra" }, { "full", "dress" }, { "full", "dress" }, { "full", "dress" },
    { "lower", "pants" }, { "lower", "shorts" }, { "lower", "skirts" }, { "lower", "shorts" }, { "lower", "pants" },
    { "shoes", "shoes" }, { "socks", "socks" }, { "hat", "hats" }, { "hat", "helmets" }, { "mask", "masks" }, { "glasses", "shades" },
    { "headphones", "headphones" }, { "necklaces", "necklaces" }, { "watches", "watches" }, { "bracelets", "bracelets" },
    { "rings", "rings" }, { "gloves", "gloves" }, [29] = { "armor", "armortorso" },
    [32] = { "hair", "864b03ae" }, [33] = { "haircolor", "83bc550a" }, [35] = { "browcolor", "435c1aa9" }, [36] = { "brows", "7c50ad43" },
    [37] = { "makeup", "makeup" }, [38] = { "nails", "nails" }, [39] = { "tattoos", "tattoos" },
    [40] = { "piercings", "piercings" }, [41] = { "grills", "grills" },
}
local STORY_OFF = {     -- Places that may stay empty
    outer = true, socks = true, hat = true, mask = true, glasses = true, headphones = true, necklaces = true, watches = true,
    bracelets = true, rings = true, gloves = true, armor = true, hair = true, piercings = true, grills = true,
    makeup = true, nails = true, tattoos = true,
}
local PLACE_OF = {
    helmets = "hat", hats = "hat", masks = "mask", bandanas = "mask", shades = "glasses", goggles = "glasses", socks = "socks",
    jackets = "outer", coats = "outer", vests = "outer", gilets = "outer", armortorso = "armor",
    ["864b03ae"] = "hair", ["38b84c7d"] = "hair", ["83bc550a"] = "haircolor", ["435c1aa9"] = "browcolor", ["7c50ad43"] = "brows",
}
local function place_of(part)
    read_story()
    local item = story_at[base_of(part.piece)]
    if item and STORY_PLACE[item.cat] then return STORY_PLACE[item.cat][1] end
    local slot = slot_of(part.category)
    if slot then return slot == "dress" and "full" or slot end
    return PLACE_OF[part.category] or (is_top(part) and "top") or part.category
end
local COVERS_UP = { full = { top = true, lower = true }, top = { full = true }, lower = { full = true } }

-- Which catalog items the game doesn't know. Checked in small bites once the character stands there.
local story_check = {}
local function story_step()
    local sex = open and look and look.parts and CE_HEROES[look.model]
    if not sex or not placed or not placed.done then return end
    local check = story_check[sex]
    if not check then check = { at = 0, asked = 0, missing = {} }; story_check[sex] = check end
    if check.sent or (check.again and now() < check.again) then return end
    local list, wanted = read_story(), sex == "m" and 1 or 2
    if check.at < #list then
        for _ = 1, 120 do
            check.at = check.at + 1
            local item = list[check.at]
            if not item then break end
            if STORY_PLACE[item.cat] and (item.sex == 0 or item.sex == wanted) then
                local states = skin.states(item.piece)
                check.asked = check.asked + 1
                if not states or #states == 0 then check.missing[#check.missing + 1] = item.piece end
            end
        end
        return
    end
    if #check.missing * 2 > check.asked then     -- the game's catalog isn't loaded yet: hide nothing, check again later
        check.at, check.asked, check.missing, check.again = 0, 0, {}, now() + 20
        return
    end
    check.sent = true
    SendNUIMessage({ action = "story", sex = wanted, missing = table.concat(check.missing, " ") })
end

-- Painted items missing when reading stay in the look. before: the items before reading.
local function keep_drawn(parts, before)
    local seen = {}
    for _, part in ipairs(parts) do seen[base_of(part.piece)] = true end
    for _, part in ipairs(before) do
        local cat = drawn_cat(part)
        if cat and not seen[base_of(part.piece)] and #parts < 64 then
            parts[#parts + 1] = { piece = part.piece, category = STORY_PLACE[cat][2], clothes = false, story = true }
        end
    end
    return parts
end

-- The character stands there: take over the right category and report if the game doesn't show the new item.
local function settle_story(parts)
    local seen = {}
    for _, part in ipairs(parts) do seen[base_of(part.piece)] = part end
    for _, part in ipairs(look.parts) do
        local real = part.story and seen[base_of(part.piece)]
        if real then part.category, part.clothes = real.category, real.clothes end
    end
    if look.check and not seen[look.check] then say("warning", "The game doesn't show this item here. Undo it or choose another.") end
    look.check = nil
end

-- Faces on offer and the one worn among them: from the chosen style or its own.
local function face_choice()
    local list = closet().faces
    return list, bundle_index(list, style and face_parts(look.parts) or (split(look.parts)))
end

-- Measured skin colors: head and upper body. Unknown ones stay false so the list has no gaps.
local skin_colors
local function color_of(piece)
    if not skin_colors then
        skin_colors = {}
        for id, color in string.gmatch(CE_SKIN_COLOR, "(%x+) (%x+)\n") do skin_colors[id] = color end
    end
    return skin_colors[base_of(piece)] or false
end

-- The heads of Jason and Lucia are not measured, so their own upper body counts instead.
local OWN_HEAD = { ["1ffa54dc"] = "b9bab173", ["144e6ee3"] = "492eee75" }
local UPPER = { bodyuppers = true, basetops = true }
local function skin_color(parts)
    local face, body = false, false
    for _, part in ipairs(parts) do
        if hex(part.category, 8) == "378ad10c" then face = color_of(OWN_HEAD[base_of(part.piece)] or part.piece)
        elseif UPPER[part.category] then body = color_of(part.piece) end
    end
    return face, body
end

local FIT = 20      -- largest color difference (0 to 255 per channel) at which face and body count as matching
local function fits(a, b)
    if not a or not b then return false end
    local sum = 0
    for i = 1, 5, 2 do
        local d = tonumber(string.sub(a, i, i + 1), 16) - tonumber(string.sub(b, i, i + 1), 16)
        sum = sum + d * d
    end
    return sum <= FIT * FIT
end

----------------------------------------------------------------------------------------------------
-- People: faces, skin and outfits for man and woman. The editor reads a few people per style, the server
-- keeps them. After that the selection is there for all players and nobody has to collect anything.

local HEAD_ID, HAIR_ID, STRANDS_ID, BEARD_ID = "378ad10c", "864b03ae", "38b84c7d", "44d2709f"

local function crowd(sex)
    if not people[sex] then
        people[sex] = { list = {}, seen = {}, count = {}, tries = {}, asked = now(), ready = false }
        net.emit("chared:people_get", sex)
    end
    return people[sex]
end

local function only(parts, ids)
    local out = {}
    for _, part in ipairs(parts) do if ids[part.category] then out[#out + 1] = part end end
    return out
end
local PICK = {      -- what can be taken from a person
    face = face_parts,
    skin = skin_parts,
    hair = function(parts) return only(parts, { [HAIR_ID] = true, [STRANDS_ID] = true }) end,
    beard = function(parts) return only(parts, { [BEARD_ID] = true }) end,
    outfit = function(parts) local _, clothes = split(parts); return clothes end,
}

local function add_person(sex, model, texts)
    local c = crowd(sex)
    local clean = CE_CLEAN_PERSON(texts)
    if not clean or c.seen[table.concat(clean, ",")] then return false end
    c.seen[table.concat(clean, ",")] = true
    c.count[model] = (c.count[model] or 0) + 1
    local from, parts = not CE_HEROES[model] and model or nil, {}
    for i, text in ipairs(clean) do
        local piece, category, clothes = CE_READ_PART(text)
        parts[i] = { piece = piece, category = category, clothes = clothes, from = from }
    end
    c.list[#c.list + 1] = { from = from, parts = parts }
    return true
end

-- Characters that still lack people. One that brought nothing new three times is skipped; the server remembers that too.
local function lacking(sex)
    local c, out = crowd(sex), {}
    local function need(model, most)
        if (c.count[model] or 0) < most and (c.tries[model] or 0) < 3 then out[#out + 1] = model end
    end
    for hero, s in pairs(CE_HEROES) do if s == sex then need(hero, 1) end end
    for _, row in ipairs(CE_STYLES[sex]) do need(row[1], CFG.people_per_style) end
    return out
end

-- Name for the picture: head and skin tone. Stays the same even if the order of people changes.
local function photo_key(parts)
    local head, tone = "", ""
    for _, part in ipairs(parts) do
        local id = hex(part.category, 8)
        if id == HEAD_ID then head = base_of(part.piece) elseif id == SKIN then tone = base_of(part.piece) end
    end
    return head .. tone
end

local function push_people(sex)
    if not open then return end
    local rows, seen = {}, {}
    for n, person in ipairs(crowd(sex).list) do
        local face, body = skin_color(person.parts)
        local row = { name = person.from and CE_STYLE_NAME(look.model, person.from) or false, face = face or body, body = body or face, photo = photo_key(person.parts) }
        for what, pick in pairs(PICK) do        -- show identical faces, beards etc. only once
            local parts = pick(person.parts)
            local sig = what .. signature(parts)
            row["has_" .. what] = #parts > 0 and not seen[sig]
            seen[sig] = true
        end
        rows[n] = row
    end
    SendNUIMessage({ action = "people", sex = sex, list = rows })
end

-- What the look currently wears from whom, as numbers of the people. For the face the head counts: hair may be swapped later.
local function worn_people(sex)
    local out, sigs = { fits = {} }, {}
    for what, pick in pairs(PICK) do sigs[what] = signature(pick(look.parts)) end
    sigs.face = signature(only(look.parts, { [HEAD_ID] = true }))
    local face = skin_color(look.parts)
    for n, person in ipairs(crowd(sex).list) do
        for what, pick in pairs(PICK) do
            local parts = what == "face" and only(person.parts, { [HEAD_ID] = true }) or pick(person.parts)
            if not out[what] and #parts > 0 and signature(parts) == sigs[what] then out[what] = n end
        end
        local _, body = skin_color(person.parts)
        if fits(face, body) then out.fits[#out.fits + 1] = n end
    end
    return out
end

local function push_state()
    if not open then return end
    local rows, faces, skins, outfits = {}, { index = 0, count = 0 }, { index = 0, count = 0 }, { index = 0, count = 0 }
    local own = closet()
    if look and look.parts and pool then
        -- Face from the character, clothing from the chosen style, plus everything else being worn.
        local shown, listed = {}, {}
        local hero = CE_HEROES[look.model] ~= nil
        for _, id in ipairs(own.order) do
            local cat = own.cats[id]
            -- Jason and Lucia have head and eyes only together with the skin; alone only what is in LOOSE.
            if not cat.clothes and (not hero or LOOSE[id] or not (is_head({ category = id }) or is_skin({ category = id }))) then
                shown[#shown + 1] = cat
                listed[id] = true
            end
        end
        for _, id in ipairs(own.order) do if own.cats[id].clothes then shown[#shown + 1] = own.cats[id]; listed[id] = true end end
        for _, part in ipairs(look.parts) do
            if (part.clothes or LOOSE[part.category]) and not listed[part.category] then
                listed[part.category] = true
                shown[#shown + 1] = { id = part.category, clothes = part.clothes, items = {} }
            end
        end
        for _, cat in ipairs(shown) do
            local id = cat.id
            if not BODY_LAYERS[id] and #rows < 90 then
                local part = find_part(id)
                local index, states, state = 0, {}, 0
                if part then
                    for i, piece in ipairs(cat.items) do
                        if base_of(piece) == base_of(part.piece) then index = i end
                    end
                    states, state = state_info(part.piece)
                end
                rows[#rows + 1] = {
                    id = id, clothes = cat.clothes, index = index, count = #cat.items,
                    state = state, states = #states, optional = OPTIONAL[id] == true, worn = part ~= nil, removable = removable(id),
                    from = part and (part.from and CE_STYLE_NAME(look.model, part.from) or part.story and "Story mode" or part.clothes and "Own clothing") or nil,
                    piece = part and base_of(part.piece) or nil,
                }
            end
        end
        local _, clothes = split(look.parts)
        local list, at = face_choice()
        faces = { index = at, count = #list, colors = {} }
        for i, item in ipairs(list) do
            local face, body = skin_color(item.parts)
            faces.colors[i] = { face = face or body, body = body or face }
        end
        skins = { index = bundle_index(own.skins, skin_parts(look.parts)), count = #own.skins, colors = {} }
        local worn_face = skin_color(look.parts)
        for i, item in ipairs(own.skins) do
            local _, body = skin_color(item.parts)
            skins.colors[i] = { face = body, body = body, fits = fits(worn_face, body) }
        end
        for _, part in ipairs(look.parts) do
            if part.from and HEAD[hex(part.category, 8) or ""] == "heads" then faces.from = CE_STYLE_NAME(look.model, part.from) end
            if part.from and BODY_LAYERS[part.category] then skins.from = CE_STYLE_NAME(look.model, part.from) end
        end
        outfits = { index = bundle_index(own.outfits, clothes), count = #own.outfits }
    end
    local worn = {}
    for i, part in ipairs(look and look.parts or {}) do worn[i] = base_of(part.piece) end
    local styles = {}
    if look then for i, row in ipairs(CE_STYLES[CE_HEROES[look.model] or ""] or {}) do styles[i] = { id = row[1], name = row[2] } end end
    local current = pool_now()
    local sex = look and look.parts and CFG.people_per_style > 0 and CE_HEROES[look.model] or nil
    local who, gather = sex and worn_people(sex) or false, false
    if sex then
        local open_ones = #lacking(sex)
        if open_ones > 0 then gather = { have = #crowd(sex).list, all = 1 + #CE_STYLES[sex] * CFG.people_per_style } end
    end
    local slots = {}
    local kept = store and store.get("slots") or {}
    for i = 1, CFG.slots do
        local s = kept[tostring(i)]
        slots[i] = s and { name = s.name, model = s.look.model } or false
    end
    SendNUIMessage({
        action = "state", bases = bases, tab = tab, model = look and look.model or false, rows = rows, faces = faces, skins = skins, outfits = outfits,
        undo = #undo, redo = #redo, busy = busy_text, left = look and look.left or 0, ready = look ~= nil and look.parts ~= nil,
        shape = { size = shape.size or 1, values = shape, ok = shape_ok }, slots = slots, can_store = store ~= nil,
        has_saved = saved ~= nil, scanning = current ~= nil and current.scanning == true, total = current and current.total or 0,
        other_body = tab == "body" and CE_BARE.other == true,
        styles = styles, style = style or false, worn = worn, who = who, gather = gather, hero = look and CE_HEROES[look.model] or false, most_styles = CFG.most_styles,
    })
end

local function set_busy(text)
    if busy_text ~= text then busy_text = text; push_state() end
end

----------------------------------------------------------------------------------------------------
-- Preview: always places only the latest wish, about once per second at most

local function piece_list(parts)
    local out = {}
    for i, part in ipairs(parts) do out[i] = part.piece end
    return out
end

local function person(from, x, y)
    local p = { x = x or spot.x, y = y or spot.y, z = spot.z, heading = spot.heading, model = from.model }
    local bare = CE_BARE.view(from)
    if bare then p.pieces, p.bare = piece_list(bare), true
    elseif from.custom then p.pieces = piece_list(from.parts) elseif from.preset then p.preset = from.preset end
    return p
end

-- FasterMP keeps the old preview until ALL newly requested ones are there. So as long as the look doesn't change,
-- exactly the same row is requested again, and a new preview never comes together with other new ones (see preview_step).
local function new_row(from) from.row = person(from); return from.row end
local function same_row(from) return from.row or new_row(from) end
local function front()          -- the preview that stands there or is requested
    local row = stage_rows[1]
    return row and spot and row.x == spot.x and row.y == spot.y and row or nil
end
local function is_same(a, b)
    if a == b then return true end
    if not (a and b) or a.model ~= b.model or a.preset ~= b.preset or (a.pieces == nil) ~= (b.pieces == nil) then return false end
    return a.pieces == nil or table.concat(a.pieces, ",") == table.concat(b.pieces, ",")
end

local function show(next_look, fresh)
    look = next_look
    stop_scanning()                             -- a click stops the collecting
    want = { list = { new_row(next_look) }, look = next_look, fresh = fresh, scan = false }
    set_busy("Loading character")
    push_state()
end

local function remember()
    remembered = false
    if look and look.parts then
        redo, remembered = {}, true
        undo[#undo + 1] = copy(look)
        if #undo > 20 then table.remove(undo, 1) end
    end
end

-- A style only counts for the characters it fits.
local function keep_style()
    if style and not (pool and CE_STYLE_NAME(pool.model, style)) then style, style_at = nil, nil end
end

local function choose_model(model, keep_undo)
    if not CE_MODELS[model] then return say("error", "This character is not allowed here") end
    if not keep_undo then remember() end
    if not pool or pool.model ~= model then pool = new_pool(model) end
    keep_style()
    show({ model = model, custom = false }, true)
end

local function change_parts(parts)
    if #donors_of(parts) > CFG.most_styles then
        return say("warning", "A look can mix at most %s styles. Replace another item first.", CFG.most_styles)
    end
    remember()
    show({ model = look.model, custom = true, parts = parts, left = look.left })
    return true
end

-- The game leaves out some tops under a jacket, and the character stands there bare-chested. That only shows
-- on the finished character (read). What was chosen last stays: new jacket -> a thin top goes under it,
-- new top -> the jacket comes off. Global, because the file is close to the limit of 200 local names.
CE_THIN = { m = { "6be78b02", "c73699c1", "d180f357" }, f = { "5768e641", "228ad49d", "ff56c990" } }
CE_CLOSED = {}      -- jackets that show nothing underneath (closed): nothing to do there
function CE_UNDER(read)
    local try = CE_TRY and CE_TRY.look == look and CE_TRY or nil
    CE_TRY = nil
    local seen, jacket, tops, shown = {}, nil, {}, false
    for _, part in ipairs(read) do seen[base_of(part.piece)] = true end
    for _, part in ipairs(look.parts) do
        local where, piece = place_of(part), base_of(part.piece)
        if where == "outer" and seen[piece] then jacket = piece
        elseif where == "top" and (part.clothes or part.story) then
            tops[piece] = true
            shown = shown or seen[piece] == true
        end
    end
    if not jacket or CE_CLOSED[jacket] or next(tops) == nil then return false end
    if shown then
        if try then say("info", "This top doesn't fit under the jacket. You now wear a thinner one.") end
        return false
    end
    local function again(drop, piece)
        local parts = {}
        for _, part in ipairs(look.parts) do if place_of(part) ~= drop then parts[#parts + 1] = copy(part) end end
        if piece then parts[#parts + 1] = { piece = wearable(piece), category = "tshirts", clothes = true, story = true } end
        show({ model = look.model, custom = true, parts = parts, left = look.left })
    end
    if not try and look.check and tops[look.check] then
        again("outer")
        say("info", "This top doesn't fit under the jacket. The jacket is now off.")
        return true
    end
    local list, was, at = CE_THIN[CE_HEROES[look.model]] or {}, try and try.was or look, try and try.at or 0
    repeat at = at + 1 until not list[at] or (not tops[list[at]] and skin.states(list[at]))
    if list[at] then
        again("top", list[at])
        CE_TRY = { look = look, was = was, at = at }
        return true
    end
    CE_CLOSED[jacket] = true
    if not try then return false end
    show(was)       -- no top helped: everything as chosen
    return true
end

local function start_scan(auto)
    -- The extras stand behind the camera for a moment and are removed right after.
    local a = math.rad(spot.heading + cam.angle)
    local dx, dy = -math.sin(a), math.cos(a)
    local into = pool_now()
    local list = { same_row(look) }
    for i = 1, CFG.scan_people do
        local off = (i - (CFG.scan_people + 1) / 2) * 0.9
        list[#list + 1] = {
            x = spot.x + dx * 7 + dy * off, y = spot.y + dy * 7 - dx * off, z = spot.z,
            heading = spot.heading, model = into.model,
        }
    end
    want = { list = list, look = look, scan = true, fresh = false, auto = auto, before = into.total + #into.faces, into = into, people = CFG.scan_people }
    into.rounds, into.scanning = into.rounds + 1, true
    if auto then push_state() else set_busy("Collecting items") end
end

-- Place a few of the missing people behind the camera for a moment and read them.
local function start_gather(models)
    local a = math.rad(spot.heading + cam.angle)
    local dx, dy = -math.sin(a), math.cos(a)
    local list, chosen_ones = { same_row(look) }, {}
    local most = math.min(#models, math.max(1, math.min(10, CFG.gather_people)))
    for i = 1, most do
        local off = (i - (most + 1) / 2) * 0.9
        list[i + 1] = { x = spot.x + dx * 7 + dy * off, y = spot.y + dy * 7 - dx * off, z = spot.z, heading = spot.heading, model = models[i] }
        chosen_ones[i] = models[i]
    end
    want = { list = list, look = look, scan = true, fresh = false, auto = true, gather = chosen_ones, sex = CE_HEROES[look.model] }
end

local function finish_gather()
    local round = placed
    local c, full = crowd(round.sex), {}
    for i, model in ipairs(round.gather) do
        c.tries[model] = (c.tries[model] or 0) + 1
        local list = placed.states[i + 1] == "here" and peds.pieces(i + 1)
        if list then
            local texts = {}
            for _, part in ipairs(read_parts(list)) do
                if part.clothes or is_skin(part) or is_head(part) then
                    texts[#texts + 1] = part.piece .. "|" .. part.category .. "|" .. (part.clothes and "1" or "0")
                end
            end
            if add_person(round.sex, model, texts) then
                c.tries[model] = 0
                people_out[#people_out + 1] = { model, texts }
            end
        end
        if c.tries[model] == 3 then full[#full + 1] = model end
    end
    if #full > 0 then net.emit("chared:people_full", full) end
    want = { list = { same_row(look) }, look = look, scan = false, back = true }
    placed = nil
    push_people(round.sex)
    push_state()
end

local function send_person()
    local row = table.remove(people_out, 1)
    if row then net.emit("chared:people_add", row[1], row[2]) end
end

local function fail_preview(why)
    if CE_BARE.failed() then return end
    stop_scanning()
    placed, want = nil, nil
    say("error", why)
    if good and good.parts then
        if remembered then undo[#undo] = nil end
        remembered = false
        look = good
        want = { list = { new_row(good) }, look = good, scan = false, retry = true }
        set_busy("Loading last look")
    else
        set_busy(false)
    end
    push_state()
end

local function finish_scan()
    if placed.gather then return finish_gather() end
    local round, into = placed, placed.into
    for i = 2, round.people + 1 do
        local list = placed.states[i] == "here" and peds.pieces(i)
        if list then learn(read_parts(list), into) end
    end
    local found = into.total + #into.faces - round.before
    into.scanning = false
    into.dry = found == 0 and into.dry + 1 or 0
    if not round.auto then
        say(found > 0 and "success" or "info", found > 0 and CE_T("%s new items found", found) or "No new items found")
    elseif into.rounds >= CFG.auto_rounds or into.dry >= 2 then
        local name = CE_STYLE_NAME(look.model, into.model)
        say("info", "Finished collecting: %s items", into.total)
    end
    want = { list = { same_row(look) }, look = look, scan = false, back = true }
    placed = nil
    push_state()
end

-- Collects by itself as soon as someone wants to choose items: auto_rounds rounds at most, stops after two empty ones.
local COLLECTS = { face = true, clothes = true, extras = true }
local function auto_scan()
    local sex = look and look.parts and CE_HEROES[look.model]
    if sex and CFG.people_per_style > 0 then
        local c = crowd(sex)
        if not c.ready and now() - c.asked < 6 then return end      -- first wait for what the server already has
        if now() - last_place > 1.5 then
            local models = lacking(sex)
            if #models > 0 then start_gather(models) end
        end
        return
    end
    local into = pool_now()
    if style and into.model == style and not into.has_shared and type(shared[style]) == "table" then
        -- Known items of a style can only be tested once its character stands there and its catalog is loaded.
        local i = on_stage(style)
        local states = i and peds.states()
        if type(states) == "table" and states[i] == "here" then
            style_at = style_at or now()
            if now() - style_at < 1.5 then return end
            use_shared(into)
            push_state()
        elseif not (type(states) == "table" and states[i] == "waiting") then
            style_at = nil
        end
    end
    if COLLECTS[tab] and look and look.parts and into.rounds < CFG.auto_rounds and into.dry < 2
        and now() - last_place > 1.5 then start_scan(true) end
end

local function preview_step()
    if not open or job or (tab == "body" and not (look and look.parts == nil)) then return end

    if want and now() - last_place >= 1.1 then
        if want.fresh and not want.cleared then
            -- To peds.place the same request would be "nothing new": remove first, then roll again.
            clear_stage()
            want.cleared = true
            placed = nil
            return
        end
        local donors, foreign = {}, {}
        if want.look.custom then donors, foreign = donors_of(want.look.parts) end
        if not clothes_ready(foreign, donors, front()) then
            want.wait_since = want.wait_since or now()
            if now() - want.wait_since > 30 then fail_preview("This style's clothing could not be loaded") end
            return
        end
        if style then donors[#donors + 1] = style end
        local list, now_there = with_donors(want.list, donors), front()
        want.rest = nil
        if now_there and not is_same(now_there, want.list[1]) then
            -- New preview: in the same step only characters that already stand there. The others follow once it is visible.
            local states, kept = peds.states(), { list[1] }
            for i = 2, #list do
                local at = on_stage(list[i].model)
                if at and type(states) == "table" and states[at] == "here" then kept[#kept + 1] = list[i] else want.rest = true end
            end
            list = kept
        end
        local ok, done, why = place(list)
        if not ok then return fail_preview("The game rejects this combination") end
        if done then
            placed, want = want, nil
            placed.since = now()
            placed.states = {}
        else
            want.tries = (want.tries or 0) + 1
            if want.tries > 8 then return fail_preview(CE_T("Preview not possible: %s", CE_T(tostring(why)))) end
        end
        return
    end

    if not want and placed and placed.done and placed.rest then
        placed.rest = nil
        want = { list = { same_row(look) }, look = look, scan = false, back = true }
        return
    end
    if not want and placed and placed.done then
        if CE_BARE.shown and CE_BARE.stands() then return end       -- the player stands there, nothing left to collect
        return auto_scan()
    end
    if want or not placed then return end
    local states, missing = peds.states()
    if type(states) ~= "table" then return end
    placed.states = states

    if states[1] == "failed" then
        local lacking = missing and missing[1]
        return fail_preview(lacking and CE_T("%s item(s) don't fit this character", #lacking) or "This character could not be loaded")
    end
    local waited = now() - placed.since
    if states[1] ~= "here" then
        if waited > 25 then fail_preview("The character didn't appear in time") end
        return
    end
    if CE_BARE.shown and tab ~= "body" then CE_BARE.hide() end       -- up to here the player stood in for the new preview

    if placed.scan then
        local waiting = false
        for i = 2, #placed.list do if states[i] == "waiting" then waiting = true end end
        if waiting and waited < 15 then return end
        placed.ready_at = placed.ready_at or now()
        if now() - placed.ready_at > 0.8 then finish_scan() end
        return
    end

    local list, left = peds.pieces(1)
    if not list or #list == 0 then
        if waited > 25 then
            placed.done = true
            set_busy(false)
            say("warning", "This character's items can't be read")
        end
        return
    end
    placed.done = true
    if look.row and look.row.bare then      -- undressed for viewing only: the look keeps its items, nothing to read here
        if CE_BARE.refresh() then return end
        good = copy(look)
        set_busy(false)
        return push_state()
    end
    if not look.custom then
        local keys = peds.presets()
        look.preset = look.preset or (keys and keys[1] or nil)
        look.parts = read_parts(list)
        look.left = left or 0
    elseif look.unread then
        local origin = {}
        for _, part in ipairs(look.parts) do origin[base_of(part.piece)] = part.from end
        look.parts, look.left, look.unread = keep_drawn(mark(read_parts(list), origin), look.parts), left or 0, nil
    else
        local read = read_parts(list)
        if CE_UNDER(read) then return end
        settle_story(read)
    end
    learn(look.parts, pool)
    if CFG.people_per_style > 0 and CE_HEROES[look.model] and people_shown ~= CE_HEROES[look.model] then
        people_shown = CE_HEROES[look.model]
        push_people(people_shown)
    end
    ask_shared(pool.model)
    use_shared(pool)
    good = copy(look)
    if CE_BARE.refresh() then return end
    set_busy(false)
    push_state()
end

----------------------------------------------------------------------------------------------------
-- Changing the real player

local function wearing(target)
    if hex(skin.current(), 16) ~= target.model then return false end
    local key = skin.preset()
    if target.preset then return key == nil or hex(key, 8) == target.preset end
    return applied ~= nil and applied.model == target.model and (applied.key == nil or applied.key == key)
end

local function can_change()
    local id = my_id()
    local p = id and player(id)
    if not p or not p.pos then return false end
    if health.is_down() or teleport.busy() then return false end
    local seen = ped.describe()
    return not (seen and seen.on_foot == false)
end

local function wear(target, on_done)
    job = { target = target, on_done = on_done, started = now(), next_try = 0, tries = 0 }
end

local function end_job(ok, why)
    local done = job.on_done
    if ok then CE_BARE.me = nil end
    if ok then applied = { model = job.target.model, key = skin.preset(), pieces = job.target.pieces, origin = origin_of(job.target), target = job.target } end
    job = nil
    if done then done(ok, why) end
end

-- Foreign clothing: tell the server, place the characters, wait. true when it can start.
local function dress_ready()
    local target = job.target
    if not job.told then
        job.told = true
        net.emit("chared:dress", target.model, target.donors or {})
        job.hold = now() + (target.donors and #players() > 1 and CFG.others_wait or 0)
    end
    if not target.donors then return true end
    local foreign = {}
    for i, piece in ipairs(target.pieces) do if target.from[i] > 0 then foreign[#foreign + 1] = piece end end
    if clothes_ready(foreign, target.donors, open and front() or nil) then return now() >= job.hold end
    job.why = "The clothing could not be loaded"
    return false
end

-- A different order every time: FasterMP remembers failed looks including their order and never tries them again,
-- also for other players who were still missing the clothing.
local function turned(pieces)
    local by, out = math.random(1, #pieces), {}
    for i = 1, #pieces do out[i] = pieces[(i + by - 1) % #pieces + 1] end
    return out
end

local function wear_step()
    if not job then return end
    if now() - job.started > (job.target.donors and 90 or 60) then return end_job(false, job.why or "Timed out") end
    local target = job.target

    if job.asked then
        if target.pieces then
            local state, why, missing = skin.made()
            if state == "made" then return end_job(true) end
            if state == "failed" then
                if missing and #missing > 0 and not (target.donors and job.tries < 3) then return end_job(false, CE_T("%s item(s) are missing from your game", #missing)) end
                job.asked, job.why, job.next_try = false, why, now() + 8.5
            end
        elseif wearing(target) then
            return end_job(true)
        elseif now() - job.asked > 12 then
            job.asked, job.next_try = false, 0
        end
        return
    end

    if now() < job.next_try or not can_change() or not dress_ready() then return end
    job.tries = job.tries + 1
    if job.tries > 5 then return end_job(false, job.why or "The game rejected the character") end
    if target.pieces then
        local ok, done, why = pcall(skin.make, target.model, target.donors and turned(target.pieces) or target.pieces)
        if not ok then return end_job(false, "Invalid items") end
        if done then
            job.asked = now()
        else
            job.why, job.next_try = why, now() + 2
            if why == "too soon" or why == "changing already" then job.tries = job.tries - 1 end
        end
    else
        skin.set(target.model, target.preset)
        job.asked = now()
    end
end

local function export_look(instead)      -- instead: these items in place of those of the look
    if not look or not look.parts then return nil end
    local parts = instead or look.parts
    local out = { model = look.model, shape = CE_CLEAN_SHAPE(shape) }
    if instead or look.custom or not look.preset then
        out.pieces = piece_list(parts)
        local donors, at = donors_of(parts), {}
        if #donors > 0 then
            for i, model in ipairs(donors) do at[model] = i end
            out.donors, out.from = donors, {}
            for i, part in ipairs(parts) do out.from[i] = part.from and at[part.from] or 0 end
        end
    else
        out.preset = look.preset
    end
    return CE_CLEAN_LOOK(out)
end

local function put_shape(value)
    local ok, done = pcall(ped.shape, value or {})
    return ok and done == true
end

-- Bare upper body: for tattoos the preview undresses, on the body tab the real player does. The look keeps its
-- clothing. Women wear a sports top. Global because of the limit of 200 local names.
CE_BARE = {
    on = false,         -- tattoos are open
    off = {},           -- characters for which the game refuses undressing
    top = { f = { "c83cacb1", "a9a944af" }, m = {} },
    shorts = { m = { "711ebc42", "0f7d7025" }, f = { "57b09e81", "3f5507c1" } },       -- when a dress comes off
}
function CE_BARE.strip(parts, model)
    local sex = CE_HEROES[model]
    if not sex or CE_BARE.off[model] or not parts then return nil end
    local out, gone, full, lower = {}, false, false, false
    for _, part in ipairs(parts) do
        local where = place_of(part)
        if where == "top" or where == "outer" or where == "armor" or where == "full" then
            gone, full = true, full or where == "full"
        else
            lower = lower or where == "lower"
            out[#out + 1] = part
        end
    end
    if not gone then return nil end
    local function add(list, category)
        for _, piece in ipairs(list) do
            if skin.states(piece) then out[#out + 1] = { piece = wearable(piece), category = category, clothes = true, story = true }; return true end
        end
        return false
    end
    if sex == "f" and not add(CE_BARE.top.f, "bra") then return nil end
    if full and not lower and not add(CE_BARE.shorts[sex], "shorts") then return nil end
    return #out <= 64 and out or nil
end
function CE_BARE.view(from) return CE_BARE.on and (from.left or 0) == 0 and CE_BARE.strip(from.parts, from.model) or nil end
-- Places the preview again if it should be dressed or undressed. true: a new one is coming.
function CE_BARE.refresh()
    if not open or tab == "body" or not look or not look.parts or not look.row then return false end
    if (CE_BARE.view(look) ~= nil) == (look.row.bare == true) then return false end
    stop_scanning()
    want = { list = { new_row(look) }, look = look, scan = false }
    set_busy("Loading character")
    return true
end
function CE_BARE.failed()
    if not (look and look.row and look.row.bare) then return false end
    CE_BARE.off[look.model] = true
    placed, want = nil, nil
    return CE_BARE.refresh()
end

-- ped.shape only affects the real player, not the preview. So on the body tab the player puts on the character from the
-- editor (without its top), and on the other tabs, as soon as the body shape was changed, the player takes the place of the
-- preview a moment after each click. They get the old character back when the editor closes without "Done".
-- me: back = what they wore before, worn = key of what they wear now, asked = a change is under way.
-- CE_BARE.shown: the player stands there instead of the preview.
function CE_BARE.hide() CE_BARE.shown = false; ped.hide(true) end
function CE_BARE.shaped()
    for name, value in pairs(shape) do if value ~= (name == "size" and 1 or 0) then return true end end
    return false
end
-- true: on this tab the player may take the place of the preview: it is finished and nothing more has to be collected
function CE_BARE.stands()
    if not open or tab == "body" or not CE_BARE.shaped() or not (look and look.parts) then return false end
    if want or not placed or not placed.done or placed.rest then return false end
    local sex = CE_HEROES[look.model]
    if sex and CFG.people_per_style > 0 then
        local c = crowd(sex)
        return (c.ready or now() - c.asked >= 6) and #lacking(sex) == 0
    end
    local into = pool_now()
    return not COLLECTS[tab] or into.rounds >= CFG.auto_rounds or into.dry >= 2
end
function CE_BARE.key(target)
    if target.reset then return "reset" end
    if target.preset then return target.model .. "|" .. target.preset end
    local names = copy(target.pieces)
    table.sort(names)
    return target.model .. "|" .. table.concat(names, ",")
end
function CE_BARE.begin()
    local model, back = hex(skin.current(), 16), nil
    if not model then back = { reset = true }
    elseif applied and applied.target and wearing({ model = model }) then back = applied.target
    else
        local key, list, left = hex(skin.preset(), 8), skin.pieces()
        if key then back = { model = model, preset = key }
        elseif list and #list > 0 and left == 0 then back = { model = model, pieces = piece_list(read_parts(list)) } end
    end
    -- Without a way back the player stays as they are
    CE_BARE.me = { back = back, worn = back and CE_BARE.key(back), refused = {}, tries = 0, next_try = 0, since = now() }
end
-- What the player should wear now; nil if the game refuses it
function CE_BARE.goal(me)
    if not me.back then return nil end
    local how = tab == "body" and "body" or CE_BARE.on and "bare" or "full"
    if me.look ~= look or me.parts ~= look.parts or me.how ~= how then
        me.look, me.parts, me.how, me.goal, me.since = look, look.parts, how, nil, now()
        local bare = how ~= "full" and (look.left or 0) == 0 and CE_BARE.strip(look.parts, look.model)
        local seen = export_look(bare or nil)
        me.stripped = bare and true or false
        if seen and not me.refused[CE_BARE.key(seen)] then me.goal = seen end
    end
    return me.goal
end
function CE_BARE.refuse(me, target)
    me.look, me.since = nil, now()
    if me.how == "body" and me.stripped then
        CE_BARE.off[target.model] = true        -- once more with clothes
    else
        me.refused[CE_BARE.key(target)] = true
    end
end
function CE_BARE.order(target)      -- true if the game accepts the order, otherwise false and why
    if target.reset then skin.reset(); return true end
    if not target.pieces then skin.set(target.model, target.preset); return true end
    local fine, done, why = pcall(skin.make, target.model, target.donors and turned(target.pieces) or target.pieces)
    if not fine then return false, "bad" end
    return done == true, why
end
-- On every change the game places the character 1 m too high, and it would stay there while frozen. So let go briefly
-- until it stands (height no longer changes), as long as it is invisible. true: still falling.
function CE_BARE.falling(me)
    if not me.falls then return false end
    local p = open and player(my_id())
    local z, since = p and p.pos and p.pos.z, now() - me.falls
    local still = z and me.z and math.abs(z - me.z) < 0.01
    me.z = z
    if open and since < 3 and not (since > 0.4 and still) then return true end
    me.falls, me.z = nil, nil
    if open then ped.set({ frozen = true }) end
    return false
end
function CE_BARE.show(other)
    if CE_BARE.shown and CE_BARE.other == other then return end
    CE_BARE.shown, CE_BARE.other = true, other
    if front() then      -- characters the clothing comes from may stay
        local need = look and look.parts and donors_of(look.parts) or {}
        if style then need[#need + 1] = style end
        local rest = with_donors({}, need)
        if #rest == 0 or now() - last_place < 1.1 or not place(rest) or front() then clear_stage() end
    end
    ped.hide(false)
    if tab == "body" then set_busy(false) end
    push_state()
end
function CE_BARE.step()
    local me, on_body = CE_BARE.me, open and tab == "body"
    if job then return end
    local stands = open and CE_BARE.stands()
    if not me then
        if stands or on_body and look and look.parts then CE_BARE.begin() end
        return
    end
    if CE_BARE.falling(me) then return end
    if me.asked then
        local target, done, failed = me.target, false, false
        if target.pieces then
            local state = skin.made()
            done, failed = state == "made", state == "failed"
        elseif target.reset then done = now() - me.asked > 2
        else done = hex(skin.current(), 16) == target.model and hex(skin.preset(), 8) == target.preset end
        if not done and not failed and now() - me.asked < 12 then return end
        me.asked = nil
        if done then
            local home = target == me.back
            me.worn, me.tries = CE_BARE.key(target), 0
            me.next_try = now() + 8.2        -- the game accepts no new change until then, and skin.set doesn't say so
            applied = home and target.model and { model = target.model, key = skin.preset(), pieces = target.pieces, origin = origin_of(target), target = target } or nil
            put_shape(open and shape or not open and saved and saved.shape or nil)
            if open then
                CE_BARE.hide()
                ped.set({ frozen = false })
                me.falls = now()
            end
        else
            me.worn = failed and me.before or "?"
            me.tries, me.next_try = me.tries + 1, now() + 8.5
            if open and target ~= me.back then CE_BARE.refuse(me, target) end
        end
        return
    end

    -- Otherwise the hidden player simply stays as they are: that saves changes.
    if open and not on_body and not stands then return end
    if on_body and not (look and look.parts) then return end
    local target = me.back
    if open then target = CE_BARE.goal(me) end
    if not target then
        if on_body then CE_BARE.show(true)
        elseif not open then CE_BARE.me = nil
        elseif not front() and not want then      -- refused: back to the preview
            want = { list = { new_row(look) }, look = look, scan = false }
            set_busy("Loading character")
        end
        return
    end
    if me.worn == CE_BARE.key(target) then
        if not open then CE_BARE.me = nil; return end
        -- Landed on the preview? Then take it away and fall once more.
        local p = player(my_id())
        if not CE_BARE.shown and front() and p and p.pos and p.pos.z > spot.z - CFG.preview_height + 0.25 and not me.again then
            me.again = true
            clear_stage()
            ped.set({ frozen = false })
            me.falls = now()
            return
        end
        me.again = nil
        CE_BARE.show(false)
        return
    end
    if stands and now() - me.since < 1.2 then return end        -- wait until the clicking stops
    if not open and me.tries > 5 then CE_BARE.me = nil; return ui.notify(CE_T("Your character could not be loaded: %s", CE_T("Timed out"))) end
    if now() < me.next_try or not can_change() then return end
    if target.donors then
        local foreign = {}
        for i, piece in ipairs(target.pieces) do if target.from[i] > 0 then foreign[#foreign + 1] = piece end end
        if not clothes_ready(foreign, target.donors, open and front() or nil) then
            if now() - me.since > 40 then
                me.since, me.tries = now(), me.tries + 1
                if open then CE_BARE.refuse(me, target) end
            end
            return
        end
    end
    local ok, why = CE_BARE.order(target)
    if ok then
        me.asked, me.target, me.before, me.worn = now(), target, me.worn, "?"
        if open then CE_BARE.hide() end
    else
        me.next_try = now() + 1
        if why == "bad" then
            me.tries = me.tries + 1
            if open then CE_BARE.refuse(me, target) end
        end
    end
end

-- Outside the editor only the characters stand there whose clothing nearby players wear.
local function cast_step()
    if open or job or CE_BARE.me or now() - last_place < 1.1 then return end
    if #others == 0 then
        cast_since = nil
        if #stage_rows > 0 then clear_stage() end
        return
    end
    local list, same = with_donors({}, {}), true
    if #list ~= #stage_rows then same = false end
    for _, row in ipairs(list) do if not on_stage(row.model) then same = false end end
    if not same then cast_since = nil; place(list); return end
    if cast_told then return end
    local states = peds.states()
    if type(states) ~= "table" then return end
    for i = 1, #list do if states[i] ~= "here" then cast_since = nil; return end end
    cast_since = cast_since or now()
    if now() - cast_since < 3 then return end
    cast_told = true
    net.emit("chared:cast_ready")
end

----------------------------------------------------------------------------------------------------
-- Opening and closing

-- The game's displays (health bars etc.) get in the way of the editor. Money belongs to the wallet resource and is left alone.
function CE_HUD(hidden)
    if type(hud) ~= "table" or type(hud.hide) ~= "function" then return end
    for _, part in ipairs({ "health", "stamina", "focus", "wanted", "badges", "weapon" }) do pcall(hud.hide, part, hidden) end
end

local function close_editor()
    if not open then return end
    open = false
    CE_HUD(false)
    SendNUIMessage({ action = "close" })
    SetNuiFocus(false, false)
    clear_stage()
    CE_BARE.shown = false
    ped.hide(false)
    ped.set(nil)
    camera.clear(400)
    want, placed, busy_text = nil, nil, false
    look, good, undo, redo, pool, style, style_at = nil, nil, {}, {}, nil, nil, nil
    stop_scanning()
    set_light(nil)
    put_shape(saved and saved.shape)
end

-- A fixed place for the editor (CFG.location). back = where the player was, going = on the way there since,
-- there = arrived, the editor may open.
CE_PLACE = {}
function CE_PLACE.wanted()
    local at = CFG.location
    if type(at) ~= "table" then return nil end
    for _, axis in ipairs({ "x", "y", "z" }) do
        local v = at[axis]
        if type(v) ~= "number" or v ~= v or math.abs(v) >= 100000 then return nil end
    end
    return at
end
function CE_PLACE.away(at)
    local p = player(my_id())
    if not p or not p.pos then return math.huge end
    return math.sqrt((p.pos.x - at.x) ^ 2 + (p.pos.y - at.y) ^ 2 + (p.pos.z - at.z) ^ 2)
end
function CE_PLACE.go()
    local at, p = CE_PLACE.wanted(), player(my_id())
    CE_PLACE.back = CE_PLACE.back or { x = p.pos.x, y = p.pos.y, z = p.pos.z, heading = p.heading or 0 }
    CE_PLACE.going, CE_PLACE.z, CE_PLACE.turned = now(), nil, nil
    if CE_PLACE.away(at) > 1.5 then teleport.to(at.x, at.y, at.z, false, { direct = true }) end
end
function CE_PLACE.turn(heading)
    if type(heading) == "number" and heading == heading and ped.face then pcall(ped.face, heading % 360) end
end

local function open_editor()
    if open or CE_PLACE.going then return end
    if job or CE_BARE.me then return ui.notify(CE_T("You're changing right now. Please wait a moment.")) end
    CE_BARE.on, CE_BARE.off, CE_BARE.shown, CE_BARE.other = false, {}, false, false
    if not can_change() then return ui.notify(CE_T("The editor only works on foot and while conscious.")) end
    if not IsNuiReady() then return ui.notify(CE_T("The interface is still loading. Please try again shortly.")) end
    if CE_PLACE.wanted() and not CE_PLACE.there then return CE_PLACE.go() end
    SetNuiFocusKeepInput(false)
    local ok = SetNuiFocus(true, true)
    if not ok then return ui.notify(CE_T("The interface is not available.")) end

    local p = player(my_id())
    local ground = world.ground(p.pos.x, p.pos.y, p.pos.z + 0.5)
    if not ground or math.abs(ground - p.pos.z) > 2 then ground = p.pos.z - 1 end
    spot = { x = p.pos.x, y = p.pos.y, z = p.pos.z + CFG.preview_height, ground = ground, heading = p.heading or 0 }

    open, tab, undo, redo, good, remembered, lamp = true, "model", {}, {}, nil, false, CFG.lights[CFG.start_light] and CFG.start_light or 1
    cam = { angle = 0, zoom = 1, view = "full" }
    pose.reset()
    shape = copy(saved and saved.shape or {})
    pose.remember(hex(skin.current(), 16), pose.measure(ground))
    shape_ok = put_shape(shape)
    ped.set({ frozen = true })
    ped.hide(true)
    CE_HUD(true)

    local lights = {}
    for i, l in ipairs(CFG.lights) do lights[i] = l.name end
    local build_names = {}
    for i, row in ipairs(CE_BUILDS) do build_names[i] = row[1] end
    for _, check in pairs(story_check) do check.sent = nil end
    people_shown = nil
    SendNUIMessage({ action = "open", lang = CE_LANG(), lang_auto = CE_LANG(true), lang_choice = CE_LANG_CHOICE, camera = { side = CFG.camera_side, views = VIEWS }, shape_rows = CE_SHAPE, shape_most = CE_SHAPE_MOST, builds = build_names, lights = light and lights or {}, light = lamp })
    local model = hex(skin.current(), 16)
    if model and CE_MODELS[model] then
        pool = new_pool(model)
        local list, left = skin.pieces()
        local key = hex(skin.preset(), 8)
        if applied and applied.pieces and list and left == 0 and wearing({ model = model }) then
            local before = {}
            for i, piece in ipairs(applied.pieces) do before[i] = { piece = piece, from = applied.origin[base_of(piece)] } end
            show({ model = model, custom = true, parts = keep_drawn(mark(read_parts(list), applied.origin), before), left = 0 })
        else
            show({ model = model, custom = false, preset = key }, key == nil)
        end
    else
        choose_model(CE_MODELS[bases.m] and bases.m or CFG.default_model, true)
    end
    aim_camera(600)
end

function CE_PLACE.step()
    if CE_PLACE.going then
        local waited, p = now() - CE_PLACE.going, player(my_id())
        if not p or not p.pos or waited < 0.4 or teleport.busy() and waited < 25 then return end
        local still = CE_PLACE.z and math.abs(CE_PLACE.z - p.pos.z) < 0.02
        CE_PLACE.z = p.pos.z
        if not still and waited < 25 then return end
        if not CE_PLACE.turned then      -- turning takes a moment too
            CE_PLACE.turned = now()
            return CE_PLACE.turn(CFG.location.heading)
        end
        if now() - CE_PLACE.turned < 0.5 then return end
        -- If the game didn't let the player go there, the editor opens where they stand.
        CE_PLACE.going, CE_PLACE.there = nil, true
        open_editor()
        CE_PLACE.there = nil
        return
    end
    local back = CE_PLACE.back
    if CE_PLACE.home then
        if teleport.busy() or now() - CE_PLACE.home.since < 0.4 then return end
        CE_PLACE.turn(CE_PLACE.home.heading)
        CE_PLACE.home = nil
        return
    end
    if not back or open or job or CE_BARE.me or teleport.busy() then return end
    CE_PLACE.back = nil
    -- Whoever is somewhere else by now stays there
    if CFG.location_return == false or CE_PLACE.away(CFG.location) > 60 or CE_PLACE.away(back) < 1.5 then return end
    CE_PLACE.home = { since = now(), heading = back.heading }
    teleport.to(back.x, back.y, back.z, false, { direct = true })
end

local function set_tab(name)
    if name == tab then return end
    local was = tab
    tab = name
    if name == "body" then
        -- ped.shape only affects the real player, not the preview character.
        stop_scanning()
        style_at, CE_BARE.shown, CE_BARE.other = nil, false, false
        if CE_BARE.me then CE_BARE.me.look = nil end
        if look.parts then want, placed = nil, nil end      -- otherwise the character is still loading: wait for it
        set_busy("Loading character")
    elseif was == "body" then
        local other = CE_BARE.other
        CE_BARE.other = false        -- until the preview is there, the player stays visible
        if CE_BARE.shown and not other and look and look.parts and not want then
            -- With a changed body shape the player simply stays and only gets their top back
            placed = { list = { same_row(look) }, look = look, states = {}, since = now(), done = true }
            if not CE_BARE.stands() then placed = nil end
        end
        if look and not placed then
            want = { list = { new_row(look) }, look = look, scan = false }
            set_busy("Loading character")
        end
    end
    push_state()
end

local function apply()
    local target = export_look()
    if not target then return say("warning", "The character hasn't finished loading") end
    set_busy("Applying character")
    local function finish(ok, why)
        if not ok then
            set_busy(false)
            -- The preview was paused meanwhile; the state stays for further changes.
            return say("error", "Not applied: %s", CE_T(tostring(why)))
        end
        saved = target
        net.emit("chared:save", target)
        close_editor()
        ui.notify(CE_T("Character applied"))
    end
    local me = CE_BARE.me
    if me and target.pieces and not target.donors and not me.asked and not me.falls and me.worn == CE_BARE.key(target) then
        -- The player already wears exactly this: no second change
        CE_BARE.me = nil
        applied = { model = target.model, key = skin.preset(), pieces = target.pieces, origin = {}, target = target }
        net.emit("chared:dress", target.model, {})
        return finish(true)
    end
    wear(target, finish)
end

----------------------------------------------------------------------------------------------------
-- Buttons of the interface

local actions = {}

function actions.close()
    if job then return say("warning", "The character is being applied") end
    close_editor()
end
function actions.apply()
    if want and want.auto then want = nil; stop_scanning() end
    if not job and (not want or want.back) then want = nil; apply() end
end
function actions.tab(d) if not job and type(d.name) == "string" then set_tab(d.name) end end
function actions.bare(d)
    CE_BARE.on = d.on == true
    if CE_BARE.refresh() then push_state() end
end
function actions.model(d)
    local model = hex(d.model, 16)
    if model then choose_model(model) end
end
function actions.style(d)
    if not (pool and look and look.parts) then return end
    local to = nil
    if d.id ~= false then
        if type(d.id) ~= "string" or not CE_STYLE_NAME(look.model, d.id) then return end
        to = d.id
    end
    if to == style then return end
    if want and want.scan then want = nil end       -- the old style no longer has to be collected
    stop_scanning()
    style, style_at = to, nil
    if to then
        new_pool(to)
        ask_shared(to)
    end
    -- The same person stays, only the background changes.
    if not want then want = { list = { same_row(look) }, look = look, scan = false, back = true } end
    push_state()
end
function actions.roll() if look then choose_model(look.model) end end
function actions.scan() if look and look.parts and not want and placed and placed.done then start_scan() end end
local function travel(from, to)
    local last = table.remove(from)
    if not last then return end
    if look and look.parts then to[#to + 1] = copy(look) end
    remembered = false
    if not pool or pool.model ~= last.model then pool = new_pool(last.model); learn(last.parts, pool) end
    keep_style()
    show(last)
end
function actions.undo() travel(undo, redo) end
function actions.redo() travel(redo, undo) end

local function step(index, count, by)
    if count == 0 then return 0 end
    return (index - 1 + by) % count + 1
end

-- Tile chosen directly; nil if d.to is missing or out of range.
local function chosen(d, low, high)
    local to = d.to
    if type(to) == "number" and to % 1 == 0 and to >= low and to <= high then return to end
end

-- from: character that pick comes from (nil = own). whole: the own face also swaps only head, hair and skin.
local function put_bundle(kind, pick, from, whole)
    local body, clothes = split(look.parts)
    local parts, taken = {}, {}
    local function keep(part) parts[#parts + 1] = copy(part); taken[base_of(part.piece)] = true end
    if kind == "skins" then
        -- Only the body layers including skin tone, the head stays.
        for _, part in ipairs(pick) do keep(part); parts[#parts].from = from end
        for _, part in ipairs(body) do if not (is_skin(part) or taken[base_of(part.piece)]) then keep(part) end end
    elseif kind == "faces" and (from or whole) then
        -- Head, hair and skin of the other person, everything else stays.
        for _, part in ipairs(pick) do keep(part); parts[#parts].from = from end
        for _, part in ipairs(body) do if not (is_skin(part) or is_head(part) or taken[base_of(part.piece)]) then keep(part) end end
    else
        for _, part in ipairs(kind == "faces" and pick or body) do keep(part) end
        for _, part in ipairs(body) do if drawn_cat(part) and not taken[base_of(part.piece)] then keep(part) end end
    end
    for _, part in ipairs(kind == "outfits" and pick or clothes) do
        if not taken[base_of(part.piece)] then
            parts[#parts + 1] = copy(part)
            if kind == "outfits" then parts[#parts].from = from end
        end
    end
    if #parts > 64 then return say("warning", "No more than 64 items") end
    return change_parts(parts)
end

-- Take over face, skin, hair, beard or clothing of a person from the fixed selection.
local HALF = {
    top = { places = { top = true, outer = true, full = true }, name = "This outfit has no top" },
    lower = { places = { lower = true, full = true }, name = "This outfit has no bottoms" },
    shoes = { places = { shoes = true, socks = true }, name = "This outfit has no shoes" },
}
function actions.person(d)
    local sex = look and look.parts and CE_HEROES[look.model]
    if not sex then return end
    local remove = d.remove == true and (d.what == "hair" or d.what == "beard")
    local someone = type(d.n) == "number" and crowd(sex).list[d.n]
    if not someone and not remove then return end
    if d.what == "face" then return put_bundle("faces", PICK.face(someone.parts), someone.from, true) end
    if d.what == "skin" then return put_bundle("skins", PICK.skin(someone.parts), someone.from) end
    if d.what == "outfit" then
        local pick = PICK.outfit(someone.parts)
        if #pick == 0 then return say("info", "This person wears nothing of their own") end
        return put_bundle("outfits", pick, someone.from)
    end
    local pick, off = {}, {}
    if d.what == "hair" or d.what == "beard" then
        pick = remove and {} or PICK[d.what](someone.parts)
        if #pick == 0 and not remove then return end
        off = d.what == "hair" and { hair = true } or { [BEARD_ID] = true }
    else
        local half = HALF[d.what]
        if not half then return end
        for _, part in ipairs(PICK.outfit(someone.parts)) do if half.places[place_of(part)] then pick[#pick + 1] = part end end
        if #pick == 0 then return say("info", half.name) end
        for place in pairs(half.places) do off[place] = true end
        for _, part in ipairs(pick) do for place in pairs(COVERS_UP[place_of(part)] or {}) do off[place] = true end end
    end
    local parts, have, bare, changed = {}, {}, false, false
    for _, part in ipairs(look.parts) do
        if off[place_of(part)] then
            changed = true
            if place_of(part) == "full" then bare = true end
        else parts[#parts + 1] = copy(part); have[base_of(part.piece)] = true end
    end
    for _, part in ipairs(pick) do
        if place_of(part) == "full" then bare = false end
        if not have[base_of(part.piece)] then parts[#parts + 1] = copy(part); changed = true end
    end
    if not changed then return end
    if #parts > 64 then return say("warning", "No more than 64 items") end
    if change_parts(parts) and bare then say("info", "The dress is off now. Choose a top and bottoms too.") end
end

function actions.bundle(d)
    if not (look and look.parts) then return end
    local by = d.by == -1 and -1 or 1
    local _, clothes = split(look.parts)
    local list, index = face_choice()
    if d.kind == "skins" then
        if not CE_HEROES[look.model] then return end
        list = closet().skins
        index = bundle_index(list, skin_parts(look.parts))
    elseif d.kind ~= "faces" then
        list = closet().outfits
        index = bundle_index(list, clothes)
    end
    if #list == 0 or (#list == 1 and index == 1) then return say("info", "Collect more items first") end
    local target = chosen(d, 1, #list) or (index == 0 and 1 or step(index, #list, by))
    if target ~= index then put_bundle((d.kind == "faces" or d.kind == "skins") and d.kind or "outfits", list[target].parts, style) end
end

-- Rolls from what has already been collected. "all" gets a new variant from the game instead.
function actions.random(d)
    if d.area == "all" then return actions.roll() end
    if not (look and look.parts) then return end
    local sex = CFG.people_per_style > 0 and CE_HEROES[look.model]
    if sex and (d.area == "face" or d.area == "outfit") then
        local what, now_worn, others_n = d.area == "face" and "face" or "outfit", worn_people(sex), {}
        for n, someone in ipairs(crowd(sex).list) do
            if n ~= now_worn[what] and #PICK[what](someone.parts) > 0 then others_n[#others_n + 1] = n end
        end
        if #others_n == 0 then return say("info", "The selection is still loading. Try again shortly.") end
        return actions.person({ what = what, n = others_n[math.random(1, #others_n)] })
    end
    if d.area == "face" or d.area == "outfit" then
        local kind = d.area == "face" and "faces" or "outfits"
        local _, clothes = split(look.parts)
        local list, index = face_choice()
        if kind ~= "faces" then list = closet().outfits; index = bundle_index(list, clothes) end
        if #list < 2 then return say("info", "Collect more items first") end
        local target = math.random(1, index == 0 and #list or #list - 1)
        if index > 0 and target >= index then target = target + 1 end
        return put_bundle(kind, list[target].parts, style)
    end
    if d.area ~= "mix" then return end
    local parts, changed = copy(look.parts), false
    for _, part in ipairs(parts) do
        local cat = closet().cats[part.category]
        if part.clothes and cat and not BODY_LAYERS[part.category] and #cat.items > 1 then
            local piece = cat.items[math.random(1, #cat.items)]
            if base_of(piece) ~= base_of(part.piece) then part.piece, part.from, changed = piece, style, true end
        end
    end
    if changed then change_parts(parts) else say("info", "Nothing new this time. Try again.") end
end

function actions.part(d)
    if not (look and look.parts) then return end
    if type(d.id) ~= "string" or BODY_LAYERS[d.id] then return end
    local worn = find_part(d.id)
    local cat = pool.cats[d.id]
    local from = nil
    if CE_HEROES[look.model] and not LOOSE[d.id] and (is_head({ category = d.id }) or is_skin({ category = d.id })) then return end
    if not cat or cat.clothes or LOOSE[d.id] then
        cat, from = closet().cats[d.id], style
        if not cat and worn and (worn.clothes or LOOSE[d.id]) then cat = { items = {}, clothes = worn.clothes } end    -- take off only
    end
    if not cat then return end
    local by = d.by == -1 and -1 or 1
    local lowest = removable(d.id) and 0 or 1   -- 0 = wear nothing
    local index = 0
    if worn then
        for i, piece in ipairs(cat.items) do if base_of(piece) == base_of(worn.piece) then index = i end end
    end
    if #cat.items == 0 and (lowest == 1 or (d.to ~= 0 and d.remove ~= true)) then return end
    if d.to ~= nil and d.remove ~= true and not chosen(d, lowest, #cat.items) then return end     -- doesn't exist
    local span = #cat.items - lowest + 1
    local target = chosen(d, lowest, #cat.items) or (index - lowest + by) % span + lowest
    if d.remove == true then
        if lowest == 1 then return end
        target = 0
    end
    if target == index and (target > 0 or not worn) then return end
    local parts, bare = {}, false
    for _, part in ipairs(look.parts) do
        local off = target > 0 and part.clothes and clash(d.id, part.category)
        if off and slot_of(part.category) == "dress" then bare = true end
        if part.category ~= d.id and not off then parts[#parts + 1] = copy(part) end
    end
    if target > 0 then
        parts[#parts + 1] = { piece = cat.items[target], category = d.id, clothes = cat.clothes, from = from }
        if bare then say("info", "The dress is off now. Choose a top too.") end
    end
    if #parts > 64 then return say("warning", "No more than 64 items") end
    change_parts(parts)
end

-- Put on an item from the story mode catalog, or empty its place with cat and remove.
function actions.story(d)
    local sex = look and look.parts and CE_HEROES[look.model]
    if not sex then return end
    read_story()
    local item = type(d.piece) == "string" and story_at[d.piece] or nil
    local spot_of = STORY_PLACE[item and item.cat or d.cat]
    if not spot_of or (not item and (d.remove ~= true or not STORY_OFF[spot_of[1]])) then return end
    if item then
        if item.sex ~= 0 and item.sex ~= (sex == "m" and 1 or 2) then return end
        for i, part in ipairs(look.parts) do
            if base_of(part.piece) == item.piece then
                if item.cat ~= TATTOO then return end
                local parts = copy(look.parts)      -- a second click takes a tattoo off again
                table.remove(parts, i)
                return change_parts(parts)
            end
        end
        if not skin.states(item.piece) then return say("warning", "The game doesn't know this item right now") end
    end
    local parts, bare, off = {}, false, false
    local covered = item and COVERS_UP[spot_of[1]] or {}
    for _, part in ipairs(look.parts) do
        local where = place_of(part)
        if (where == spot_of[1] and not (item and item.cat == TATTOO)) or covered[where] or (item and item.cat == TATTOO and where == spot_of[1] and base_of(part.piece) == d.swap) then     -- tattoos are added; swap: another version of the same one
            off = true
            if where == "full" and spot_of[1] ~= "full" then bare = true end
        else parts[#parts + 1] = copy(part) end
    end
    if not item and not off then return end
    if item then
        local clothes = item.cat < 32 or item.cat == 40
        parts[#parts + 1] = { piece = wearable(item.piece), category = spot_of[2], clothes = clothes, story = true }
        if bare then say("info", "The dress is off now. Choose a top and bottoms too.") end
    end
    if #parts > 64 then return say("warning", "No more than 64 items") end
    if change_parts(parts) and item and not DRAWN[item.cat] then look.check = item.piece end
end

function actions.color(d)
    if not (look and look.parts) then return end
    local part, at = find_part(d.id)
    if not part or BODY_LAYERS[d.id] then return end
    local states, index = state_info(part.piece)
    if #states < 2 then return end
    local target = chosen(d, 1, #states) or step(index, #states, d.by == -1 and -1 or 1)
    if target == index then return end
    local parts = copy(look.parts)
    parts[at].piece = base_of(part.piece) .. ":" .. hex(states[target], 8)
    change_parts(parts)
end

function actions.shape(d)
    if type(d.name) ~= "string" or type(d.value) ~= "number" then return end
    shape[d.name] = d.value
    shape = CE_CLEAN_SHAPE(shape) or {}
    shape_ok = put_shape(shape)
    if not shape_ok then push_state() end
end
-- Ready-made build: replaces all sliders, the height stays.
function actions.build(d)
    local values = type(d.index) == "number" and CE_BUILD_SHAPE(d.index)
    if not values then return end
    values.size = shape.size
    shape = CE_CLEAN_SHAPE(values) or {}
    shape_ok = put_shape(shape)
    push_state()
end
function actions.shape_reset() shape = {}; shape_ok = put_shape(shape); push_state() end

function actions.camera(d)
    if type(d.angle) == "number" and d.angle == d.angle then cam.angle = -d.angle % 360 end     -- Camera against the drag direction: that way the character follows the mouse
    if type(d.zoom) == "number" and d.zoom == d.zoom then cam.zoom = math.max(0.6, math.min(1.8, d.zoom)) end
    local jump = VIEWS[d.view] and d.view ~= cam.view
    if jump then cam.view = d.view end
    aim_camera(jump and 350 or 90)
end

function actions.light(d)
    if type(d.index) == "number" and CFG.lights[d.index] then lamp = d.index; aim_camera(0) end
end

function actions.slot_save(d)
    local target = export_look()
    local slot = tonumber(d.slot)
    if not (store and target and slot and slot >= 1 and slot <= CFG.slots and slot % 1 == 0) then
        return say("warning", "The character hasn't finished loading")
    end
    local kept = store.get("slots") or {}
    local name = type(d.name) == "string" and string.sub(d.name, 1, 60) or ""
    kept[tostring(slot)] = { name = name, look = target }
    if not pcall(store.set, "slots", kept) then return say("error", "Saving failed") end
    say("success", "Look saved")
    push_state()
end
function actions.slot_load(d)
    local kept = store and store.get("slots") or {}
    local entry = kept[tostring(d.slot)]
    local target = entry and CE_CLEAN_LOOK(entry.look)
    if not target then return say("error", "This look can't be used here") end
    remember()
    if not pool or pool.model ~= target.model then pool = new_pool(target.model) end
    keep_style()
    shape = copy(target.shape or {})
    shape_ok = put_shape(shape)
    if target.pieces then
        -- The categories of the items are only known once the character stands there: then they are read.
        local parts = {}
        local origin = origin_of(target)
        for i, piece in ipairs(target.pieces) do parts[i] = { piece = piece, category = "?", clothes = false, from = origin[base_of(piece)] } end
        show({ model = target.model, custom = true, parts = parts, left = 0, unread = true })
    else
        show({ model = target.model, custom = false, preset = target.preset })
    end
end
function actions.slot_delete(d)
    local kept = store and store.get("slots") or {}
    kept[tostring(d.slot)] = nil
    if store then pcall(store.set, "slots", kept) end
    push_state()
end

function actions.original()
    if job then return end
    skin.reset()
    saved, applied, CE_BARE.me = nil, nil, nil
    net.emit("chared:clear")
    close_editor()
    ui.notify(CE_T("You're getting your original character back"))
end

-- On "Body" the real character stands there, a preview would never finish.
local NEEDS_PREVIEW = { model = true, style = true, roll = true, scan = true, undo = true, redo = true, bundle = true, part = true, story = true, person = true, color = true, random = true, slot_load = true }
local DURING_JOB = { close = true, camera = true, light = true, language = true }

-- Language chosen by the player, kept on their PC; anything unknown = automatic again
do
    local ok, code = pcall(function() return store and store.get("lang") end)
    CE_LANG_CHOICE = ok and CE_LANG_KNOWN(code) and code or nil
end
function actions.language(d)
    CE_LANG_CHOICE = CE_LANG_KNOWN(d.code) and d.code or nil
    if store then pcall(store.set, "lang", CE_LANG_CHOICE or "auto") end
end

RegisterNUICallback("do", function(data, cb)
    cb({ ok = true })
    if not open or type(data) ~= "table" then return end
    if type(data.name) ~= "string" then return end
    if (job and not DURING_JOB[data.name]) or (tab == "body" and NEEDS_PREVIEW[data.name]) then return end
    local run = actions[data.name]
    if run then run(type(data.data) == "table" and data.data or {}) end
end)

----------------------------------------------------------------------------------------------------
-- Server, joining, death

local function restore()
    if saved and not open and not job and not wearing(saved) then
        wear(saved, function(ok, why)
            if not ok then ui.notify(CE_T("Your character could not be loaded: %s", CE_T(tostring(why)))) end
        end)
    end
end

net.on("chared:state", function(target, list)
    saved = type(target) == "table" and target or nil
    if type(list) == "table" then
        for _, row in ipairs(list) do pcall(ped.shape, row.shape, row.id) end
    end
    if saved then
        put_shape(saved.shape)
        if CFG.restore_on_join then
            -- The bundled resource "save" also sets a character on joining and doesn't know mixed
            -- looks. So check twice; restore() does nothing if the character is already right.
            for _, extra in ipairs({ 0, 15000, 30000 }) do set_timeout(CFG.restore_delay_ms + extra, restore) end
        end
    elseif CFG.open_on_first_join then
        set_timeout(CFG.restore_delay_ms, open_editor)
    end
end)

net.on("chared:parts", function(model, list)
    if type(model) ~= "string" or type(list) ~= "table" then return end
    shared[model] = list
    if open and pool and pool.model == model and look and look.parts and placed and placed.done then use_shared(pool); push_state() end
end)

net.on("chared:people", function(model, list, full)
    local sex = CE_PEOPLE_SEX(model)
    if not sex or type(list) ~= "table" then return end
    for _, texts in ipairs(list) do add_person(sex, model, texts) end
    if full == true then crowd(sex).tries[model] = 3 end
end)

local function show_people(sex)
    if open and look and CE_HEROES[look.model] == sex then push_people(sex); push_state() end
end

net.on("chared:people_done", function(sex)
    if not people[sex] then return end
    people[sex].ready = true
    show_people(sex)
end)

net.on("chared:people_reset", function(sex)
    people[sex], people_out = nil, {}
    show_people(sex)
end)

net.on("chared:cast", function(list)
    others = {}
    for _, model in ipairs(type(list) == "table" and list or {}) do
        if type(model) == "string" and CE_MODELS[model] and #others < 12 then others[#others + 1] = model end
    end
end)

-- Someone just joined and still sees me in default clothing: change once again.
net.on("chared:renew", function()
    if saved and saved.donors and not open and not job and wearing(saved) then wear(saved) end
end)

net.on("chared:note", function(text) ui.notify(tostring(text)) end)

net.on("chared:shape", function(id, value)
    if id ~= my_id() then pcall(ped.shape, value or {}, id) end
end)

net.on("chared:saved", function(ok, why)
    if not ok then ui.notify(CE_T("Character not saved: %s", CE_T(tostring(why)))) end
end)

on("own_died", function()
    CE_PLACE.going, CE_PLACE.back, CE_PLACE.home = nil, nil, nil
    close_editor()
end)
on("own_respawned", function()
    if CFG.restore_on_join then set_timeout(3000, restore) end
end)
on("nui_unloaded", close_editor)
on("tick", pose.tick)
on("resource_stopping", function()
    close_editor()
    if CE_BARE.me and CE_BARE.me.back and CE_BARE.me.worn ~= CE_BARE.key(CE_BARE.me.back) then pcall(CE_BARE.order, CE_BARE.me.back) end
    if #stage_rows > 0 then clear_stage() end
    SetNuiFocus(false, false)
    local back = CE_PLACE.back
    if back and CFG.location_return ~= false then pcall(teleport.to, back.x, back.y, back.z, false, { direct = true }) end
end)

register_command(CFG.command, open_editor, { help = "Open the character editor" })
set_interval(1000, function() send_parts(); send_person() end)
set_interval(150, function() preview_step(); wear_step(); CE_BARE.step(); cast_step(); story_step(); CE_PLACE.step() end)

-- Only report once the player is really in the world.
local hello
hello = set_interval(1000, function()
    local id = my_id()
    local p = id and player(id)
    if p and p.pos and not teleport.busy() then
        clear_timer(hello)
        net.emit("chared:hello")
    end
end)
