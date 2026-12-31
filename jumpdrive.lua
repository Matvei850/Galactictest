if not core.get_modpath("jumpdrive") then
    return
end

galactictest.jumpdrive_old_preflight = jumpdrive.preflight_check

function jumpdrive.preflight_check(source, destination, radius, player)
    if destination.y + radius > galactictest.moon.earth_limit
            and (destination.y - radius < galactictest.moon.bottom
                or destination.y + radius > galactictest.moon.ceiling) then
        return {
            success = false,
            message = "You cannot jump higher than " .. galactictest.moon.earth_limit
                .. ". Only the moon (from " .. galactictest.moon.bottom .. ") is reachable.",
        }
    end

    return galactictest.jumpdrive_old_preflight(source, destination, radius, player)
end
