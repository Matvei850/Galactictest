if not core.get_modpath("ta4_jetpack") then
    return
end

-- ===== jetpack on the moon =====

galactictest.jetpack_last_pos = {}

function galactictest.jetpack_keep_on_moon(player)
    if player:get_pos().y >= galactictest.moon.bottom then
        galactictest.jetpack_last_pos[player:get_player_name()] = player:get_pos()
        return
    end

    if galactictest.jetpack_last_pos[player:get_player_name()]
            and player:get_wielded_item():get_name() == "ta4_jetpack:controller_on"
            and not player:get_attach()
            and math.abs(player:get_pos().x
                - galactictest.jetpack_last_pos[player:get_player_name()].x) < 1
            and math.abs(player:get_pos().z
                - galactictest.jetpack_last_pos[player:get_player_name()].z) < 1 then
        player:set_pos(galactictest.jetpack_last_pos[player:get_player_name()])
    end

    galactictest.jetpack_last_pos[player:get_player_name()] = nil
end

-- ===== globalstep =====

core.register_on_mods_loaded(function()
    core.register_globalstep(function(dtime)
        for _, player in ipairs(core.get_connected_players()) do
            galactictest.jetpack_keep_on_moon(player)
        end
    end)
end)

core.register_on_leaveplayer(function(player)
    galactictest.jetpack_last_pos[player:get_player_name()] = nil
end)
