local MOD = galactictest.modname

local CAPACITY = 75000
local MAX_PIPES = 500
local FILL_PER_SECOND = 200
local NAME = MOD .. ":air_storage"

local DIRS = {
    {x = 1, y = 0, z = 0}, {x = -1, y = 0, z = 0},
    {x = 0, y = 1, z = 0}, {x = 0, y = -1, z = 0},
    {x = 0, y = 0, z = 1}, {x = 0, y = 0, z = -1},
}

local AXIAL = {
    "^pipeworks:valve_on",
    "^pipeworks:straight_pipe",
    "^pipeworks:entry_panel",
    "^pipeworks:flow_sensor",
}

-- ===== pipe network =====

local function passes(node, dir)
    if node.name:find("^pipeworks:pipe_") then
        return true
    end
    for _, pattern in ipairs(AXIAL) do
        if node.name:find(pattern) then
            local axis = core.facedir_to_dir(node.param2)
            return math.abs(axis.x * dir.x + axis.y * dir.y + axis.z * dir.z) == 1
        end
    end
    return false
end

local function find_nodes(start, targets)
    local queue = {{pos = start}}
    local seen = {[core.hash_node_position(start)] = true}
    local storages = {}
    local pipes = 0
    local i = 1

    while queue[i] and pipes <= MAX_PIPES do
        local current = queue[i]
        i = i + 1
        for _, dir in ipairs(DIRS) do
            if not current.node or passes(current.node, dir) then
                local pos = vector.add(current.pos, dir)
                local hash = core.hash_node_position(pos)
                if not seen[hash] then
                    local node = core.get_node(pos)
                    if targets[node.name] then
                        seen[hash] = true
                        if current.node then
                            table.insert(storages, pos)
                        end
                    elseif passes(node, dir) then
                        seen[hash] = true
                        pipes = pipes + 1
                        table.insert(queue, {pos = pos, node = node})
                    end
                end
            end
        end
    end

    return storages
end

-- ===== formspec =====

local function update_info(meta)
    local text = "Air: " .. meta:get_int("air") .. " / " .. CAPACITY
    meta:set_string("infotext", "Air Storage\n" .. text)
    meta:set_string("formspec",
        "size[8,8;]" ..
        "label[0,0;Air Storage]" ..
        "label[0,0.5;" .. text .. "]" ..
        "label[2,1.2;Tank]" ..
        "list[context;src;2,1.7;1,1;]" ..
        "label[5,1.2;Full]" ..
        "list[context;dst;5,1.7;1,1;]" ..
        "list[current_player;main;0,4;8,4;]" ..
        "listring[context;dst]" ..
        "listring[current_player;main]" ..
        "listring[context;src]" ..
        "listring[current_player;main]")
end

local function setup(pos)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()
    inv:set_size("src", 1)
    inv:set_size("dst", 1)
    update_info(meta)
    core.get_node_timer(pos):start(1)
end

-- ===== filling tanks =====

local function fill(pos)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()
    local tank = inv:get_stack("src", 1)
    if tank:is_empty() then
        return false
    end

    galactictest.normalize_tank(tank)
    local capacity = tank:get_definition()._capacity
    local need = math.ceil((tank:get_wear() - galactictest.FULL_WEAR) / 65535 * capacity)
    local air = meta:get_int("air")
    local give = math.min(FILL_PER_SECOND, need, air)

    if give > 0 then
        local wear = tank:get_wear() - math.floor(give / capacity * 65535)
        if give >= need then
            wear = galactictest.FULL_WEAR
        end
        tank:set_wear(math.max(galactictest.FULL_WEAR, wear))
        meta:set_int("air", air - give)
        update_info(meta)
    end

    if galactictest.is_full(tank) and inv:room_for_item("dst", tank) then
        inv:add_item("dst", tank)
        inv:set_stack("src", 1, ItemStack(""))
        return false
    end

    inv:set_stack("src", 1, tank)
    return true
end

local function allowed(pos, player)
    return not core.is_protected(pos, player:get_player_name())
end

local function can_put(listname, stack)
    return listname == "src" and galactictest.is_tank(stack)
        and not galactictest.is_full(stack)
end

-- ===== pipe output =====

function galactictest.send_air(pos, amount)
    local sent = 0
    for _, target in ipairs(find_nodes(pos, {[NAME] = true})) do
        local meta = core.get_meta(target)
        local air = meta:get_int("air")
        local part = math.min(amount - sent, CAPACITY - air)
        if part > 0 then
            meta:set_int("air", air + part)
            update_info(meta)
            sent = sent + part
        end
        if sent >= amount then
            break
        end
    end
    return sent
end

function galactictest.take_air(pos, amount)
    local sources = {
        [NAME] = true,
        [MOD .. ":mv_air_distributor"] = true,
        [MOD .. ":mv_air_distributor_active"] = true,
    }
    local taken = 0
    for _, target in ipairs(find_nodes(pos, sources)) do
        local meta = core.get_meta(target)
        local part = math.min(amount - taken, meta:get_int("air"))
        if part > 0 then
            meta:set_int("air", meta:get_int("air") - part)
            if core.get_node(target).name == NAME then
                update_info(meta)
            end
            taken = taken + part
        end
        if taken >= amount then
            break
        end
    end
    return taken
end

-- ===== node =====

core.register_node(NAME, {
    description = "Air Storage",
    paramtype2 = "facedir",
       tiles = {
        MOD .. "_air_storage_side.png",
        MOD .. "_air_storage_side.png",
        MOD .. "_air_storage_side.png",
        MOD .. "_air_storage_side.png",
        MOD .. "_air_storage_side.png",
        MOD .. "_air_storage_front.png",
    },
    groups = {cracky = 2},
    sounds = default.node_sound_metal_defaults(),
    pipe_connections = {
        left = true, right = true, top = true,
        bottom = true, front = true, back = true,
    },
    on_construct = setup,
    on_timer = fill,
    can_dig = function(pos)
        local inv = core.get_meta(pos):get_inventory()
        return inv:is_empty("src") and inv:is_empty("dst")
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
    on_metadata_inventory_put = function(pos)
        core.get_node_timer(pos):start(1)
    end,
    on_metadata_inventory_move = function(pos)
        core.get_node_timer(pos):start(1)
    end,
    after_place_node = function(pos)
        pipeworks.scan_for_pipe_objects(pos)
    end,
    after_dig_node = function(pos)
        pipeworks.scan_for_pipe_objects(pos)
    end,
})

core.register_lbm({
    name = MOD .. ":setup_air_storage",
    nodenames = {NAME},
    run_at_every_load = true,
    action = setup,
})
