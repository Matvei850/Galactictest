local MOD = galactictest.modname

local INTERVAL_MIN = 120
local INTERVAL_MAX = 240
local DIST_MIN = 15
local DIST_MAX = 50
local HEIGHT = 60
local SPEED = 25
local CRATER = 2
local DAMAGE_RADIUS = 5
local DAMAGE = 12

local NODE = MOD .. ":meteorite"
local IRON = MOD .. ":meteoric_iron"
local ENTITY = MOD .. ":falling_meteorite"

local BREAKABLE = {
    [MOD .. ":moon_regolith"] = true,
    [MOD .. ":moon_stone"] = true,
}

core.register_craftitem(MOD .. ":raw_meteoric_iron", {
    description = "Raw Meteoric Iron",
    inventory_image = MOD .. "_raw_meteoric_iron.png",
})

core.register_craftitem(MOD .. ":meteoric_iron_ingot", {
    description = "Meteoric Iron Ingot",
    inventory_image = MOD .. "_meteoric_iron_ingot.png",
})

core.register_node(NODE, {
    description = "Meteorite",
    tiles = {MOD .. "_meteorite.png"},
    groups = {cracky = 2},
    drop = {
        max_items = 1,
        items = {
            {rarity = 3, items = {MOD .. ":raw_meteoric_iron" .. " 3"}},
            {rarity = 2, items = {MOD .. ":raw_meteoric_iron" .. " 2"}},
            {items = {MOD .. ":raw_meteoric_iron"}},
        },
    },
    sounds = default.node_sound_stone_defaults(),
})

-- ===== impact =====

local function is_protected(center)
    for x = -CRATER, CRATER do
        for y = -CRATER, CRATER do
            for z = -CRATER, CRATER do
                if core.is_protected(vector.add(center, {x = x, y = y, z = z}), "") then
                    return true
                end
            end
        end
    end
    return false
end

local function damage_players(center)
    for _, player in ipairs(core.get_connected_players()) do
        local distance = vector.distance(player:get_pos(), center)
        if distance <= DAMAGE_RADIUS then
            local damage = math.ceil(DAMAGE * (1 - distance / (DAMAGE_RADIUS + 1)))
            player:set_hp(math.max(0, player:get_hp() - damage),
                {type = "set_hp", from = "mod"})
        end
    end
end

local function effects(center)
    core.sound_play("tnt_explode", {pos = center, gain = 1.5, max_hear_distance = 64}, true)
    if core.get_modpath("tnt") then
        core.add_particlespawner({
            amount = 40,
            time = 0.2,
            minpos = vector.subtract(center, 1),
            maxpos = vector.add(center, 1),
            minvel = {x = -5, y = 1, z = -5},
            maxvel = {x = 5, y = 7, z = 5},
            minacc = {x = 0, y = -2, z = 0},
            maxacc = {x = 0, y = -2, z = 0},
            minexptime = 0.5,
            maxexptime = 2,
            minsize = 4,
            maxsize = 10,
            texture = "tnt_smoke.png",
        })
    end
end

local function impact(pos)
    if is_protected(pos) then
        return
    end

    for x = -CRATER, CRATER do
        for y = -CRATER, CRATER do
            for z = -CRATER, CRATER do
                if x * x + y * y + z * z <= CRATER * CRATER then
                    local target = vector.add(pos, {x = x, y = y, z = z})
                    if BREAKABLE[core.get_node(target).name] then
                        core.remove_node(target)
                    end
                end
            end
        end
    end

    local place = vector.new(pos)
    for _ = 1, CRATER + 1 do
        local below = {x = place.x, y = place.y - 1, z = place.z}
        if core.get_node(below).name ~= "air" then
            break
        end
        place = below
    end

    if core.get_node(place).name == "air" and not core.is_protected(place, "") then
        core.set_node(place, {name = NODE})
    end

    damage_players(place)
    effects(place)
end

-- ===== falling entity =====

local texture = MOD .. "_meteorite.png"

core.register_entity(ENTITY, {
    initial_properties = {
        visual = "cube",
        textures = {texture, texture, texture, texture, texture, texture},
        visual_size = {x = 1, y = 1},
        physical = false,
        pointable = false,
        static_save = false,
        glow = 8,
        automatic_rotate = 3,
    },

    on_activate = function(self)
        local pos = self.object:get_pos()
        self.last_y = math.floor(pos.y + 0.5)
        self.object:set_velocity({x = 0, y = -SPEED, z = 0})
    end,

    on_step = function(self)
        local pos = vector.round(self.object:get_pos())
        for y = self.last_y, pos.y, -1 do
            local name = core.get_node({x = pos.x, y = y, z = pos.z}).name
            if name == "ignore" then
                self.object:remove()
                return
            end
            if name ~= "air" then
                self.object:remove()
                impact({x = pos.x, y = y + 1, z = pos.z})
                return
            end
        end
        self.last_y = pos.y
    end,
})

-- ===== spawning =====

local function spawn_meteor(x, z)
    local surface = galactictest.moon.find_surface(x, z)
    if not surface then
        return false
    end
    if core.get_node({x = x, y = surface, z = z}).name == "ignore" then
        return false
    end
    if is_protected({x = x, y = surface + 1, z = z}) then
        return false
    end
    return core.add_entity({x = x, y = surface + HEIGHT, z = z}, ENTITY) ~= nil
end

local function spawn_near(player)
    local pos = player:get_pos()
    local angle = math.random() * math.pi * 2
    local distance = math.random(DIST_MIN, DIST_MAX)
    return spawn_meteor(
        math.floor(pos.x + math.cos(angle) * distance + 0.5),
        math.floor(pos.z + math.sin(angle) * distance + 0.5))
end

local function is_on_moon(player)
    local y = player:get_pos().y
    return y >= galactictest.moon.bottom and y < galactictest.mars.bottom
end

local timer = 0
local next_time = math.random(INTERVAL_MIN, INTERVAL_MAX)

core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < next_time then
        return
    end
    timer = 0
    next_time = math.random(INTERVAL_MIN, INTERVAL_MAX)

    local on_moon = {}
    for _, player in ipairs(core.get_connected_players()) do
        if is_on_moon(player) then
            table.insert(on_moon, player)
        end
    end
    if #on_moon > 0 then
        spawn_near(on_moon[math.random(#on_moon)])
    end
end)

core.register_chatcommand("meteor", {
    description = "Drop a meteorite near you (debug)",
    privs = {server = true},
    func = function(name)
        local player = core.get_player_by_name(name)
        if not player or not is_on_moon(player) then
            return false, "You are not on the moon"
        end
        if spawn_near(player) then
            return true, "Meteorite incoming"
        end
        return false, "Could not spawn here, try again"
    end,
})
