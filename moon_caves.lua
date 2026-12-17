local MOD = galactictest.modname
local moon = galactictest.moon

-- ===== Cave settings =====
local CAVE_WIDTH = 0.07     
local FLOOR = 3             


local OPENING_DEPTH = 12
local OPENING_BOOST = 3

local np_cave1 = {
    offset = 0, scale = 1,
    spread = {x = 48, y = 24, z = 48},   
    seed = 3201,
    octaves = 3, persist = 0.5, lacunarity = 2.0,
}
local np_cave2 = {
    offset = 0, scale = 1,
    spread = {x = 48, y = 24, z = 48},
    seed = 8814,
    octaves = 3, persist = 0.5, lacunarity = 2.0,
}

local c_stone = core.get_content_id(MOD .. ":moon_stone")
local c_regolith = core.get_content_id(MOD .. ":moon_regolith")
local c_air = core.CONTENT_AIR

local data = {}           
local buf1, buf2 = {}, {} 
local noise1, noise2     
local surface_of = {}     


core.register_on_generated(function(minp, maxp, blockseed)
    local y_lo = moon.bottom + FLOOR
    local y_hi = moon.surface + moon.relief_max
    if maxp.y < y_lo or minp.y > y_hi then
        return
    end

    local vm, emin, emax = core.get_mapgen_object("voxelmanip")
    vm:get_data(data)
    local area = VoxelArea(emin, emax)

    local sx = maxp.x - minp.x + 1
    local sy = maxp.y - minp.y + 1
    local sz = maxp.z - minp.z + 1
    if not noise1 then
        noise1 = core.get_perlin_map(np_cave1, {x = sx, y = sy, z = sz})
        noise2 = core.get_perlin_map(np_cave2, {x = sx, y = sy, z = sz})
    end
    local n1 = noise1:get_3d_map_flat(minp, buf1)
    local n2 = noise2:get_3d_map_flat(minp, buf2)

   
    
    local y_top = math.min(maxp.y, y_hi)
    local ci = 1
    for z = minp.z, maxp.z do
        for x = minp.x, maxp.x do
            local found = nil
            for y = y_top, y_lo, -1 do
                if data[area:index(x, y, z)] ~= c_air then
                    found = y
                    break
                end
            end
            if found == maxp.y then
                found = nil   -- surface is above this chunk: unknown
            end
            surface_of[ci] = found or false
            ci = ci + 1
        end
    end

    local carved = false
    local ni = 1   

    for z = minp.z, maxp.z do
        for y = minp.y, maxp.y do
            for x = minp.x, maxp.x do
                if y >= y_lo and y <= y_hi then
                    local width = CAVE_WIDTH
                    local surface = surface_of[(z - minp.z) * sx + (x - minp.x) + 1]
                    if surface then
                        local depth = surface - y
                        if depth >= 0 and depth < OPENING_DEPTH then
                            width = CAVE_WIDTH * (1 + (OPENING_BOOST - 1)
                                * (1 - depth / OPENING_DEPTH))
                        end
                    end

                    if math.abs(n1[ni]) < width and math.abs(n2[ni]) < width then
                        local vi = area:index(x, y, z)
                        local id = data[vi]
                        if id == c_stone or id == c_regolith then
                            data[vi] = c_air
                            carved = true
                        end
                    end
                end
                ni = ni + 1
            end
        end
    end

    if carved then
        vm:set_data(data)
        vm:calc_lighting()
        vm:update_liquids()
        vm:write_to_map()
    end
end)