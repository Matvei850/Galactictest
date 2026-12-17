local AIR_USE = 5             
local TICK = 0.5              
local DAMAGE = 1              
local DAMAGE_INTERVAL = 1 



local vacuum_checks = {}

function galactictest.register_vacuum_check(fn)
    table.insert(vacuum_checks, fn)
end

function galactictest.in_vacuum(pos, player)
    for _, fn in ipairs(vacuum_checks) do
        if fn(pos, player) then
            return true
        end
    end
    return false
end

local debug_vacuum = {}

core.register_chatcommand("vacuum", {
    description = "Toggle test vacuum for yourself (debug)",
    privs = {server = true},
    func = function(name)
        debug_vacuum[name] = (not debug_vacuum[name]) or nil
        return true, "Vacuum: " .. (debug_vacuum[name] and "on" or "off")
    end,
})

galactictest.register_vacuum_check(function(pos, player)
    return player ~= nil and debug_vacuum[player:get_player_name()] == true
end)

-- ===== Using air from tanks =====

local function use_tank_air(player, amount)
    if not galactictest.has_air_gear(player) then
        return false
    end

    local inv, list = galactictest.get_tank_slots(player)

    -- collect tanks that still have air (wear 65535 = empty)
    local tanks = {}
    for i = 1, inv:get_size(list) do
        local stack = inv:get_stack(list, i)
        local def = core.registered_items[stack:get_name()]
        if def and def._capacity and stack:get_wear() < 65535 then
            table.insert(tanks, {index = i, stack = stack, capacity = def._capacity})
        end
    end

    if #tanks == 0 then
        return false
    end

    local share = amount / #tanks
    for _, t in ipairs(tanks) do
        local step = math.ceil(share / t.capacity * 65535)
        t.stack:set_wear(math.min(65535, t.stack:get_wear() + step))
        inv:set_stack(list, t.index, t.stack)
    end
    return true
end

-- ===== Breathing loop =====

local suffocation = {}
local damage_acc = {}
local timer = 0

core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < TICK then
        return
    end
    local dt = timer
    timer = 0

    for _, player in ipairs(core.get_connected_players()) do
        local name = player:get_player_name()
        local props = player:get_properties()
        local eye = props.eye_height or 1.47
        local head = vector.add(player:get_pos(), {x = 0, y = eye, z = 0})

        local node = core.get_node_or_nil(head)
        local def = node and core.registered_nodes[node.name]
        local in_water = def ~= nil and (def.drowning or 0) > 0
        local in_vacuum = galactictest.in_vacuum(head, player)
        local breath_max = props.breath_max or 10

        if in_vacuum then
            if use_tank_air(player, AIR_USE * dt) then
                -- breathing from the tanks
                suffocation[name] = nil
                damage_acc[name] = nil
                player:set_breath(breath_max)
            else
        
                local t = (suffocation[name] or 0) + dt
                suffocation[name] = t
                player:set_breath(math.max(0, math.floor(breath_max - t)))

                if t >= breath_max then
                    local acc = (damage_acc[name] or 0) + dt
                    if acc >= DAMAGE_INTERVAL then
                        acc = 0
                        player:set_hp(math.max(0, player:get_hp() - DAMAGE),
                            {type = "set_hp", from = "mod"})
                    end
                    damage_acc[name] = acc
                end
            end
        else
            suffocation[name] = nil
            damage_acc[name] = nil

        
            if in_water and player:get_breath() < breath_max then
                if use_tank_air(player, AIR_USE * dt) then
                    player:set_breath(breath_max)
                end
            end
        end
    end
end)

core.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    debug_vacuum[name] = nil
    suffocation[name] = nil
    damage_acc[name] = nil
end)
