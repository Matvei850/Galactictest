local MOD = galactictest.modname

local EARTH_LIMIT  = 5000
local MOON_BOTTOM  = 6000   
local BEDROCK_TOP  = 6002  
local MOON_CEILING = 6700
local MOON_SURFACE = 6064 
local RELIEF_MAX   = 30      
local REGOLITH_DEPTH = 2    

galactictest.moon = {
    bottom = MOON_BOTTOM,
    surface = MOON_SURFACE,
    relief_max = RELIEF_MAX,
    earth_limit = EARTH_LIMIT, 
    ceiling = MOON_CEILING,
}

function galactictest.moon.find_surface(x, z)
    for y = MOON_SURFACE + RELIEF_MAX, MOON_BOTTOM, -1 do
        if core.get_node({x = x, y = y, z = z}).name ~= "air" then
            return y
        end
    end
    return nil
end

-- ===== Moon blocks =====

core.register_node(MOD .. ":moon_regolith", {
    description = "Moon Regolith",
    tiles = {MOD .. "_moon_regolith.png"},
    groups = {cracky = 3, stone = 1},
    sounds = default.node_sound_stone_defaults(),
})

core.register_node(MOD .. ":moon_stone", {
    description = "Moon Stone",
    tiles = {MOD .. "_moon_stone.png"},
    groups = {cracky = 3, stone = 1},
    drop = MOD .. ":moon_cobble",
    sounds = default.node_sound_stone_defaults(),
})

core.register_node(MOD .. ":moon_cobble", {
    description = "Moon Cobblestone",
    tiles = {MOD .. "_moon_cobble.png"},
    groups = {cracky = 3, stone = 2},
    sounds = default.node_sound_stone_defaults(),
})

core.register_node(MOD .. ":bedrock", {
    description = "Bedrock",
    tiles = {MOD .. "_bedrock.png"},
    groups = {unbreakable = 1, not_in_creative_inventory = 1},
    diggable = false,
    is_ground_content = false,
    sounds = default.node_sound_stone_defaults(),
})

-- ===== Moon terrain generation =====

local c_bedrock = core.get_content_id(MOD .. ":bedrock")
local c_stone   = core.get_content_id(MOD .. ":moon_stone")
local c_regolith = core.get_content_id(MOD .. ":moon_regolith")

local np_relief = {
    offset = 0,
    scale = 14,
    spread = {x = 180, y = 180, z = 180},
    seed = 5921,
    octaves = 4,
    persist = 0.5,
    lacunarity = 2.0,
}

local data = {}          
local noise_buf = {}     
local noise_obj          
core.register_on_generated(function(minp, maxp, blockseed)
    if maxp.y < MOON_BOTTOM or minp.y > MOON_SURFACE + RELIEF_MAX then
        return
    end

    local vm, emin, emax = core.get_mapgen_object("voxelmanip")
    vm:get_data(data)
    local area = VoxelArea(emin, emax)
    local ystride = area.ystride

    local sx = maxp.x - minp.x + 1
    local sz = maxp.z - minp.z + 1
    if not noise_obj then
       noise_obj = core.get_perlin_map(np_relief, {x = sx, y = sz, z = 1})
    end
    local heights = noise_obj:get_2d_map_flat({x = minp.x, y = minp.z}, noise_buf)

    local y_from = math.max(minp.y, MOON_BOTTOM)
    local index = 1

    for z = minp.z, maxp.z do
        for x = minp.x, maxp.x do
            local surface = math.floor(MOON_SURFACE + heights[index] + 0.5)
            index = index + 1
            surface = math.max(MOON_SURFACE - RELIEF_MAX,
                math.min(MOON_SURFACE + RELIEF_MAX, surface))

            local regolith_from = surface - REGOLITH_DEPTH + 1
            local y_to = math.min(maxp.y, surface)

            local vi = area:index(x, y_from, z)
            for y = y_from, y_to do
                if y <= BEDROCK_TOP then
                    data[vi] = c_bedrock
                elseif y < regolith_from then
                    data[vi] = c_stone
                else
                    data[vi] = c_regolith
                end
                vi = vi + ystride
            end
        end
    end

    vm:set_data(data)
    vm:calc_lighting()
    vm:update_liquids()
    vm:write_to_map()
end)

-- ===== Height limit on Earth =====

local timer = 0
local warned = {}   -- name -> time of the last warning

core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < 0.2 then
        return
    end
    timer = 0

    local now = core.get_gametime()
    for _, player in ipairs(core.get_connected_players()) do
        local pos = player:get_pos()
        local limit
        if pos.y > EARTH_LIMIT and pos.y < MOON_BOTTOM then
            limit = EARTH_LIMIT
        elseif pos.y > MOON_CEILING and pos.y < galactictest.mars.bottom then
            limit = MOON_CEILING
        end
        if limit then
            pos.y = limit
            player:set_pos(pos)

            local name = player:get_player_name()
            if not warned[name] or now - warned[name] >= 3 then
                warned[name] = now
                core.chat_send_player(name, "You cannot go any higher.")
            end
        end
    end
end)

core.register_on_leaveplayer(function(player)
    warned[player:get_player_name()] = nil
end)

-- ===== No breathable air on the moon =====

galactictest.register_vacuum_check(function(pos, player)
    return pos.y >= MOON_BOTTOM
end)

-- ===== Debug =====

local function find_surface(x, z)
    for y = MOON_SURFACE + RELIEF_MAX, MOON_BOTTOM, -1 do
        if core.get_node({x = x, y = y, z = z}).name ~= "air" then
            return y
        end
    end
    return nil
end

core.register_chatcommand("moon", {
    description = "Teleport to the moon surface under you (debug)",
    privs = {teleport = true},
    func = function(name)
        local player = core.get_player_by_name(name)
        if not player then
            return false, "Player not found"
        end
        local p = player:get_pos()
        local x, z = math.floor(p.x), math.floor(p.z)

        core.chat_send_player(name, "Loading the area...")
        core.emerge_area(
            {x = x - 16, y = MOON_BOTTOM - 8, z = z - 16},
            {x = x + 16, y = MOON_SURFACE + RELIEF_MAX + 8, z = z + 16},
            function(blockpos, action, calls_remaining)
                if calls_remaining > 0 then
                    return
                end
                local surface = find_surface(x, z)
                if not surface then
                    core.chat_send_player(name, "No moon here (this part of the world was generated without it).")
                    return
                end
                core.chat_send_player(name, "Surface at y=" .. surface ..
                    ": " .. core.get_node({x = x, y = surface, z = z}).name)
                player:set_pos({x = x + 0.5, y = surface + 2, z = z + 0.5})
            end
        )
        return true
    end,
})

-- ===== Life on the moon: low gravity, no spacesuit = slowly dying =====

local MOON_GRAVITY = 0.165       
local MOON_JUMP = 0.7            
local DAMAGE = 1                 
local DAMAGE_INTERVAL = 2       
local WARN_INTERVAL = 10         

-- no 3d_armor means no spacesuit can exist, so nobody is punished
local function has_spacesuit(player)
    if galactictest.has_spacesuit then
        return galactictest.has_spacesuit(player)
    end
    return true
end

local on_moon = {}      
local damage_acc = {}   
local warn_acc = {}     
local moon_timer = 0

core.register_globalstep(function(dtime)
    moon_timer = moon_timer + dtime
    if moon_timer < 0.5 then
        return
    end
    local dt = moon_timer
    moon_timer = 0

    for _, player in ipairs(core.get_connected_players()) do
        local name = player:get_player_name()
        local pos = player:get_pos()

        if pos.y >= MOON_BOTTOM then
            local gravity, jump = MOON_GRAVITY, MOON_JUMP
            if pos.y >= galactictest.mars.bottom then
                gravity, jump = galactictest.mars.gravity, galactictest.mars.jump
            end
            local o = player:get_physics_override()
            if math.abs(o.gravity - gravity) > 0.001
                    or math.abs(o.jump - jump) > 0.001 then
                player:set_physics_override({gravity = gravity, jump = jump})
            end
            on_moon[name] = true

            if has_spacesuit(player) then
                damage_acc[name] = nil
            else
                local warn = (warn_acc[name] or WARN_INTERVAL) + dt
                if warn >= WARN_INTERVAL then
                    warn = 0
                    core.chat_send_player(name,
                        "You are not wearing a full spacesuit! You are dying.")
                end
                warn_acc[name] = warn

                local acc = (damage_acc[name] or 0) + dt
                if acc >= DAMAGE_INTERVAL then
                    acc = 0
                    player:set_hp(math.max(0, player:get_hp() - DAMAGE),
                        {type = "set_hp", from = "mod"})
                end
                damage_acc[name] = acc
            end

        elseif on_moon[name] then
            player:set_physics_override({gravity = 1, jump = 1})
            on_moon[name] = nil
            damage_acc[name] = nil
            warn_acc[name] = nil
        end
    end
end)

core.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    on_moon[name] = nil
    damage_acc[name] = nil
    warn_acc[name] = nil
end)
