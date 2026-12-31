local MOD = galactictest.modname

local MARS_BOTTOM  = 7200
local MARS_BEDROCK = 7202
local MARS_SURFACE = 7264
local RELIEF_MAX   = 90
local RELIEF_LIMIT = 30
local REGOLITH_DEPTH = 2
local CAVE_FLOOR   = 7214
local CAVE_HEIGHT  = 9
local MOUNTAIN_CELL = 130

galactictest.mars = {
    bottom = MARS_BOTTOM,
    surface = MARS_SURFACE,
    relief_max = RELIEF_MAX,
    gravity = 0.38,
    jump = 0.85,
}

function galactictest.mars.find_surface(x, z)
    for y = MARS_SURFACE + RELIEF_MAX, MARS_BOTTOM, -1 do
        if core.get_node({x = x, y = y, z = z}).name ~= "air" then
            return y
        end
    end
    return nil
end

-- ===== Mars blocks =====

core.register_node(MOD .. ":mars_regolith", {
    description = "Mars Regolith",
    tiles = {MOD .. "_mars_regolith.png"},
    groups = {cracky = 3},
    sounds = default.node_sound_stone_defaults(),
})

core.register_node(MOD .. ":mars_stone", {
    description = "Mars Stone",
    tiles = {MOD .. "_mars_stone.png"},
    groups = {cracky = 3, stone = 1},
    drop = MOD .. ":mars_cobble",
    sounds = default.node_sound_stone_defaults(),
})

core.register_node(MOD .. ":mars_cobble", {
    description = "Mars Cobblestone",
    tiles = {MOD .. "_mars_cobble.png"},
    groups = {cracky = 3, stone = 2},
    sounds = default.node_sound_stone_defaults(),
})

core.register_node(MOD .. ":mars_vine", {
    description = "Mars Vine",
    drawtype = "plantlike",
    tiles = {MOD .. "_mars_vine.png"},
    paramtype = "light",
    light_source = 8,
    walkable = false,
    climbable = true,
    sunlight_propagates = true,
    groups = {snappy = 3},
    sounds = default.node_sound_leaves_defaults(),
})

local SLUDGE_COLOR = "^[colorize:#2f8f3a:190"

local function water_tile(texture, length, culling)
    return {
        name = texture .. SLUDGE_COLOR,
        backface_culling = culling,
        animation = {type = "vertical_frames", aspect_w = 16, aspect_h = 16, length = length},
    }
end

local SOURCE = "default_water_source_animated.png"
local FLOWING = "default_water_flowing_animated.png"

local function register_sludge(name, extra)
    local def = {
        description = "Bacterial Sludge",
        use_texture_alpha = "blend",
        paramtype = "light",
        light_source = 3,
        walkable = false,
        pointable = false,
        diggable = false,
        buildable_to = true,
        drop = "",
        drowning = 1,
        damage_per_second = 3,
        liquid_alternative_source = MOD .. ":bacterial_sludge",
        liquid_alternative_flowing = MOD .. ":bacterial_sludge_flowing",
        liquid_viscosity = 7,
        liquid_renewable = false,
        liquid_range = 2,
        post_effect_color = {a = 180, r = 30, g = 110, b = 40},
        groups = {liquid = 3},
    }
    for key, value in pairs(extra) do
        def[key] = value
    end
    core.register_node(name, def)
end

register_sludge(MOD .. ":bacterial_sludge", {
    drawtype = "liquid",
    tiles = {
        water_tile(SOURCE, 2, false),
        water_tile(SOURCE, 2, true),
    },
    liquidtype = "source",
})

register_sludge(MOD .. ":bacterial_sludge_flowing", {
    drawtype = "flowingliquid",
    tiles = {SOURCE .. SLUDGE_COLOR},
    special_tiles = {
        water_tile(FLOWING, 0.5, false),
        water_tile(FLOWING, 0.5, true),
    },
    paramtype2 = "flowingliquid",
    liquidtype = "flowing",
    groups = {liquid = 3, not_in_creative_inventory = 1},
})

-- ===== Mars terrain generation =====

local c_air     = core.CONTENT_AIR
local c_bedrock = core.get_content_id(MOD .. ":bedrock")
local c_stone   = core.get_content_id(MOD .. ":mars_stone")
local c_regolith = core.get_content_id(MOD .. ":mars_regolith")
local c_vine    = core.get_content_id(MOD .. ":mars_vine")
local c_sludge  = core.get_content_id(MOD .. ":bacterial_sludge")

local function params(scale, spread, seed, octaves)
    return {
        offset = 0,
        scale = scale,
        spread = {x = spread, y = spread, z = spread},
        seed = seed,
        octaves = octaves,
        persist = 0.5,
        lacunarity = 2.0,
    }
end

local np_relief = params(16, 220, 8137, 4)
local np_cave   = params(1, 70, 5521, 3)
local np_pool   = params(1, 24, 9043, 2)

local noise_relief, noise_cave, noise_pool
local mountains = {}

local function cell_random(cx, cz, salt)
    local seed = (cx * 73856093 + cz * 19349663 + salt) % 2147483647
    return PcgRandom(seed)
end

local function get_mountain(cx, cz)
    local key = cx .. ":" .. cz
    if mountains[key] == nil then
        local random = cell_random(cx, cz, 4099)
        if random:next(1, 100) <= 45 then
            mountains[key] = {
                x = cx * MOUNTAIN_CELL + random:next(0, MOUNTAIN_CELL - 1),
                z = cz * MOUNTAIN_CELL + random:next(0, MOUNTAIN_CELL - 1),
                radius = random:next(30, 55),
                height = random:next(28, 55),
            }
        else
            mountains[key] = false
        end
    end
    return mountains[key]
end

local function mountain_height(x, z)
    local height = 0
    local cx, cz = math.floor(x / MOUNTAIN_CELL), math.floor(z / MOUNTAIN_CELL)
    for i = cx - 1, cx + 1 do
        for j = cz - 1, cz + 1 do
            local m = get_mountain(i, j)
            if m then
                local d = math.sqrt((x - m.x) ^ 2 + (z - m.z) ^ 2)
                if d < m.radius then
                    height = math.max(height,
                        m.height * (0.5 + 0.5 * math.cos(math.pi * d / m.radius)))
                end
            end
        end
    end
    return height
end

local function surface_at(x, z)
    local relief = noise_relief:get_2d({x = x, y = z})
    relief = math.max(-RELIEF_LIMIT, math.min(RELIEF_LIMIT, relief))
    local y = math.floor(MARS_SURFACE + relief + mountain_height(x, z) + 0.5)
    return math.min(MARS_SURFACE + RELIEF_MAX, y)
end

galactictest.mars.surface_at = surface_at

local function cave_ceiling(x, z, surface)
    local strength = noise_cave:get_2d({x = x, y = z}) - 0.45
    if strength <= 0 then
        return nil
    end
    local height = math.floor(math.min(1, strength * 2.5) * CAVE_HEIGHT) + 2
    return math.min(CAVE_FLOOR + height, surface - 6)
end

local data = {}

core.register_on_generated(function(minp, maxp)
    if maxp.y < MARS_BOTTOM or minp.y > MARS_SURFACE + RELIEF_MAX then
        return
    end

    if not noise_relief then
        noise_relief = core.get_perlin(np_relief)
        noise_cave = core.get_perlin(np_cave)
        noise_pool = core.get_perlin(np_pool)
    end

    local vm, emin, emax = core.get_mapgen_object("voxelmanip")
    vm:get_data(data)
    local area = VoxelArea(emin, emax)

    local y_from = math.max(minp.y, MARS_BOTTOM)

    for z = minp.z, maxp.z do
        for x = minp.x, maxp.x do
            local surface = surface_at(x, z)
            local ceiling = cave_ceiling(x, z, surface)
            local pool = ceiling and noise_pool:get_2d({x = x, y = z}) > 0.25
            local vine = ceiling and not pool
                and cell_random(x, z, 1543):next(1, 1000) <= 4

            for y = y_from, math.min(maxp.y, surface) do
                local id
                if y <= MARS_BEDROCK then
                    id = c_bedrock
                elseif y <= surface - REGOLITH_DEPTH then
                    id = c_stone
                else
                    id = c_regolith
                end

                if ceiling then
                    if y == CAVE_FLOOR and pool then
                        id = c_sludge
                    elseif y > CAVE_FLOOR and y <= ceiling then
                        id = vine and c_vine or c_air
                    end
                end

                data[area:index(x, y, z)] = id
            end
        end
    end

    vm:set_data(data)
    vm:set_lighting({day = 0, night = 0})
    vm:calc_lighting()
    vm:update_liquids()
    vm:write_to_map()
end)

-- ===== Debug =====

core.register_chatcommand("mars", {
    description = "Teleport to the Mars surface (debug)",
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
            {x = x - 16, y = MARS_BOTTOM - 8, z = z - 16},
            {x = x + 16, y = MARS_SURFACE + RELIEF_MAX + 8, z = z + 16},
            function(blockpos, action, calls_remaining)
                local target = core.get_player_by_name(name)
                if calls_remaining > 0 or not target then
                    return
                end
                local surface = galactictest.mars.find_surface(x, z)
                if surface then
                    target:set_pos({x = x + 0.5, y = surface + 2, z = z + 0.5})
                end
            end
        )
        return true
    end,
})
