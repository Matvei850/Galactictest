local MOD = galactictest.modname

local CHANCE = 12
local DEPTH = 9
local BRICK = MOD .. ":moon_dungeon_brick"
local CHEST = MOD .. ":chest_t1"

local LOOT = {
    {MOD .. ":schematic_t2", 1, 1},
    {MOD .. ":air_tank_medium", 1, 1},
    {MOD .. ":bucket_fuel", 1, 2},
    {"default:diamond", 1, 8},
    {MOD .. ":air_gear", 1, 2},
    {"technic:red_energy_crystal", 1, 1},
    {"default:pick_diamond", 1, 1},
    {"default:sword_diamond", 1, 1},
    {"default:mese_crystal", 1, 10},
}

-- ===== blocks =====

core.register_node(BRICK, {
    description = "Moon Dungeon Brick",
    tiles = {MOD .. "_moon_dungeon_brick.png"},
    groups = {cracky = 2},
    is_ground_content = false,
    sounds = default.node_sound_stone_defaults(),
})

local KEY = MOD .. ":key_t1"

local function chest_formspec()
    return "size[8,8.5;]" ..
        "label[0,0;Moon Chest]" ..
        "list[context;main;0,0.5;8,3;]" ..
        "list[current_player;main;0,4.5;8,4;]" ..
        "listring[context;main]" ..
        "listring[current_player;main]"
end

core.register_node(CHEST, {
    description = "Chest Tier 1",
    paramtype2 = "facedir",
    tiles = {
        MOD .. "_moon_chest_top.png",
        MOD .. "_moon_chest_top.png",
        MOD .. "_moon_chest_side.png",
        MOD .. "_moon_chest_side.png",
        MOD .. "_moon_chest_side.png",
        MOD .. "_moon_chest_front.png",
    },
    groups = {cracky = 2},
    is_ground_content = false,
    sounds = default.node_sound_metal_defaults(),
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        meta:get_inventory():set_size("main", 24)
        meta:set_string("infotext", "Moon Chest (locked)")
    end,
    on_rightclick = function(pos, node, clicker, itemstack)
        local meta = core.get_meta(pos)
        local name = clicker:get_player_name()
        if meta:get_int("unlocked") == 1 or core.is_protected(pos, name) then
            return itemstack
        end
        if itemstack:get_name() ~= KEY then
            core.chat_send_player(name, "The chest is locked. You need a key.")
            return itemstack
        end
        meta:set_int("unlocked", 1)
        meta:set_string("formspec", chest_formspec())
        meta:set_string("infotext", "Moon Chest")
        itemstack:take_item()
        return itemstack
    end,
    can_dig = function(pos)
        local meta = core.get_meta(pos)
        return meta:get_int("unlocked") == 1 and meta:get_inventory():is_empty("main")
    end,
    allow_metadata_inventory_put = function()
        return 0
    end,
    allow_metadata_inventory_move = function()
        return 0
    end,
    allow_metadata_inventory_take = function(pos, listname, index, stack, player)
        if core.get_meta(pos):get_int("unlocked") ~= 1
                or core.is_protected(pos, player:get_player_name()) then
            return 0
        end
        return stack:get_count()
    end,
})

-- ===== building =====

local function fill(origin, x1, x2, y1, y2, z1, z2, name)
    local positions = {}
    for x = x1, x2 do
        for y = y1, y2 do
            for z = z1, z2 do
                table.insert(positions, vector.add(origin, {x = x, y = y, z = z}))
            end
        end
    end
    core.bulk_set_node(positions, {name = name})
end

local function fill_chest(pos)
    local inv = core.get_meta(pos):get_inventory()
    for _, entry in ipairs(LOOT) do
        if core.registered_items[entry[1]] then
            inv:set_stack("main", math.random(1, 24),
                ItemStack(entry[1] .. " " .. math.random(entry[2], entry[3])))
        end
    end
end

local function lowest_surface(x, z)
    local lowest
    for dx = -2, 35 do
        for dz = -10, 22 do
            local y = galactictest.moon.find_surface(x + dx, z + dz)
            if not y then
                return nil
            end
            lowest = math.min(lowest or y, y)
        end
    end
    return lowest
end

local function build(entrance, floor)
    local depth = entrance.y - floor
    local o = {x = entrance.x, y = floor, z = entrance.z}

    local rooms = {
        {1, 8, 3, -1, 1},
        {9, 15, 3, -3, 3},
        {11, 13, 3, 4, 14},
        {9, 15, 3, 15, 21},
        {16, 27, 3, 17, 19},
        {25, 27, 3, 8, 16},
        {18, 34, 7, -9, 7},
    }

    fill(o, -2, 2, 0, depth - 1, -2, 2, BRICK)
    for _, r in ipairs(rooms) do
        fill(o, r[1] - 1, r[2] + 1, 0, r[3] + 1, r[4] - 1, r[5] + 1, BRICK)
    end

    fill(o, -1, 1, 1, depth + 3, -1, 1, "air")
    for _, r in ipairs(rooms) do
        fill(o, r[1], r[2], 1, r[3], r[4], r[5], "air")
    end

    fill(o, 18, 34, -1, -1, -9, 7, BRICK)
    for _, corner in ipairs({{18, -9}, {32, -9}, {18, 5}, {32, 5}}) do
        fill(o, corner[1], corner[1] + 2, 0, 0, corner[2], corner[2] + 2, "default:lava_source")
    end
    core.set_node(vector.add(o, {x = 26, y = 0, z = -1}), {name = MOD .. ":boss_core"})

    local side = -1
    for y = 3, depth - 3, 3 do
        core.set_node(vector.add(o, {x = -1, y = y, z = side}), {name = BRICK})
        side = -side
    end

    local chest = vector.add(o, {x = 26, y = 1, z = -7})
    core.set_node(chest, {name = CHEST,
        param2 = core.dir_to_facedir({x = 0, y = 0, z = -1})})
    fill_chest(chest)
end

local function try_build(x, z, on_done)
    local moon = galactictest.moon
    core.emerge_area(
        {x = x - 3, y = moon.surface - moon.relief_max - DEPTH - 2, z = z - 11},
        {x = x + 36, y = moon.surface + moon.relief_max + 4, z = z + 23},
        function(blockpos, action, calls_remaining)
            if calls_remaining > 0 then
                return
            end
            local surface = moon.find_surface(x, z)
            local lowest = lowest_surface(x, z)
            if not surface or not lowest then
                return
            end
            local floor = lowest - DEPTH
            for dx = -2, 36, 2 do
                for dz = -10, 22, 2 do
                    for y = floor, surface + 1, 3 do
                        if core.is_protected({x = x + dx, y = y, z = z + dz}, "") then
                            return
                        end
                    end
                end
            end
            build({x = x, y = surface, z = z}, floor)
            if on_done then
                on_done()
            end
        end)
end

-- ===== generation =====

core.register_on_generated(function(minp, maxp, blockseed)
    local surface = galactictest.moon.surface
    if minp.y > surface or maxp.y < surface then
        return
    end
    local random = PcgRandom(blockseed)
    if random:next(1, CHANCE) ~= 1 then
        return
    end
    local x = random:next(minp.x + 4, maxp.x - 40)
    local z = random:next(minp.z + 12, maxp.z - 28)
    core.after(2, try_build, x, z)
end)

-- ===== debug =====

core.register_chatcommand("dungeon", {
    description = "Build a moon dungeon near you (debug)",
    privs = {server = true},
    func = function(name)
        local player = core.get_player_by_name(name)
        local y = player and player:get_pos().y
        if not y or y < galactictest.moon.bottom or y >= galactictest.moon.ceiling + 100 then
            return false, "You are not on the moon"
        end
        local pos = vector.round(player:get_pos())
        try_build(pos.x + 5, pos.z, function()
            core.chat_send_player(name, "Dungeon built 5 blocks towards +X")
        end)
        return true
    end,
})
