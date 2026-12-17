local MOD = galactictest.modname
local S = technic.getter


local DEMAND = {1000, 800, 600}
local AIR_PER_SECOND = 100

local NAME_OFF = MOD .. ":mv_air_compressor"
local NAME_ON  = NAME_OFF .. "_active"


local UPGRADES = {
    ["technic:control_logic_unit"] = true, 
    ["technic:battery"] = true,           
}

local function can_put(listname, stack)
    if listname == "src" then
        return galactictest.is_tank(stack) and not galactictest.is_full(stack)
    elseif listname == "upgrade1" or listname == "upgrade2" then
        return UPGRADES[stack:get_name()] == true
    end
    return false
end

-- ===== registration through the technic API =====


technic.register_recipe_type("air_compressing", {
    description = "Air Compressing",
    icon = MOD .. "_mv_air_compressor_front_active.png",
    input_size = 1,
})

technic.register_base_machine({
    typename = "air_compressing",
    machine_name = "air_compressor",
    machine_desc = "@1 Air Compressor",
    modname = MOD,
    tier = "MV",
    demand = DEMAND,
    speed = 1,
    upgrade = 1,
    tube = 1,
    can_insert = function(pos, node, stack, direction)
        if not galactictest.is_tank(stack) or galactictest.is_full(stack) then
            return false
        end
        return technic.default_can_insert(pos, node, stack, direction)
    end,
})

-- ===== our own machine logic =====

local machine_desc = S("@1 Air Compressor", "MV")
local get_description = technic._get_desc_formatter(machine_desc)

local function set_active(pos, node, active)
    local target = active and NAME_ON or NAME_OFF
    if node.name ~= target then
        technic.swap_node(pos, target)
    end
end

local function run(pos, node)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()
    local eu_input = meta:get_int("MV_EU_input")
    if galactictest.in_vacuum and galactictest.in_vacuum(pos) then
        meta:set_int("MV_EU_demand", 0)
        meta:set_string("infotext", get_description(S("No Air")))
        set_active(pos, node, false)
        return
    end


    local eu_upgrade, tube_upgrade = technic.handle_machine_upgrades(meta)
    technic.handle_machine_pipeworks(pos, tube_upgrade)
    local demand = DEMAND[(eu_upgrade or 0) + 1] or DEMAND[#DEMAND]

    local tank = inv:get_stack("src", 1)
    local name = tank:get_name()

    if galactictest.normalize_tank(tank) then
        inv:set_stack("src", 1, tank)
    end

    if not galactictest.is_tank(tank) then
        meta:set_int("MV_EU_demand", 0)
        meta:set_string("infotext", get_description(S("Idle")))
        set_active(pos, node, false)
        return
    end

    if galactictest.is_full(tank) then
        meta:set_int("MV_EU_demand", 0)
        if inv:room_for_item("dst", tank) then
            inv:add_item("dst", tank)
            inv:set_stack("src", 1, ItemStack(""))
        end
        meta:set_string("infotext", get_description(S("Idle")))
        set_active(pos, node, false)
        return
    end

    meta:set_int("MV_EU_demand", demand)
    if eu_input < demand then
        meta:set_string("infotext", get_description(S("Unpowered")))
        set_active(pos, node, false)
        return
    end

    set_active(pos, node, true)

    local capacity = core.registered_items[name]._capacity
    local step = math.ceil(AIR_PER_SECOND / capacity * 65535)
    tank:set_wear(math.max(galactictest.FULL_WEAR, tank:get_wear() - step))
    inv:set_stack("src", 1, tank)

    if galactictest.is_full(tank) and inv:room_for_item("dst", tank) then
        inv:add_item("dst", tank)
        inv:set_stack("src", 1, ItemStack(""))
        meta:set_int("MV_EU_demand", 0)
        set_active(pos, node, false)
        meta:set_string("infotext", get_description(S("Idle")))
    else
        meta:set_string("infotext", get_description(S("Active")))
    end
end

for _, node_name in ipairs({NAME_OFF, NAME_ON}) do
    core.override_item(node_name, {
        technic_run = run,

        allow_metadata_inventory_put = function(pos, listname, index, stack, player)
            if core.is_protected(pos, player:get_player_name()) then
                return 0
            end
            return can_put(listname, stack) and stack:get_count() or 0
        end,

        allow_metadata_inventory_move = function(pos, from_list, from_index,
                to_list, to_index, count, player)
            if core.is_protected(pos, player:get_player_name()) then
                return 0
            end
            local inv = core.get_meta(pos):get_inventory()
            local stack = inv:get_stack(from_list, from_index)
            return can_put(to_list, stack) and count or 0
        end,
    })
end