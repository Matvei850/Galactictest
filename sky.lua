

local SKY_STARS = "space_sky.png"    -- stars: used on 5 sides
local SKY_EARTH = "space_sky2.png"   -- the Earth: used on 1 side

local EARTH_FACE = 5

local textures = {}
for i = 1, 6 do
    textures[i] = SKY_STARS
end
textures[EARTH_FACE] = SKY_EARTH

local in_space = {}
local timer = 0

local function apply_space_sky(player)
    player:set_sky({
        type = "skybox",
        base_color = "#000000",
        textures = textures,
        clouds = false,
    })
    -- hide the normal sun, moon and stars
    player:set_sun({visible = false, sunrise_visible = false})
    player:set_moon({visible = false})
    player:set_stars({visible = false})
end

local function reset_sky(player)
    player:set_sky({type = "regular", clouds = true})
    player:set_sun({visible = true, sunrise_visible = true})
    player:set_moon({visible = true})
    player:set_stars({visible = true})
end

core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < 0.5 then
        return
    end
    timer = 0

    local moon = galactictest.moon
    if not moon then
        return
    end

    for _, player in ipairs(core.get_connected_players()) do
        local name = player:get_player_name()
        local on_moon = player:get_pos().y >= moon.bottom

        if on_moon and not in_space[name] then
            apply_space_sky(player)
            in_space[name] = true
        elseif not on_moon and in_space[name] then
            reset_sky(player)
            in_space[name] = nil
        end
    end
end)

core.register_on_leaveplayer(function(player)
    in_space[player:get_player_name()] = nil
end)