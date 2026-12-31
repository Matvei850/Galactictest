local MOD = galactictest.modname
local SLOTS = 2
local LIST = "galactictest_tanks"
local GEAR_LIST = "galactictest_gear"
local CHUTE_LIST = "galactictest_parachute"

-- ===== allowed items =====

local function is_allowed(listname, stack)
    if listname == LIST then
        return core.get_item_group(stack:get_name(), "galactictest_tank") > 0
    elseif listname == GEAR_LIST then
        return core.get_item_group(stack:get_name(), "galactictest_air_gear") > 0
    elseif listname == CHUTE_LIST then
        return core.get_item_group(stack:get_name(), "galactictest_parachute") > 0
    end
    return true
end

-- ===== inventory =====

core.register_on_joinplayer(function(player)
    player:get_inventory():set_size(LIST, SLOTS)
    player:get_inventory():set_size(GEAR_LIST, 1)
    player:get_inventory():set_size(CHUTE_LIST, 1)
end)

core.register_allow_player_inventory_action(function(player, action, inventory, info)
    if action == "put" then
        if not is_allowed(info.listname, info.stack) then
            return 0
        end
        return info.stack:get_count()
    elseif action == "move" then
        if not is_allowed(info.to_list,
                inventory:get_stack(info.from_list, info.from_index)) then
            return 0
        end
        return info.count
    else
        return info.stack:get_count()
    end
end)

-- ===== api =====

function galactictest.get_tank_slots(player)
    return player:get_inventory(), LIST
end

function galactictest.has_air_gear(player)
    return core.get_item_group(
        player:get_inventory():get_stack(GEAR_LIST, 1):get_name(),
        "galactictest_air_gear") > 0
end

function galactictest.has_parachute(player)
    return core.get_item_group(
        player:get_inventory():get_stack(CHUTE_LIST, 1):get_name(),
        "galactictest_parachute") > 0
end

-- ===== unified inventory page =====

if core.get_modpath("unified_inventory") then
    local ui = unified_inventory

    ui.register_button("galactictest_equipment", {
        type = "image",
        image = MOD .. "_tank_large.png",
        tooltip = "Equipment",
    })

    ui.register_page("galactictest_equipment", {
        get_formspec = function(player, perplayer_formspec)
            local fs = perplayer_formspec
            local gridx = fs.std_inv_x
            local gridy = 1.6
            local labelx = fs.form_header_x
            local gearx = gridx + SLOTS * ui.imgscale + 0.5
            local chutex = gearx + ui.imgscale + 0.5
            local offset = ui.list_img_offset

            local parts = {
                fs.standard_inv_bg,
                string.format("label[%f,%f;%s]",
                    labelx, fs.form_header_y, "Equipment"),
                string.format("label[%f,%f;%s]",
                    labelx, gridy - 0.4, "Tank Slots"),
                string.format("label[%f,%f;%s]",
                    gearx, gridy - 0.4, "Air Gear"),
                string.format("label[%f,%f;%s]",
                    chutex, gridy - 0.4, "Parachute"),
            }

            for i = 0, SLOTS - 1 do
                local sx = gridx + i * ui.imgscale

                parts[#parts + 1] = ui.single_slot(sx, gridy, true)

            end

            parts[#parts + 1] = ui.single_slot(gearx, gridy, true)
            parts[#parts + 1] = ui.single_slot(chutex, gridy, true)

            parts[#parts + 1] = string.format(
                "list[current_player;%s;%f,%f;%d,1;]",
                LIST, gridx + offset, gridy + offset, SLOTS)
            parts[#parts + 1] = string.format(
                "list[current_player;%s;%f,%f;1,1;]",
                GEAR_LIST, gearx + offset, gridy + offset)
            parts[#parts + 1] = string.format(
                "list[current_player;%s;%f,%f;1,1;]",
                CHUTE_LIST, chutex + offset, gridy + offset)
            parts[#parts + 1] = string.format(
                "listring[current_player;%s]", LIST)
            parts[#parts + 1] = "listring[current_player;main]"

            return {formspec = table.concat(parts)}
        end,
    })
end
