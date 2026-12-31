local MOD = galactictest.modname
local S = technic.getter

local DEMAND = {1000, 800, 600}
local RADIUS = 6
local AIR_PER_PLANT = 1
local MAX_PER_SECOND = 200
local CAPACITY = 10000
local SEND_PER_SECOND = 500

local NAME_OFF = MOD .. ":mv_air_distributor"
local NAME_ON  = NAME_OFF .. "_active"

local PLANTS = {
    "group:leaves",
    "group:tree",
    "group:sapling",
    "group:flora",
    "group:flower",
    "group:grass",
    "group:plant",
    "default:cactus",
    "default:papyrus",
}

local DESC = (S("@1 Air Distributor", "MV"))

-- ===== formspec =====

local function get_formspec(air, plants)
    return "size[8,9;]" ..
        "label[0,0;" .. core.formspec_escape(DESC) .. "]" ..
        "label[2,1;Air: " .. air .. " / " .. CAPACITY .. "]" ..
        "label[2,1.5;Plants nearby: " .. plants .. "]" ..
        "list[context;upgrade1;1,3;1,1;]" ..
        "list[context;upgrade2;2,3;1,1;]" ..
        "label[1,4;Upgrade Slots]" ..
        "list[current_player;main;0,5;8,4;]" ..
        "listring[context;upgrade1]" ..
        "listring[current_player;main]" ..
        "listring[context;upgrade2]" ..
        "listring[current_player;main]"
end

-- ===== logic =====

local function count_plants(pos)
    local found = core.find_nodes_in_area(
        vector.subtract(pos, RADIUS), vector.add(pos, RADIUS), PLANTS)
    return #found
end

local function run(pos, node)
    local meta = core.get_meta(pos)
    local eu_input = meta:get_int("MV_EU_input")
    local eu_upgrade = technic.handle_machine_upgrades(meta)
    local demand = DEMAND[eu_upgrade + 1] or DEMAND[#DEMAND]
    local air = meta:get_int("air")
    local plants = count_plants(pos)
    local status = "Idle"
    local target = NAME_OFF

    if plants == 0 or air >= CAPACITY then
        meta:set_int("MV_EU_demand", 0)
    else
        meta:set_int("MV_EU_demand", demand)
        if eu_input < demand then
            status = "Unpowered"
        else
            status = "Active"
            target = NAME_ON
            air = math.min(CAPACITY, air + math.min(MAX_PER_SECOND, plants * AIR_PER_PLANT))
            meta:set_int("air", air)
        end
    end

    if air > 0 then
        air = air - galactictest.send_air(pos, math.min(air, SEND_PER_SECOND))
        meta:set_int("air", air)
    end

    meta:set_string("infotext", DESC .. " " .. S(status) ..
        "\nAir: " .. air .. " / " .. CAPACITY)
    meta:set_string("formspec", get_formspec(air, plants))
    if node.name ~= target then
        technic.swap_node(pos, target)
    end
end

-- ===== nodes =====

local function can_put(listname, stack)
    return (listname == "upgrade1" or listname == "upgrade2")
        and stack:get_name() == "technic:battery"
end

local function register_distributor(name, front, groups)
    core.register_node(name, {
        description = DESC,
        paramtype2 = "facedir",
        tiles = {
            MOD .. "_mv_air_distributor_top.png",
            MOD .. "_mv_air_distributor_bottom.png",
            MOD .. "_mv_air_distributor_side.png",
            MOD .. "_mv_air_distributor_side.png",
            MOD .. "_mv_air_distributor_side.png",
            front,
        },
        groups = groups,
        drop = NAME_OFF,
        technic_disabled_machine_name = NAME_OFF,
        connect_sides = {"bottom", "back", "left", "right"},
        pipe_connections = {
            left = true, right = true, top = true,
            bottom = true, front = true, back = true,
        },
        after_place_node = function(pos)
            pipeworks.scan_for_pipe_objects(pos)
        end,
        sounds = default.node_sound_metal_defaults(),
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            local inv = meta:get_inventory()
            inv:set_size("upgrade1", 1)
            inv:set_size("upgrade2", 1)
            meta:set_string("infotext", DESC)
            meta:set_string("formspec", get_formspec(0, 0))
        end,
        can_dig = technic.machine_can_dig,
        after_dig_node = function(pos, oldnode, oldmetadata, player)
            pipeworks.scan_for_pipe_objects(pos)
            return technic.machine_after_dig_node(pos, oldnode, oldmetadata, player)
        end,
        allow_metadata_inventory_put = function(pos, listname, index, stack, player)
            if core.is_protected(pos, player:get_player_name()) then
                return 0
            end
            return can_put(listname, stack) and stack:get_count() or 0
        end,
        allow_metadata_inventory_take = function(pos, listname, index, stack, player)
            if core.is_protected(pos, player:get_player_name()) then
                return 0
            end
            return stack:get_count()
        end,
        allow_metadata_inventory_move = function(pos, from_list, from_index,
                to_list, to_index, count, player)
            if core.is_protected(pos, player:get_player_name()) then
                return 0
            end
            local stack = core.get_meta(pos):get_inventory():get_stack(from_list, from_index)
            return can_put(to_list, stack) and count or 0
        end,
        technic_run = run,
    })
    technic.register_machine("MV", name, technic.receiver)
end

register_distributor(NAME_OFF, MOD .. "_mv_air_distributor_front.png",
    {cracky = 2, technic_machine = 1, technic_mv = 1})

register_distributor(NAME_ON, MOD .. "_mv_air_distributor_front_active.png",
    {cracky = 2, technic_machine = 1, technic_mv = 1, not_in_creative_inventory = 1})
