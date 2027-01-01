local MOD = galactictest.modname

local BOSS = MOD .. ":big_stone_monster"
local DYING = MOD .. ":big_stone_monster_dying"
local CORE = MOD .. ":boss_core"
local BARRIER = MOD .. ":boss_barrier"
local KEY = MOD .. ":key_t1"
local BRICK_TEXTURE = MOD .. "_moon_dungeon_brick.png"
local MESH = MOD .. "_big_stone_monster.b3d"
local TEXTURE = MOD .. "_big_stone_monster.png"

local SIZE = 2.2
local HEALTH = 200
local SPEED = 2.5
local GRAB_RANGE = 2
local HOLD_TIME = 3
local GRAB_COOLDOWN = 4
local HOLD_DAMAGE = 2
local THROW_SPEED = 12
local THROW_UP = 5

local bosses = {}
local held = {}

-- ===== room =====

local function players_inside(home)
    local list = {}
    for _, player in ipairs(core.get_connected_players()) do
        local pos = player:get_pos()
        if player:get_hp() > 0
                and math.abs(pos.x - home.x) <= 8.4
                and math.abs(pos.z - home.z) <= 8.4
                and pos.y > home.y and pos.y < home.y + 8 then
            table.insert(list, player)
        end
    end
    return list
end

local function set_door(home, name)
    for x = -1, 1 do
        for y = 1, 3 do
            core.set_node(vector.add(home, {x = x, y = y, z = 9}), {name = name})
        end
    end
end

-- ===== grab =====

local function release(name)
    local data = held[name]
    if not data then
        return nil
    end
    held[name] = nil
    local player = core.get_player_by_name(name)
    if player then
        player:set_detach()
        player:set_properties({visual_size = data.size})
    end
    return player
end

local function release_all(home)
    for name, data in pairs(held) do
        if vector.equals(data.home, home) then
            release(name)
        end
    end
end

local function grab(self, player)
    local name = player:get_player_name()
    local size = player:get_properties().visual_size
    held[name] = {home = self.home, size = size}
    player:set_attach(self.object, "", {x = 0, y = 0, z = 6}, {x = 0, y = 180, z = 0})
    player:set_properties({visual_size = {x = size.x / SIZE, y = size.y / SIZE, z = size.x / SIZE}})
    self.holding = name
    self.hold_timer = 0
    self.damage_timer = 0
end

local function throw(self)
    local name = self.holding
    self.holding = nil
    self.cooldown = GRAB_COOLDOWN
    local player = release(name)
    if not player then
        return
    end
    local dir = core.yaw_to_dir(self.object:get_yaw())
    local start = vector.add(self.object:get_pos(), vector.multiply(dir, 1.5))
    player:set_pos(start)
    core.after(0.1, function()
        local target = core.get_player_by_name(name)
        if target then
            target:add_velocity({x = dir.x * THROW_SPEED, y = THROW_UP, z = dir.z * THROW_SPEED})
        end
    end)
end

-- ===== boss =====

local function think(self, dtime)
    if not self.home then
        self.object:remove()
        return false
    end

    local hash = core.hash_node_position(self.home)
    local other = bosses[hash]
    if other and other ~= self.object and other:get_pos() then
        self.object:remove()
        return false
    end
    bosses[hash] = self.object
    self.lifetimer = 20000
    self.object:set_acceleration({x = 0, y = -9.8, z = 0})
    self.cooldown = math.max(0, (self.cooldown or 0) - dtime)

    if self.holding then
        local player = core.get_player_by_name(self.holding)
        if not player or not held[self.holding] or player:get_hp() <= 0 then
            release(self.holding)
            self.holding = nil
            return false
        end
        self.object:set_velocity({x = 0, y = 0, z = 0})
        self:set_animation("punch")
        self.hold_timer = self.hold_timer + dtime
        self.damage_timer = self.damage_timer + dtime
        if self.damage_timer >= 1 then
            self.damage_timer = 0
            player:set_hp(player:get_hp() - HOLD_DAMAGE)
        end
        if self.hold_timer >= HOLD_TIME then
            throw(self)
        end
        return false
    end

    local pos = self.object:get_pos()
    local target, best
    for _, player in ipairs(players_inside(self.home)) do
        local distance = vector.distance(pos, player:get_pos())
        if not best or distance < best then
            target, best = player, distance
        end
    end

    local velocity = self.object:get_velocity()
    if not target then
        self.object:set_velocity({x = 0, y = velocity.y, z = 0})
        self:set_animation("stand")
        return false
    end

    local diff = vector.subtract(target:get_pos(), pos)
    local flat = {x = diff.x, y = 0, z = diff.z}
    local dir = vector.normalize(flat)
    self.object:set_yaw(core.dir_to_yaw(dir))

    if vector.length(flat) > GRAB_RANGE then
        self.object:set_velocity({x = dir.x * SPEED, y = velocity.y, z = dir.z * SPEED})
        self:set_animation("walk")
    else
        self.object:set_velocity({x = 0, y = velocity.y, z = 0})
        if self.cooldown <= 0 and math.abs(diff.y) < 3 and not held[target:get_player_name()] then
            grab(self, target)
        else
            self:set_animation("stand")
        end
    end
    return false
end

mobs:register_mob(BOSS, {
    description = "Big Stone Monster",
    type = "monster",
    passive = false,
    hp_min = HEALTH,
    hp_max = HEALTH,
    armor = 80,
    knock_back = false,
    collisionbox = {-0.9, -2.2, -0.9, 0.9, 1.6, 0.9},
    visual = "mesh",
    visual_size = {x = SIZE, y = SIZE},
    mesh = MESH,
    textures = {{TEXTURE}},
    water_damage = 0,
    lava_damage = 0,
    light_damage = 0,
    fall_damage = 0,
    drops = {},
    animation = {
        speed_normal = 15,
        stand_start = 0, stand_end = 14,
        walk_start = 15, walk_end = 38,
        punch_start = 40, punch_end = 63,
    },
    do_custom = think,
        do_punch = function(self, hitter)
        if hitter and hitter:is_player() and held[hitter:get_player_name()] then
            return false
        end
        return true
    end,
    on_die = function(self, pos)
        if not self.home then
            return
        end
        release_all(self.home)
        core.get_meta(self.home):set_int("done", 1)
        set_door(self.home, "air")
        bosses[core.hash_node_position(self.home)] = nil
        local dying = core.add_entity(pos, DYING)
        if dying then
            dying:set_yaw(self.object:get_yaw())
        end
    end,
})

-- ===== death spin =====

core.register_entity(DYING, {
    initial_properties = {
        visual = "mesh",
        mesh = MESH,
        textures = {TEXTURE},
        visual_size = {x = SIZE, y = SIZE},
        physical = false,
        pointable = false,
        static_save = false,
    },
    on_activate = function(self)
        self.turned = 0
    end,
    on_step = function(self, dtime)
        local step = math.min(dtime * math.pi, math.pi * 2 - self.turned)
        self.turned = self.turned + step
        self.object:set_yaw(self.object:get_yaw() + step)
        if self.turned >= math.pi * 2 then
            local item = core.add_item(self.object:get_pos(), KEY)
            if item then
                item:set_velocity({x = 0, y = 3, z = 0})
            end
            self.object:remove()
        end
    end,
})

-- ===== blocks and key =====

core.register_craftitem(KEY, {
    description = "Key Tier 1",
    inventory_image = MOD .. "_key_t1.png",
    stack_max = 1,
})

core.register_node(BARRIER, {
    description = "Boss Barrier",
    tiles = {MOD .. "_boss_barrier.png"},
    groups = {unbreakable = 1, not_in_creative_inventory = 1},
    diggable = false,
    on_blast = function() end,
})

core.register_node(CORE, {
    description = "Boss Core",
    tiles = {BRICK_TEXTURE},
    groups = {unbreakable = 1, not_in_creative_inventory = 1},
    diggable = false,
    on_blast = function() end,
    on_construct = function(pos)
        core.get_node_timer(pos):start(1)
    end,
    on_timer = function(pos)
        if core.get_meta(pos):get_int("done") == 1 then
            return false
        end
        local hash = core.hash_node_position(pos)
        local boss = bosses[hash]
        local alive = boss and boss:get_pos()
        local players = players_inside(pos)

        if #players > 0 and not alive then
            set_door(pos, BARRIER)
            local object = core.add_entity(vector.add(pos, {x = 0, y = 3, z = -3}), BOSS)
            if object then
                object:get_luaentity().home = vector.new(pos)
                bosses[hash] = object
            end
        elseif #players == 0 then
            release_all(pos)
            if alive then
                boss:remove()
            end
            bosses[hash] = nil
            set_door(pos, "air")
        end
        return true
    end,
})

core.register_on_dieplayer(function(player)
    release(player:get_player_name())
end)

core.register_on_leaveplayer(function(player)
    release(player:get_player_name())
end)
