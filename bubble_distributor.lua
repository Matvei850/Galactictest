local MOD = galactictest.modname
local S = technic.getter

local DEMAND = {5000, 4000, 3000}
local RADIUS = 10
local AIR_PER_SECOND = 20
local BUFFER = 200
local PARTICLES = 150

local NAME_OFF = MOD .. ":hv_bubble_distributor"
local NAME_ON  = NAME_OFF .. "_active"

local DESC = (S("@1 Bubble Distributor", "HV"))

local bubbles = {}

-- ===== bubble =====

local function in_bubble(pos)
    local now = core.get_us_time()
    for hash, bubble in pairs(bubbles) do
        local node = core.get_node(bubble.pos)
        if now > bubble.expires or node.name ~= NAME_ON then
            bubbles[hash] = nil
        elseif vector.distance(pos, bubble.pos) <= RADIUS then
            return true
        end
    end
    return false
end

local base_in_vacuum = galactictest.in_vacuum

function galactictest.in_vacuum(pos, player)
    if in_bubble(pos) then
        return false
    end
    return base_in_vacuum(pos, player)
end

local function show_bubble(pos)
    for _ = 1, PARTICLES do
        local y = math.random() * 2 - 1
        local angle = math.random() * math.pi * 2
        local ring = math.sqrt(1 - y * y)
        core.add_particle({
            pos = vector.add(pos, {
                x = math.cos(angle) * ring * RADIUS,
                y = y * RADIUS,
                z = math.sin(angle) * ring * RADIUS,
            }),
            expirationtime = 1.2,
            size = 2,
            glow = 10,
            texture = "bubble.png",
        })
    end
end

-- ===== formspec =====

local function get_formspec(air)
    return "size[8,9;]" ..
        "label[0,0;" .. core.formspec_escape(DESC) .. "]" ..
        "label[2,1;Air: " .. air .. " / " .. BUFFER .. "]" ..
        "label[2,1.5;Bubble radius: " .. RADIUS .. "]" ..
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

local function run(pos, node)
    local meta = core.get_meta(pos)
    local eu_input = meta:get_int("HV_EU_input")
    local eu_upgrade = technic.handle_machine_upgrades(meta)
    local demand = DEMAND[eu_upgrade + 1] or DEMAND[#DEMAND]
    local air = meta:get_int("air")
    local status = "No Air"
    local target = NAME_OFF
    local hash = core.hash_node_position(pos)

    if air < BUFFER then
        air = air + galactictest.take_air(pos, BUFFER - air)
    end

    if air < AIR_PER_SECOND then
        meta:set_int("HV_EU_demand", 0)
    else
        meta:set_int("HV_EU_demand", demand)
        if eu_input < demand then
            status = "Unpowered"
        else
            status = "Active"
            target = NAME_ON
            air = air - AIR_PER_SECOND
        end
    end

    meta:set_int("air", air)
    meta:set_string("infotext", DESC .. " " .. S(status))
    meta:set_string("formspec", get_formspec(air))
    if node.name ~= target then
        technic.swap_node(pos, target)
    end

    if target == NAME_ON then
        bubbles[hash] = {pos = vector.new(pos), expires = core.get_us_time() + 3000000}
        show_bubble(pos)
    else
        bubbles[hash] = nil
    end
end

-- ===== nodes =====

local function can_put(listname, stack)
    return (listname == "upgrade1" or listname == "upgrade2")
        and stack:get_name() == "technic:battery"
end

local function allowed(pos, player)
    return not core.is_protected(pos, player:get_player_name())
end

local function register_bubble(name, front, groups)
    core.register_node(name, {
        description = DESC,
        paramtype2 = "facedir",
        tiles = {
            MOD .. "_hv_bubble_distributor_top.png",
            MOD .. "_hv_bubble_distributor_bottom.png",
            MOD .. "_hv_bubble_distributor_side.png",
            MOD .. "_hv_bubble_distributor_side.png",
            MOD .. "_hv_bubble_distributor_side.png",
            front,
        },
        groups = groups,
        drop = NAME_OFF,
        connect_sides = {"bottom", "back", "left", "right"},
        pipe_connections = {
            left = true, right = true, top = true,
            bottom = true, front = true, back = true,
        },
        sounds = default.node_sound_metal_defaults(),
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            local inv = meta:get_inventory()
            inv:set_size("upgrade1", 1)
            inv:set_size("upgrade2", 1)
            meta:set_string("infotext", DESC)
            meta:set_string("formspec", get_formspec(0))
        end,
        after_place_node = function(pos)
            pipeworks.scan_for_pipe_objects(pos)
        end,
        can_dig = technic.machine_can_dig,
        after_dig_node = function(pos, oldnode, oldmetadata, player)
            bubbles[core.hash_node_position(pos)] = nil
            pipeworks.scan_for_pipe_objects(pos)
            return technic.machine_after_dig_node(pos, oldnode, oldmetadata, player)
        end,
        allow_metadata_inventory_put = function(pos, listname, index, stack, player)
            if allowed(pos, player) and can_put(listname, stack) then
                return stack:get_count()
            end
            return 0
        end,
        allow_metadata_inventory_take = function(pos, listname, index, stack, player)
            return allowed(pos, player) and stack:get_count() or 0
        end,
        allow_metadata_inventory_move = function(pos, from_list, from_index,
                to_list, to_index, count, player)
            local stack = core.get_meta(pos):get_inventory():get_stack(from_list, from_index)
            if allowed(pos, player) and can_put(to_list, stack) then
                return count
            end
            return 0
        end,
        technic_run = run,
    })
    technic.register_machine("HV", name, technic.receiver)
end

register_bubble(NAME_OFF, MOD .. "_hv_bubble_distributor_front.png",
    {cracky = 2, technic_machine = 1, technic_hv = 1})

register_bubble(NAME_ON, MOD .. "_hv_bubble_distributor_front_active.png",
    {cracky = 2, technic_machine = 1, technic_hv = 1, not_in_creative_inventory = 1})
