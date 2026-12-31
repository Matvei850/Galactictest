local MOD = galactictest.modname

local BEDROCK = 7202
local CAVE_FLOOR = 7214
local ROOF = 6
local TUNNEL_WIDTH = 0.09

local c_air      = core.CONTENT_AIR
local c_stone    = core.get_content_id(MOD .. ":mars_stone")
local c_regolith = core.get_content_id(MOD .. ":mars_regolith")

local function params(seed)
    return {
        offset = 0,
        scale = 1,
        spread = {x = 40, y = 40, z = 40},
        seed = seed,
        octaves = 3,
        persist = 0.5,
        lacunarity = 2.0,
    }
end

local map_a, map_b
local tunnel_a, tunnel_b = {}, {}
local data = {}

core.register_on_generated(function(minp, maxp)
    local mars = galactictest.mars
    if maxp.y <= BEDROCK or minp.y > mars.surface + mars.relief_max then
        return
    end

    local sx, sy = maxp.x - minp.x + 1, maxp.y - minp.y + 1
    if not map_a then
        local size = {x = sx, y = sy, z = maxp.z - minp.z + 1}
        map_a = core.get_perlin_map(params(3307), size)
        map_b = core.get_perlin_map(params(6151), size)
    end
    map_a:get_3d_map_flat(minp, tunnel_a)
    map_b:get_3d_map_flat(minp, tunnel_b)

    local vm, emin, emax = core.get_mapgen_object("voxelmanip")
    vm:get_data(data)
    local area = VoxelArea(emin, emax)

    for z = minp.z, maxp.z do
        for x = minp.x, maxp.x do
            local top = math.min(maxp.y, mars.surface_at(x, z) - ROOF)
            for y = math.max(minp.y, BEDROCK + 1), top do
                local i = (z - minp.z) * sx * sy + (y - minp.y) * sx + (x - minp.x) + 1
                if y ~= CAVE_FLOOR and y ~= CAVE_FLOOR - 1
                        and math.abs(tunnel_a[i]) < TUNNEL_WIDTH
                        and math.abs(tunnel_b[i]) < TUNNEL_WIDTH then
                    local index = area:index(x, y, z)
                    if data[index] == c_stone or data[index] == c_regolith then
                        data[index] = c_air
                    end
                end
            end
        end
    end

    vm:set_data(data)
    vm:set_lighting({day = 0, night = 0})
    vm:calc_lighting()
    vm:write_to_map()
end)
