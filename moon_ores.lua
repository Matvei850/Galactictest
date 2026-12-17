local MOD = galactictest.modname

-- ===== syrok =====

core.register_craftitem(MOD .. ":syrok", {
    description = "Syrok",
    inventory_image = MOD .. "_syrok.png",
    on_use = core.item_eat(2),
})

-- ===== ore nodes =====

core.register_node(MOD .. ":moon_copper_ore", {
    description = "Moon Copper Ore",
    tiles = {MOD .. "_moon_stone.png^default_mineral_copper.png"},
    groups = {cracky = 3},
    drop = "default:copper_lump",
    sounds = default.node_sound_stone_defaults(),
})

core.register_node(MOD .. ":moon_tin_ore", {
    description = "Moon Tin Ore",
    tiles = {MOD .. "_moon_stone.png^default_mineral_tin.png"},
    groups = {cracky = 3},
    drop = "default:tin_lump",
    sounds = default.node_sound_stone_defaults(),
})

core.register_node(MOD .. ":moon_syrok_ore", {
    description = "Moon Syrok Ore",
    tiles = {MOD .. "_moon_stone.png^" .. MOD .. "_mineral_syrok.png"},
    groups = {cracky = 3},
    drop = MOD .. ":syrok",
    sounds = default.node_sound_stone_defaults(),
})

-- ===== ore settings =====

galactictest.moon_ores = {
    {name = MOD .. ":moon_copper_ore", clusters = 12, size = 3},
    {name = MOD .. ":moon_tin_ore",    clusters = 8,  size = 2},
    {name = MOD .. ":moon_syrok_ore",  clusters = 6,  size = 2},
}

galactictest.moon_ore_ymin = galactictest.moon.bottom + 3
galactictest.moon_ore_ymax = galactictest.moon.surface - galactictest.moon.relief_max - 3
galactictest.moon_ore_data = {}

-- ===== generation =====

function galactictest.moon_place_cluster(data, area, stone, ore, cx, cy, cz, radius)
    for z = cz - radius, cz + radius do
        for y = cy - radius, cy + radius do
            for x = cx - radius, cx + radius do
                if area:contains(x, y, z)
                        and (x - cx) ^ 2 + (y - cy) ^ 2 + (z - cz) ^ 2 <= radius ^ 2 + 1
                        and data[area:index(x, y, z)] == stone then
                    data[area:index(x, y, z)] = ore
                end
            end
        end
    end
end

function galactictest.moon_generate_ores(minp, maxp, blockseed, vm, emin, emax, data, area, pr)
    data = vm:get_data(galactictest.moon_ore_data)
    area = VoxelArea(emin, emax)
    pr = PseudoRandom(blockseed)

    for _, ore in ipairs(galactictest.moon_ores) do
        for i = 1, ore.clusters do
            galactictest.moon_place_cluster(data, area,
                core.get_content_id(MOD .. ":moon_stone"),
                core.get_content_id(ore.name),
                pr:next(minp.x, maxp.x),
                pr:next(math.max(minp.y, galactictest.moon_ore_ymin),
                    math.min(maxp.y, galactictest.moon_ore_ymax)),
                pr:next(minp.z, maxp.z),
                pr:next(1, ore.size))
        end
    end

    vm:set_data(data)
    vm:write_to_map()
end

core.register_on_generated(function(minp, maxp, blockseed)
    if maxp.y < galactictest.moon_ore_ymin or minp.y > galactictest.moon_ore_ymax then
        return
    end
    galactictest.moon_generate_ores(minp, maxp, blockseed,
        core.get_mapgen_object("voxelmanip"))
end)
