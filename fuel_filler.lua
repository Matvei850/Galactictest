local MOD = galactictest.modname
local S = technic.getter

if not core.get_modpath("bucket") then
    core.log("warning", "[galactictest] bucket mod missing, Fuel Filler disabled")
    return
end

local DEMAND = {300, 240, 180}   
local FILL_TIME = 10           

local NAME_OFF = MOD .. ":mv_fuel_filler"
local NAME_ON = NAME_OFF .. "_active"
local FUEL_BUCKET = MOD .. ":bucket_fuel"
local EMPTY_BUCKET = "bucket:bucket_empty"


local UPGRADES = {
    ["technic:control_logic_unit"] = true, 
    ["technic:battery"] = true,             
}

local function can_put(listname, stack)
    if listname == "src" then
        return stack:get_name() == FUEL_BUCKET
    elseif listname == "upgrade1" or listname == "upgrade2" then
        return UPGRADES[stack:get_name()] == true
    end
    return false
end

-- ===== registration through the technic API =====

technic.register_recipe_type("fueling", {
    description = "Fueling",
    icon = MOD .. "_mv_fuel_filler_front_active.png",
    input_size = 1,
})

technic.register_base_machine({
    typename = "fueling",
    machine_name = "fuel_filler",
    machine_desc = "@1 Fuel Filler",
    modname = MOD,
    tier = "MV",
    demand = DEMAND,
    speed = 1,
    upgrade = 1,
    tube = 1,
    can_insert = function(pos, node, stack, direction)
        if stack:get_name() ~= FUEL_BUCKET then
            return false
        end
        return technic.default_can_insert(pos, node, stack, direction)
    end,
})

-- ===== finding the rocket =====

local DIRS = {
    {x = 1, y = 0, z = 0}, {x = -1, y = 0, z = 0},
    {x = 0, y = 0, z = 1}, {x = 0, y = 0, z = -1},
    {x = 0, y = -1, z = 0}, {x = 0, y = 1, z = 0},
}

local function find_rocket(pos)
    for _, d in ipairs(DIRS) do
        local p = vector.add(pos, d)
        if galactictest.is_launch_pad(p) then
            local center = galactictest.find_launch_pad_center(p)
            if center then
                local rocket = galactictest.get_rocket_on_pad(center)
                if rocket then
                    return rocket
                end
            end
        end
    end
    return nil
end

-- ===== our own machine logic =====

local machine_desc = S("@1 Fuel Filler", "MV")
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

    local eu_upgrade, tube_upgrade = technic.handle_machine_upgrades(meta)
    technic.handle_machine_pipeworks(pos, tube_upgrade)
    local demand = DEMAND[(eu_upgrade or 0) + 1] or DEMAND[#DEMAND]

    local function status(text)
        meta:set_string("infotext", get_description(S(text)))
    end

    local function idle(text)
        meta:set_int("MV_EU_demand", 0)
        meta:set_int("progress", 0)
        status(text)
        set_active(pos, node, false)
    end

    local src = inv:get_stack("src", 1)
    if src:get_name() ~= FUEL_BUCKET then
        idle("Idle")
        return
    end

    local rocket = find_rocket(pos)
    if not rocket then
        idle("No Rocket")
        return
    end

    local capacity = galactictest.ROCKET_FUEL_CAPACITY or 100
    if rocket.fuel >= capacity then
        idle("Rocket Full")
        return
    end

    local empty = ItemStack(EMPTY_BUCKET)
    if not inv:room_for_item("dst", empty) then
        idle("Output Full")
        return
    end

    meta:set_int("MV_EU_demand", demand)
    if eu_input < demand then
        status("Unpowered")
        set_active(pos, node, false)
        return
    end

    set_active(pos, node, true)
    local progress = meta:get_int("progress") + 1
    if progress >= FILL_TIME then
        src:take_item(1)
        inv:set_stack("src", 1, src)
        inv:add_item("dst", empty)
        rocket.fuel = capacity
        progress = 0
    end
    meta:set_int("progress", progress)
    status("Active")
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