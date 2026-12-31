local MOD = galactictest.modname
local NAME = MOD .. ":nasa_workbench"
local ROCKET = MOD .. ":rocket_t1"
local SCHEMATIC = MOD .. ":schematic_t2"
local UNLOCK_KEY = MOD .. ":schematic_t2_unlocked"
local FORM = MOD .. ":nasa_workbench:"

local viewers = {}

core.register_craftitem(SCHEMATIC, {
    description = "Tier 2 Rocket Schematic",
    inventory_image = MOD .. "_schematic_t2.png",
    stack_max = 1,
})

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

local BOOSTER = MOD .. ":engine_tier_1"

local RECIPE_T2 = {
    {NOSE,    1.5, 0},
    {BODY,    1, 1}, {BODY, 2, 1},
    {BODY,    1, 2}, {BODY, 2, 2},
    {BODY,    1, 3}, {BODY, 2, 3},
    {BOOSTER, 0, 3}, {BOOSTER, 3, 3},
    {FIN,     0, 4}, {BODY, 1, 4}, {BODY, 2, 4}, {FIN, 3, 4},
    {FIN,     0, 5}, {ENGINE, 1, 5}, {ENGINE, 2, 5}, {FIN, 3, 5},
}

local function has_schematic(inv)
    return inv:get_stack("schematic", 1):get_name() == SCHEMATIC
end

local function add_common(fs, location, unlocked)
    if unlocked then
        fs[#fs + 1] = "button[0.15,0.2;1.5,0.7;tier1;Tier 1]"
        fs[#fs + 1] = "button[0.15,1;1.5,0.7;tier2;Tier 2]"
    else
        fs[#fs + 1] = "label[8.4,1.4;Schematic]"
        fs[#fs + 1] = "list[" .. location .. ";schematic;8.4,1.7;1,1;]"
    end

    fs[#fs + 1] = "list[current_player;main;0.5,8.25;8,1;0]"
    fs[#fs + 1] = "list[current_player;main;0.5,9.5;8,2;16]"
    fs[#fs + 1] = "list[current_player;main;0.5,12.1;8,1;8]"
    if not unlocked then
        fs[#fs + 1] = "listring[" .. location .. ";schematic]"
        fs[#fs + 1] = "listring[current_player;main]"
    end
end

local function build_formspec_t2(location)
    local fs = {
        "formspec_version[4]",
        "size[10.75,13.35]",
        "label[6.3,0.8;Tier 2 Rocket]",
        "label[6.3,5.9;Cannot be built yet]",
    }

    for _, part in ipairs(RECIPE_T2) do
        local x, y = X0 + part[2] * PITCH, Y0 + part[3] * PITCH
        fs[#fs + 1] = ("box[%.2f,%.2f;1,1;#00000060]"):format(x, y)
        fs[#fs + 1] = ("item_image[%.2f,%.2f;1,1;%s]"):format(x, y, part[1])
    end

    add_common(fs, location, true)
    return table.concat(fs)
end

local function build_formspec(location, unlocked)
    local fs = {
        "formspec_version[4]",
        "size[10.75,13.35]",
        "label[6.3,0.8;NASA Workbench]",
    }

    for i, slot in ipairs(SLOTS) do
        fs[#fs + 1] = ("list[%s;rocket;%.2f,%.2f;1,1;%d]"):format(
            location, X0 + slot[1] * PITCH, Y0 + slot[2] * PITCH, i - 1)
    end

    -- arrow + output slot
    fs[#fs + 1] = "image[6.9,5.9;1,1;gui_furnace_arrow_bg.png^[transformR270]"
    fs[#fs + 1] = "list[" .. location .. ";output;8.4,5.9;1,1;]"

    add_common(fs, location, unlocked)

    fs[#fs + 1] = "listring[" .. location .. ";output]"
    fs[#fs + 1] = "listring[current_player;main]"
    fs[#fs + 1] = "listring[" .. location .. ";rocket]"
    fs[#fs + 1] = "listring[current_player;main]"

    return table.concat(fs)
end

local function setup(pos)
    local meta = core.get_meta(pos)
    meta:get_inventory():set_size("schematic", 1)
    meta:set_string("formspec", "")
end

local function is_unlocked(player)
    return player:get_meta():get_int(UNLOCK_KEY) == 1
end

local function unlock(pos, player)
    local inv = core.get_meta(pos):get_inventory()
    if not is_unlocked(player) and has_schematic(inv) then
        player:get_meta():set_int(UNLOCK_KEY, 1)
        inv:set_stack("schematic", 1, ItemStack())
    end
end

local function show(pos, player)
    local name = player:get_player_name()
    local view = viewers[name]
    if not view or not vector.equals(view.pos, pos) then
        view = {pos = vector.new(pos), page = 1}
        viewers[name] = view
    end
    local location = "nodemeta:" .. pos.x .. "," .. pos.y .. "," .. pos.z
    local formspec
    if view.page == 2 and is_unlocked(player) then
        formspec = build_formspec_t2(location)
    else
        formspec = build_formspec(location, is_unlocked(player))
    end
    core.show_formspec(name, FORM, formspec)
end

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= FORM then
        return
    end
    local name = player:get_player_name()
    local view = viewers[name]
    if not view then
        return true
    end
    if fields.quit then
        viewers[name] = nil
    elseif (fields.tier1 or fields.tier2) and is_unlocked(player)
            and core.get_node(view.pos).name == NAME
            and vector.distance(player:get_pos(), view.pos) < 10 then
        view.page = fields.tier2 and 2 or 1
        show(view.pos, player)
    end
    return true
end)

core.register_on_leaveplayer(function(player)
    viewers[player:get_player_name()] = nil
end)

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
        setup(pos)
    end,

    on_rightclick = function(pos, node, clicker, itemstack)
        if not is_protected(pos, clicker) then
            unlock(pos, clicker)
            viewers[clicker:get_player_name()] = nil
            show(pos, clicker)
        end
        return itemstack
    end,

    can_dig = function(pos)
        local inv = core.get_meta(pos):get_inventory()
        return inv:is_empty("rocket") and inv:is_empty("output")
            and inv:is_empty("schematic")
    end,

    allow_metadata_inventory_put = function(pos, listname, index, stack, player)
        if listname == "output" or is_protected(pos, player) then
            return 0
        end
        if listname == "schematic" then
            return stack:get_name() == SCHEMATIC and 1 or 0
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
                or (to_list == "schematic" and core.get_meta(pos):get_inventory()
                    :get_stack(from_list, from_index):get_name() ~= SCHEMATIC)
                or is_protected(pos, player) then
            return 0
        end
        return count
    end,

    on_metadata_inventory_put = function(pos, listname, index, stack, player)
        if listname == "schematic" then
            unlock(pos, player)
            show(pos, player)
        end
        update_output(pos)
    end,

    on_metadata_inventory_move = function(pos, from_list, from_index,
            to_list, to_index, count, player)
        if to_list == "schematic" then
            unlock(pos, player)
            show(pos, player)
        end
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
    action = setup,
})
