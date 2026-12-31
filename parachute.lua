local MOD = galactictest.modname

local HEIGHT = 120
local CHUTE_SPEED = 4

local CHEST = MOD .. ":return_chest"
local ENTITY = MOD .. ":falling_return_chest"
local ROCKET = MOD .. ":rocket_t1"
local KEY = MOD .. ":returning"

-- ===== chest =====

local function is_owner(pos, player)
    return core.get_meta(pos):get_string("owner") == player:get_player_name()
end

core.register_node(CHEST, {
    description = "Return Chest",
    tiles = {MOD .. "_return_chest.png"},
    groups = {cracky = 2, not_in_creative_inventory = 1},
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        meta:get_inventory():set_size("main", 8)
        meta:set_string("infotext", "Return Chest")
        meta:set_string("formspec",
            "size[8,6.5;]" ..
            "label[0,0;Return Chest]" ..
            "list[context;main;0,0.7;8,1;]" ..
            "list[current_player;main;0,2.5;8,4;]" ..
            "listring[context;main]" ..
            "listring[current_player;main]")
    end,
    can_dig = function(pos)
        return core.get_meta(pos):get_inventory():is_empty("main")
    end,
    allow_metadata_inventory_put = function(pos, listname, index, stack, player)
        return is_owner(pos, player) and stack:get_count() or 0
    end,
    allow_metadata_inventory_take = function(pos, listname, index, stack, player)
        return is_owner(pos, player) and stack:get_count() or 0
    end,
})

local function rocket_stack(fuel)
    local stack = ItemStack(ROCKET)
    stack:get_meta():set_int("fuel", fuel)
    return stack
end

local function place_chest(pos, data)
    local node = core.get_node(pos)
    local def = core.registered_nodes[node.name]
    if not def or not def.buildable_to then
        core.add_item(pos, rocket_stack(data.fuel))
        return
    end
    core.set_node(pos, {name = CHEST})
    local meta = core.get_meta(pos)
    meta:set_string("owner", data.owner)
    meta:get_inventory():add_item("main", rocket_stack(data.fuel))
end

local function is_solid(pos)
    local node = core.get_node_or_nil(pos)
    if not node then
        return false
    end
    local def = core.registered_nodes[node.name]
    return def ~= nil and (def.walkable or def.liquidtype ~= "none")
end

core.register_entity(ENTITY, {
    initial_properties = {
        visual = "cube",
        textures = {
            MOD .. "_return_chest.png", MOD .. "_return_chest.png",
            MOD .. "_return_chest.png", MOD .. "_return_chest.png",
            MOD .. "_return_chest.png", MOD .. "_return_chest.png",
        },
        physical = false,
        pointable = false,
    },
    on_activate = function(self, staticdata)
        self.data = core.deserialize(staticdata) or {fuel = 0, owner = ""}
    end,
    get_staticdata = function(self)
        return core.serialize(self.data)
    end,
    on_step = function(self)
        local pos = self.object:get_pos()
        if not core.get_node_or_nil(pos) then
            self.object:set_velocity({x = 0, y = 0, z = 0})
            return
        end
        if is_solid({x = pos.x, y = pos.y - 0.7, z = pos.z}) then
            self.object:remove()
            place_chest(vector.round(pos), self.data)
            return
        end
        self.object:set_velocity({x = 0, y = -CHUTE_SPEED, z = 0})
    end,
})

-- ===== return to Earth =====

function galactictest.start_return(player, ground, fuel)
    local name = player:get_player_name()
    local top = {x = ground.x, y = ground.y + HEIGHT, z = ground.z}
    player:get_meta():set_int(KEY, 1)
    player:set_pos(top)

    local chest = core.add_entity({x = top.x + 2, y = top.y, z = top.z}, ENTITY,
        core.serialize({fuel = fuel, owner = name}))
    if not chest then
        player:get_inventory():add_item("main", rocket_stack(fuel))
    end

    if not galactictest.has_parachute(player) then
        core.chat_send_player(name, "You have no parachute!")
    end
end

local function landed(player)
    local pos = player:get_pos()
    local reach = math.max(0.6, -player:get_velocity().y * 0.15)
    for dy = 0, math.ceil(reach) do
        if is_solid({x = pos.x, y = pos.y - math.min(dy, reach), z = pos.z}) then
            return true
        end
    end
    return false
end

core.register_globalstep(function()
    for _, player in ipairs(core.get_connected_players()) do
        local meta = player:get_meta()
        if meta:get_int(KEY) == 1 then
            local chute = galactictest.has_parachute(player)
            if landed(player) then
                meta:set_int(KEY, 0)
                if not chute then
                    player:set_hp(0)
                end
            elseif chute then
                local speed = player:get_velocity().y
                if speed < -CHUTE_SPEED then
                    player:add_velocity({x = 0, y = -CHUTE_SPEED - speed, z = 0})
                end
            end
        end
    end
end)

core.register_on_dieplayer(function(player)
    player:get_meta():set_int(KEY, 0)
end)
