local MOD = galactictest.modname
local NAME = MOD .. ":nasa_workbench"
local ROCKET = MOD .. ":rocket_t1"

-- ===== rocket recipe =====
-- The 14 slots are listed top to bottom, left to right:
--
--          [1]                 nose
--        [2] [3]
--        [4] [5]               body
--        [6] [7]
--    [8] [9] [10] [11]         fin, body, body, fin
--    [12]  [13]  [14]          fin, engine, fin
--
-- These are placeholder items: change them to your own rocket parts later.
local NOSE   = MOD .. ":nose_cone"
local BODY   = MOD .. ":heavy_plate"
local FIN    = MOD .. ":rocket_fins"
local ENGINE = MOD .. ":engine_tier_1"

local RECIPE = {
    NOSE,
    BODY, BODY,
    BODY, BODY,
    BODY, BODY,
    FIN, BODY, BODY, FIN,
    FIN, ENGINE, FIN,
}

-- slot positions as {column, row}, in the same order as RECIPE
local SLOTS = {
    {1.5, 0},
    {1, 1}, {2, 1},
    {1, 2}, {2, 2},
    {1, 3}, {2, 3},
    {0, 4}, {1, 4}, {2, 4}, {3, 4},
    {0, 5}, {1.5, 5}, {3, 5},
}

-- ===== formspec =====

local PITCH = 1.25      -- distance between slots
local X0, Y0 = 0.5, 0.5 -- top left corner of the rocket grid

local function build_formspec()
    local fs = {
        "formspec_version[4]",
        "size[10.75,13.35]",
        "label[6.3,0.8;NASA Workbench]",
    }

    for i, slot in ipairs(SLOTS) do
        fs[#fs + 1] = ("list[context;rocket;%.2f,%.2f;1,1;%d]"):format(
            X0 + slot[1] * PITCH, Y0 + slot[2] * PITCH, i - 1)
    end

    -- arrow + output slot
    fs[#fs + 1] = "image[6.9,5.9;1,1;gui_furnace_arrow_bg.png^[transformR270]"
    fs[#fs + 1] = "list[context;output;8.4,5.9;1,1;]"

    -- player inventory: hotbar on top, the first inventory row at the bottom
    fs[#fs + 1] = "list[current_player;main;0.5,8.25;8,1;0]"
    fs[#fs + 1] = "list[current_player;main;0.5,9.5;8,2;16]"
    fs[#fs + 1] = "list[current_player;main;0.5,12.1;8,1;8]"

    fs[#fs + 1] = "listring[context;output]"
    fs[#fs + 1] = "listring[current_player;main]"
    fs[#fs + 1] = "listring[context;rocket]"
    fs[#fs + 1] = "listring[current_player;main]"

    return table.concat(fs)
end

-- ===== crafting logic =====

local function matches(inv)
    for i, item in ipairs(RECIPE) do
        if inv:get_stack("rocket", i):get_name() ~= item then
            return false
        end
    end
    return true
end

local function update_output(pos)
    local inv = core.get_meta(pos):get_inventory()
    if matches(inv) then
        inv:set_stack("output", 1, ItemStack(ROCKET))
    else
        inv:set_stack("output", 1, ItemStack())
    end
end

local function is_protected(pos, player)
    local name = player and player:get_player_name() or ""
    if core.is_protected(pos, name) then
        core.record_protection_violation(pos, name)
        return true
    end
    return false
end

-- ===== node =====

core.register_node(NAME, {
    description = "NASA Workbench",
    tiles = {
        MOD .. "_nasa_workbench_top.png",
        MOD .. "_nasa_workbench_bottom.png",
        MOD .. "_nasa_workbench_side.png",
    },
    groups = {cracky = 2},
    sounds = default.node_sound_metal_defaults(),

    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("rocket", #RECIPE)
        inv:set_size("output", 1)
        meta:set_string("formspec", build_formspec())
    end,

    can_dig = function(pos)
        local inv = core.get_meta(pos):get_inventory()
        return inv:is_empty("rocket") and inv:is_empty("output")
    end,

    allow_metadata_inventory_put = function(pos, listname, index, stack, player)
        if listname == "output" or is_protected(pos, player) then
            return 0
        end
        return stack:get_count()
    end,

    allow_metadata_inventory_take = function(pos, listname, index, stack, player)
        if is_protected(pos, player) then
            return 0
        end
        return stack:get_count()
    end,

    allow_metadata_inventory_move = function(pos, from_list, from_index,
            to_list, to_index, count, player)
        -- the output slot can only be taken from, never filled or moved around
        if from_list == "output" or to_list == "output"
                or is_protected(pos, player) then
            return 0
        end
        return count
    end,

    on_metadata_inventory_put = function(pos)
        update_output(pos)
    end,

    on_metadata_inventory_move = function(pos)
        update_output(pos)
    end,

    on_metadata_inventory_take = function(pos, listname)
        if listname == "output" then
            -- the rocket was taken: use up one item from every slot
            local inv = core.get_meta(pos):get_inventory()
            for i = 1, #RECIPE do
                local stack = inv:get_stack("rocket", i)
                stack:take_item(1)
                inv:set_stack("rocket", i, stack)
            end
        end
        update_output(pos)
    end,
})

-- refresh the formspec of workbenches that are already placed
core.register_lbm({
    name = MOD .. ":update_nasa_workbench",
    nodenames = {NAME},
    run_at_every_load = true,
    action = function(pos)
        core.get_meta(pos):set_string("formspec", build_formspec())
    end,
})
