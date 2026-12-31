local MOD = galactictest.modname

-- ===== Rocket settings =====
local COUNTDOWN = 20
local ACCEL = 8
local MAX_SPEED = 10
local FLIGHT_TIME = 60
local LAUNCH_LIMIT = 2000
local GRAVITY = 9.81
local LAUNCH_SOUND = MOD .. "_rocket_flight"

-- ===== Moon landing settings =====
local LANDING_HEIGHT = 200 
local FALL_ACCEL = 4       
local MAX_FALL = 30        
local BRAKE_ACCEL = 12     
local BRAKED_SPEED = 4   
local SAFE_SPEED = 8      

local PLANET_ORDER = {"earth", "moon"}
local PLANET_TITLES = {earth = "Earth", moon = "Moon"}

local ROCKET = MOD .. ":rocket_t1"
local MESH = MOD .. "_rocket_t1.obj"
local TEXTURE = MOD .. "_rocket_t1.png"

local HEIGHT = 5
local HALF_WIDTH = 0.5

local SCALE = 7

local PAD_TOP = -0.5 + 2 / 16

local SEAT_POS = {x = 0, y = 0.9, z = 0}
local SEAT_ROT = {x = 0, y = -90, z = 0}
local EYE_FIRST = {x = 0, y = 10.5, z = 0}
local EYE_THIRD = {x = 0, y = 0, z = 0}

local FUEL_CAPACITY = 100
local LAUNCH_FUEL = 100
local REQUIRE_FUEL = true
galactictest.ROCKET_FUEL_CAPACITY = FUEL_CAPACITY

local has_player_api = core.global_exists("player_api")

-- ===== sitting in / leaving the rocket =====

local SIZE_KEY = MOD .. ":normal_size"

local function attach(self, player)
    local meta = player:get_meta()
    local size = core.deserialize(meta:get_string(SIZE_KEY))
    if not size then
        local current = player:get_properties().visual_size
        size = {x = current.x, y = current.y, z = current.z or current.x}
        meta:set_string(SIZE_KEY, core.serialize(size))
    end
    player:set_properties({
        visual_size = {
            x = size.x / SCALE,
            y = size.y / SCALE,
            z = size.z / SCALE,
        },
    })

    local seat = {
        x = SEAT_POS.x * 10 / SCALE,
        y = SEAT_POS.y * 10 / SCALE,
        z = SEAT_POS.z * 10 / SCALE,
    }
    player:set_attach(self.object, "", seat, SEAT_ROT)
    player:set_eye_offset(EYE_FIRST, EYE_THIRD)

    if has_player_api then
        player_api.player_attached[player:get_player_name()] = true
        player_api.set_animation(player, "sit", 30)
    end
    self.driver = player:get_player_name()
end

local function release_player(player)
    local meta = player:get_meta()
    player:set_properties({
        visual_size = core.deserialize(meta:get_string(SIZE_KEY))
            or {x = 1, y = 1, z = 1},
    })
    meta:set_string(SIZE_KEY, "")
    player:set_eye_offset({x = 0, y = 0, z = 0}, {x = 0, y = 0, z = 0})
    if has_player_api then
        player_api.player_attached[player:get_player_name()] = false
        player_api.set_animation(player, "stand", 30)
    end
end

local function detach(self, player)
    if player then
        player:set_detach()
        release_player(player)
        local pos = self.object:get_pos()
        player:set_pos({x = pos.x + 1.2, y = pos.y + 0.5, z = pos.z})
    end
    self.driver = nil
end

-- ===== HUD text (countdown / flight timer) =====

local function hud_show(self, player, text)
    if not player then
        return
    end

    if self.hud_id then
        player:hud_change(self.hud_id, "text", text)
    else
        self.hud_id = player:hud_add({
            hud_elem_type = "text",
            position = {x = 0.5, y = 0.15},
            offset = {x = 0, y = 0},
            text = text,
            number = 0xFF0000,
            alignment = {x = 0, y = 0},
            scale = {x = 100, y = 100},
        })
    end
end

local function hud_clear(self, player)
    if self.hud_id and player then
        player:hud_remove(self.hud_id)
    end
    self.hud_id = nil
end

-- ===== launch sound =====

local function stop_sound(self)
    if self.sound then
        core.sound_stop(self.sound)
        self.sound = nil
    end
end

local function start_sound(self)
    stop_sound(self)
    core.log("action", "[galactictest] rocket sound started")
    self.sound = core.sound_play(LAUNCH_SOUND, {
        object = self.object,
        gain = 1.0,
        max_hear_distance = 100,
    }, false)
end

-- ===== flight particles =====

local function stop_particles(self)
    if self.particles then
        for _, id in ipairs(self.particles) do
            core.delete_particlespawner(id)
        end
        self.particles = nil
    end
end

local function start_particles(self)
    stop_particles(self)

    local function spawner(color, amount, life, size, spread, glow)
        return core.add_particlespawner({
            amount = amount, -- particles per second (because time = 0)
            time = 0,        -- works until deleted
            attached = self.object,
            minpos = {x = -0.3, y = -0.2, z = -0.3},
            maxpos = {x = 0.3, y = 0, z = 0.3},
            minvel = {x = -spread, y = -10, z = -spread},
            maxvel = {x = spread, y = -5, z = spread},
            minexptime = life * 0.5,
            maxexptime = life,
            minsize = size * 0.5,
            maxsize = size,
            texture = "[fill:4x4:" .. color,
            glow = glow,
        })
    end

    self.particles = {
        spawner("#ffdd00", 80, 0.4, 3, 0.5, 14), -- yellow fire
        spawner("#ff5500", 80, 0.6, 4, 1, 14),   -- orange fire
        spawner("#777777", 60, 2.0, 6, 2, 0),    -- smoke
    }
end

-- ===== planet menu (fullscreen) =====

local MENU = "galactictest:planet_menu"

local function planet_formspec()
    local fs = {
        "formspec_version[6]",
        "size[20,11]",
        "bgcolor[#04040c;both]",
        "allow_close[false]",
        "style_type[label;font_size=*3]",
        "label[7,2;Select a planet]",
        "style_type[button;font_size=*2]",
    }
    local button_w, gap = 5, 1.5
    local total = #PLANET_ORDER * button_w + (#PLANET_ORDER - 1) * gap
    local x = (20 - total) / 2
    for _, id in ipairs(PLANET_ORDER) do
        fs[#fs + 1] = string.format("button[%f,4;%f,3;planet_%s;%s]",
            x, button_w, id, PLANET_TITLES[id])
        x = x + button_w + gap
    end
    return table.concat(fs)
end

local function show_menu(player)
    core.show_formspec(player:get_player_name(), MENU, planet_formspec())
end

-- ===== Moon descent =====

local function finish_descent(self)
    self.object:set_velocity({x = 0, y = 0, z = 0})
    self.object:set_acceleration({x = 0, y = 0, z = 0})
    self.object:set_pos(self.ground)
    self.object:set_properties({physical = true})
    self.ground = nil
    self.state = "idle"
end

local function explode(self, player)
    local pos = {x = self.ground.x, y = self.ground.y, z = self.ground.z}
    stop_sound(self)
    stop_particles(self)
    hud_clear(self, player)

    for _, part in ipairs({{"#ffaa00", 8}, {"#ff3300", 10}, {"#555555", 12}}) do
        core.add_particlespawner({
            amount = 150,
            time = 0.2,
            minpos = {x = pos.x - 1, y = pos.y, z = pos.z - 1},
            maxpos = {x = pos.x + 1, y = pos.y + 3, z = pos.z + 1},
            minvel = {x = -8, y = -1, z = -8},
            maxvel = {x = 8, y = 10, z = 8},
            minexptime = 0.5,
            maxexptime = 2,
            minsize = 4,
            maxsize = part[2],
            texture = "[fill:4x4:" .. part[1],
            glow = 10,
        })
    end
    core.sound_play("tnt_explode", {pos = pos, gain = 2.0, max_hear_distance = 128}, true)

    player:set_detach()
    release_player(player)
    self.driver = nil
    player:set_pos({x = pos.x, y = pos.y + 0.5, z = pos.z})
    self.object:remove()
    player:set_hp(0)
end



local function start_descent(self, ground)
    self.ground = ground
    self.state = "descending"
    self.object:set_properties({physical = false})
    self.object:set_pos({x = ground.x, y = ground.y + LANDING_HEIGHT, z = ground.z})
    self.object:set_velocity({x = 0, y = -10, z = 0})
    self.object:set_acceleration({x = 0, y = -FALL_ACCEL, z = 0})
    hud_show(self, core.get_player_by_name(self.driver),
        "Hold SPACE to stop the rocket!")
end

local function descent_step(self, player)
    -- the pilot left the game: put the rocket down safely
    if not player then
        stop_particles(self)
        self.hud_id = nil
        finish_descent(self)
        return
    end

    local pos = self.object:get_pos()
    local speed = -self.object:get_velocity().y

    if pos.y - math.max(0, speed) * 0.1 <= self.ground.y then
        if speed > SAFE_SPEED then
            explode(self, player)
        else
            stop_sound(self)
            stop_particles(self)
            hud_clear(self, player)
            finish_descent(self)
        end
        return
    end

    local accel = -FALL_ACCEL
    if player:get_player_control().jump then
        if not self.particles then
            start_particles(self)
        end
        if speed > BRAKED_SPEED + 1 then
            accel = BRAKE_ACCEL
        else
            accel = 0
            self.object:set_velocity({x = 0, y = -BRAKED_SPEED, z = 0})
        end
    else
        stop_particles(self)
        if speed >= MAX_FALL then
            accel = 0
            self.object:set_velocity({x = 0, y = -MAX_FALL, z = 0})
        end
    end
    self.object:set_acceleration({x = 0, y = accel, z = 0})
end

-- ===== landing =====

local function is_ground(node_name)
    local def = core.registered_nodes[node_name]
    if not def then
        return false
    end
    if def.liquidtype ~= "none" then
        return true
    end
    if not def.walkable then
        return false
    end
    local g = def.groups or {}
    if g.leaves or g.leafdecay or g.tree then
        return false
    end
    return true
end

local function find_ground(x, z, y_top, y_bottom)
    for y = y_top, y_bottom, -1 do
        local node = core.get_node({x = x, y = y, z = z})
        if node.name ~= "ignore" and node.name ~= "air" and is_ground(node.name) then
            return y
        end
    end
    return nil
end

local function find_earth_spot(x, z)
    local offsets = {{0, 0}}
    local dirs = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}}
    for r = 16, 160, 16 do
        for _, d in ipairs(dirs) do
            offsets[#offsets + 1] = {d[1] * r, d[2] * r}
        end
    end
    for _, o in ipairs(offsets) do
        local sy = core.get_spawn_level(x + o[1], z + o[2])
        if sy then
            return x + o[1], z + o[2], sy
        end
    end
    return nil
end

local function landing_failed(self, message)
    if not self.driver then
        self.state = "idle"
        return
    end
    self.state = "choosing"
    core.chat_send_player(self.driver, message)
    local player = core.get_player_by_name(self.driver)
    if player then
        show_menu(player)
    end
end

local function land(self, planet)
    local moon = galactictest.moon
    if planet == "moon" and not moon then
        landing_failed(self, "Moon system is not loaded!")
        return
    end

    self.state = "arriving"
    self.object:set_properties({physical = true})
    local here = self.object:get_pos()

    local target = self.positions[planet]
    local x = target and target.x or math.floor(here.x)
    local z = target and target.z or math.floor(here.z)

    local y_min, y_max
    if planet == "moon" then
        y_min = moon.bottom - 8
        y_max = moon.surface + moon.relief_max + 8
    elseif target then
        y_min, y_max = target.y - 8, target.y + 8
    else
        local ex, ez, sy = find_earth_spot(x, z)
        if not ex then
            ex, ez, sy = find_earth_spot(0, 0)
        end
        if not ex then
            landing_failed(self, "Could not find a place to land on Earth.")
            return
        end
        x, z = ex, ez
        y_min, y_max = sy - 24, sy + 24
    end

    core.after(30, function()
        if self.object:get_pos() and self.state == "arriving" then
            landing_failed(self, "Landing timed out.")
        end
    end)

    core.emerge_area(
        {x = x - 16, y = y_min, z = z - 16},
        {x = x + 16, y = y_max, z = z + 16},
        function(blockpos, action, calls_remaining)
            if calls_remaining > 0 then
                return
            end
            if not self.object:get_pos() or self.state ~= "arriving" then
                return
            end

            local pos
            if target then
                pos = {x = target.x, y = target.y, z = target.z}
            elseif planet == "moon" then
                local surface = moon.find_surface(x, z)
                pos = {
                    x = x,
                    y = (surface or (moon.surface + moon.relief_max)) + 0.5,
                    z = z,
                }
            else
                local ground = find_ground(x, z, y_max, y_min)
                if not ground then
                    landing_failed(self, "Could not find the ground on Earth.")
                    return
                end
                pos = {x = x, y = ground + 0.5, z = z}
            end

            self.positions[planet] = {x = pos.x, y = pos.y, z = pos.z}

            if planet == "moon" and self.driver
                    and core.get_player_by_name(self.driver) then
                start_descent(self, pos)
                return
            end

            local pilot = self.driver and core.get_player_by_name(self.driver)
            if planet == "earth" and pilot then
                pilot:set_detach()
                release_player(pilot)
                self.driver = nil
                galactictest.start_return(pilot, pos, self.fuel)
                self.object:remove()
                return
            end

            self.object:set_pos(pos)
            self.object:set_velocity({x = 0, y = 0, z = 0})
            self.object:set_acceleration({x = 0, y = 0, z = 0})
            self.state = "idle"
        end
    )
end

-- ===== launch sequence =====

local function abort_countdown(self, player)
    stop_sound(self)
    hud_clear(self, player)
    self.state = "idle"
    if self.driver then
        core.chat_send_player(self.driver, "Launch aborted.")
    end
end

local function arrive(self, player)
    stop_sound(self)
    stop_particles(self)
    hud_clear(self, player)
    self.object:set_velocity({x = 0, y = 0, z = 0})
    self.object:set_acceleration({x = 0, y = 0, z = 0})
    self.state = "choosing"
    show_menu(player)
end

local function start_countdown(self, player)
    if REQUIRE_FUEL and self.fuel < LAUNCH_FUEL then
        core.chat_send_player(self.driver, "Not enough fuel.")
        return
    end

    local pos = self.object:get_pos()
    local moon = galactictest.moon
    if pos.y >= LAUNCH_LIMIT and pos.y < moon.bottom then
        core.chat_send_player(self.driver,
            "The rocket cannot be launched from above y = " .. LAUNCH_LIMIT .. ".")
        return
    end

    self.origin = (moon and pos.y >= moon.bottom) and "moon" or "earth"
    self.positions[self.origin] = {x = pos.x, y = pos.y, z = pos.z}

    self.state = "countdown"
    self.timer = COUNTDOWN
    self.shown = nil

    start_sound(self)
end

local function start_flight(self)
    self.state = "flying"
    self.timer = 0
    self.shown = nil
    self.object:set_properties({physical = false})
    if REQUIRE_FUEL then
        self.fuel = math.max(0, self.fuel - LAUNCH_FUEL)
    end
    self.object:set_acceleration({x = 0, y = ACCEL, z = 0})
    start_particles(self)
end

-- ===== ceiling =====

-- only a real solid block above the rocket counts. Blocks that are not loaded
-- yet are ignored, otherwise the rocket "stops" in the empty sky.
local function hit_ceiling(self)
    local pos = self.object:get_pos()
    local speed = math.max(0, self.object:get_velocity().y)
    local top = pos.y + HEIGHT
    for y = top + 0.3, top + 1.3 + speed * 0.2, 1 do
        local node = core.get_node_or_nil({x = pos.x, y = y, z = pos.z})
        local def = node and core.registered_nodes[node.name]
        if node and node.name ~= "ignore" and def and def.walkable then
            return true
        end
    end
    return false
end

local function stop_at_ceiling(self, player)
    stop_sound(self)
    stop_particles(self)
    hud_clear(self, player)
    self.object:set_properties({physical = true})
    self.object:set_velocity({x = 0, y = 0, z = 0})
    self.object:set_acceleration({x = 0, y = -GRAVITY, z = 0})
    self.state = "falling"
    self.timer = 0
end

-- ===== the rocket entity =====

core.register_entity(ROCKET, {
    initial_properties = {
        physical = true,
        collide_with_objects = true,
        collisionbox = {-HALF_WIDTH, 0, -HALF_WIDTH, HALF_WIDTH, HEIGHT, HALF_WIDTH},
        selectionbox = {-HALF_WIDTH, 0, -HALF_WIDTH, HALF_WIDTH, HEIGHT, HALF_WIDTH},
        visual = "mesh",
        mesh = MESH,
        textures = {TEXTURE},
        visual_size = {x = SCALE, y = SCALE, z = SCALE},
        static_save = true,
    },

    fuel = 0,
    driver = nil,
    state = "idle",

    on_activate = function(self, staticdata)
        self.fuel = 0
        self.positions = {}
        self.state = "idle"
        self.timer = 0
        self.shown = nil
        if staticdata and staticdata ~= "" then
            local data = core.deserialize(staticdata)
            if type(data) == "table" then
                self.fuel = data.fuel or 0
                self.positions = data.positions or {}
                if data.state and data.state ~= "idle" then
                    self.needs_return = true
                    self.origin = data.origin
                end
            end
        end
        self.object:set_armor_groups({immortal = 1})
    end,

    get_staticdata = function(self)
        return core.serialize({
            fuel = self.fuel,
            positions = self.positions,
            state = self.state,
            origin = self.origin,
        })
    end,

        on_rightclick = function(self, clicker)
        if self.state ~= "idle" or not clicker or not clicker:is_player() then
            return
        end
        if self.driver then
            if self.driver == clicker:get_player_name() then
                detach(self, clicker)
            end
            return
        end
        attach(self, clicker)
        core.chat_send_player(clicker:get_player_name(), string.format(
            "Fuel: %d%%", math.floor(self.fuel / FUEL_CAPACITY * 100)))
    end,
    on_punch = function(self, puncher)
        if self.driver or self.state ~= "idle"
                or not puncher or not puncher:is_player() then
            return true
        end
        local stack = ItemStack(ROCKET)
        stack:get_meta():set_int("fuel", self.fuel)
        local leftover = puncher:get_inventory():add_item("main", stack)
        if not leftover:is_empty() then
            core.add_item(self.object:get_pos(), leftover)
        end
        self.object:remove()
        return true
    end,

    on_step = function(self, dtime)
        if self.needs_return then
            self.needs_return = false
            land(self, self.origin or "earth")
            return
        end

        local player = self.driver and core.get_player_by_name(self.driver)
        if self.driver and (not player or player:get_attach() ~= self.object) then
            if player then
                release_player(player)
            end
            self.driver = nil
            player = nil
        end

        local state = self.state

        if state == "idle" then
            if not player then
                return
            end
            local control = player:get_player_control()
            local pressed = control.jump and not self.jump_down
            self.jump_down = control.jump

            if control.sneak then
                detach(self, player)
            elseif pressed then
                start_countdown(self, player)
            end

        elseif state == "countdown" then
            if not player then
                abort_countdown(self, nil)
                return
            end
            if player:get_player_control().sneak then
                abort_countdown(self, player)
                return
            end
            self.timer = (tonumber(self.timer) or COUNTDOWN) - dtime
            local left = math.max(0, math.ceil(self.timer))
            if left ~= self.shown then
                self.shown = left
                hud_show(self, player, "Launch in " .. left)
            end
            if self.timer <= 0 then
                hud_clear(self, player)
                start_flight(self)
            end

        elseif state == "flying" then
            self.timer = (tonumber(self.timer) or 0) + dtime
            local v = self.object:get_velocity()
            if v.y >= MAX_SPEED then
                self.object:set_velocity({x = 0, y = MAX_SPEED, z = 0})
                self.object:set_acceleration({x = 0, y = 0, z = 0})
            end

            if not player then
                stop_sound(self)
                stop_particles(self)
                land(self, self.origin or "earth")
                return
            end

            if hit_ceiling(self) then
                stop_at_ceiling(self, player)
                return
            end

            if self.timer >= FLIGHT_TIME then
                arrive(self, player)
            end

        elseif state == "descending" then
            descent_step(self, player)

        elseif state == "falling" then
            self.timer = (tonumber(self.timer) or 0) + dtime
            if self.timer > 0.5 and math.abs(self.object:get_velocity().y) < 0.1 then
                self.object:set_velocity({x = 0, y = 0, z = 0})
                self.object:set_acceleration({x = 0, y = 0, z = 0})
                self.state = "idle"
            end

        elseif state == "choosing" then
            if not player then
                land(self, self.origin or "earth")
            end
        end
    end,
})

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= MENU then
        return
    end
    local obj = player:get_attach()
    local entity = obj and obj:get_luaentity()
    if not entity or entity.name ~= ROCKET or entity.state ~= "choosing" then
        return
    end

    for _, id in ipairs(PLANET_ORDER) do
        if fields["planet_" .. id] then
            core.close_formspec(player:get_player_name(), MENU)
            land(entity, id)
            return
        end
    end

    if fields.quit then
        local name = player:get_player_name()
        core.after(0.2, function()
            local p = core.get_player_by_name(name)
            if p and entity.state == "choosing" then
                show_menu(p)
            end
        end)
    end
end)

function galactictest.get_rocket_on_pad(center)
    local pos = {x = center.x, y = center.y + PAD_TOP, z = center.z}
    for _, obj in ipairs(core.get_objects_inside_radius(pos, 2)) do
        local entity = obj:get_luaentity()
        if entity and entity.name == ROCKET then
            return entity
        end
    end
    return nil
end

if not galactictest.find_launch_pad_center then
    function galactictest.find_launch_pad_center(pos)
        local candidates = {}
        for dx = -1, 1 do
            for dz = -1, 1 do
                table.insert(candidates, {dx = dx, dz = dz, dist = dx * dx + dz * dz})
            end
        end
        table.sort(candidates, function(a, b)
            if a.dist ~= b.dist then return a.dist < b.dist end
            if a.dx ~= b.dx then return a.dx < b.dx end
            return a.dz < b.dz
        end)

        for _, c in ipairs(candidates) do
            local center = {x = pos.x + c.dx, y = pos.y, z = pos.z + c.dz}
            local full = true
            for x = -1, 1 do
                for z = -1, 1 do
                    local p = {x = center.x + x, y = center.y, z = center.z + z}
                    if not galactictest.is_launch_pad(p) then
                        full = false
                    end
                end
            end
            if full then
                return center
            end
        end
        return nil
    end
end

-- ===== the rocket item: can only be placed on a 3x3 launch pad =====

core.register_craftitem(ROCKET, {
    description = "Rocket Tier 1",
    inventory_image = MOD .. "_rocket_inv_t1.png",
    stack_max = 1,

    on_place = function(itemstack, placer, pointed_thing)
        if not placer or pointed_thing.type ~= "node" then
            return itemstack
        end
        local name = placer:get_player_name()
        local under = pointed_thing.under

        if not galactictest.is_launch_pad(under) then
            core.chat_send_player(name, "The rocket can only be placed on a launch pad.")
            return itemstack
        end

        local center = galactictest.find_launch_pad_center(under)
        if not center then
            core.chat_send_player(name, "The rocket needs a 3x3 launch pad.")
            return itemstack
        end

        if core.is_protected(center, name) then
            core.record_protection_violation(center, name)
            return itemstack
        end

        local pos = {x = center.x, y = center.y + PAD_TOP, z = center.z}

        for _, obj in ipairs(core.get_objects_inside_radius(pos, 2)) do
            local entity = obj:get_luaentity()
            if entity and entity.name == ROCKET then
                core.chat_send_player(name, "There is already a rocket on this pad.")
                return itemstack
            end
        end

        local obj = core.add_entity(pos, ROCKET)
        if obj then
            local entity = obj:get_luaentity()
            if entity then
                entity.fuel = itemstack:get_meta():get_int("fuel")
            end
            if not core.is_creative_enabled(name) then
                itemstack:take_item()
            end
        end
        return itemstack
    end,
})

-- old item name -> new one (rocket items already in inventories keep working)
core.register_alias(MOD .. ":rocket_t1", ROCKET)

-- safety net: a player who is no longer in a rocket gets the normal size back
local check_timer = 0
core.register_globalstep(function(dtime)
    check_timer = check_timer + dtime
    if check_timer < 0.5 then
        return
    end
    check_timer = 0

    for _, player in ipairs(core.get_connected_players()) do
        if player:get_meta():get_string(SIZE_KEY) ~= "" then
            local obj = player:get_attach()
            local entity = obj and obj:get_luaentity()
            if not entity or entity.name ~= ROCKET
                    or entity.driver ~= player:get_player_name() then
                player:set_detach()
                release_player(player)
            end
        end
    end
end)
