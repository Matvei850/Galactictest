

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

local function apply_mars_sky(player)
    player:set_sky({
        type = "plain",
        base_color = "#c98a5e",
        clouds = false,
    })
    player:set_sun({visible = true, sunrise_visible = false, scale = 0.6})
    player:set_moon({visible = false})
    player:set_stars({visible = false})
end

local function reset_sky(player)
    player:set_sky({type = "regular", clouds = true})
    player:set_sun({visible = true, sunrise_visible = true, scale = 1})
    player:set_moon({visible = true})
    player:set_stars({visible = true})
end

core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < 0.5 then
        return
    end
    timer = 0

    for _, player in ipairs(core.get_connected_players()) do
        local name = player:get_player_name()
        local y = player:get_pos().y
        local planet
        if y >= galactictest.mars.bottom then
            planet = "mars"
        elseif y >= galactictest.moon.bottom then
            planet = "moon"
        end

        if planet ~= in_space[name] then
            if planet == "mars" then
                apply_mars_sky(player)
            elseif planet == "moon" then
                apply_space_sky(player)
            else
                reset_sky(player)
            end
            in_space[name] = planet
        end
    end
end)

core.register_on_leaveplayer(function(player)
    in_space[player:get_player_name()] = nil
end)
