local MOD = galactictest.modname

galactictest.EMPTY_WEAR = 65535
galactictest.FULL_WEAR = 1

galactictest.TANKS = {
    small  = {description = "Small Air Tank",  capacity = 1000},
    medium = {description = "Medium Air Tank", capacity = 2500},
    large  = {description = "Large Air Tank",  capacity = 5000},
}

-- ===== helpers (used by machines, equipment and breathing) =====

function galactictest.is_tank(stack)
    return core.get_item_group(stack:get_name(), "galactictest_tank") > 0
end

function galactictest.is_full(stack)
    return galactictest.is_tank(stack)
        and stack:get_wear() == galactictest.FULL_WEAR
end

function galactictest.normalize_tank(stack)
    if galactictest.is_tank(stack) and stack:get_wear() == 0 then
        stack:set_wear(galactictest.EMPTY_WEAR)
        return true
    end
    return false
end

-- ===== tank items =====

for size, def in pairs(galactictest.TANKS) do
    core.register_tool(MOD .. ":air_tank_" .. size, {
        description = def.description,
        inventory_image = MOD .. "_tank_" .. size .. ".png",
        stack_max = 1,
      groups = {
    galactictest_tank = 1,
    disable_repair = 1,          
    not_repaired_by_anvil = 1,
},
wear_represents = "air",
        _capacity = def.capacity,
        wear_color = {
            color_stops = {
                [0.0] = "#ff4040",
                [0.5] = "#e5ff00",
                [1.0] = "#11ff00",
            },
            blend = "linear",
        },
    })
end

core.register_on_craft(function(itemstack)
    if galactictest.is_tank(itemstack) then
        itemstack:set_wear(galactictest.EMPTY_WEAR)
    end
    return itemstack
end)

local normalize_timer = 0

core.register_globalstep(function(dtime)
    normalize_timer = normalize_timer + dtime
    if normalize_timer < 1 then
        return
    end
    normalize_timer = 0

    for _, player in ipairs(core.get_connected_players()) do
        local inv = player:get_inventory()
        for _, listname in ipairs({"main", "galactictest_tanks"}) do
            local list = inv:get_list(listname)
            if list then
                local changed = false
                for _, stack in ipairs(list) do
                    if galactictest.normalize_tank(stack) then
                        changed = true
                    end
                end
                if changed then
                    inv:set_list(listname, list)
                end
            end
        end
    end
end)

core.register_chatcommand("givetank", {
    params = "<small|medium|large> [percent]",
    description = "Give yourself an air tank filled to the given percent",
    privs = {give = true},
    func = function(name, param)
        local size, percent = param:match("^(%a+)%s*(%d*)$")
        if not size or not galactictest.TANKS[size] then
            return false, "Usage: /givetank <small|medium|large> [percent]"
        end

        percent = math.min(100, math.max(0, tonumber(percent) or 0))
        local range = galactictest.EMPTY_WEAR - galactictest.FULL_WEAR
        local wear = math.floor(galactictest.EMPTY_WEAR - range * percent / 100)

        local stack = ItemStack(MOD .. ":air_tank_" .. size)
        stack:set_wear(wear)

        local player = core.get_player_by_name(name)
        if not player then
            return false, "Player not found"
        end
        player:get_inventory():add_item("main", stack)
        return true, "Given: " .. size .. " tank, " .. percent .. "% full"
    end,
})

-- ===== items =====

core.register_craftitem(MOD .. ":steel_plate", {
    description = "Steel Plate",
    inventory_image = MOD .. "_steel_plate.png",
})

core.register_craftitem(MOD .. ":bronze_plate", {
    description = "Bronze Plate",
    inventory_image = MOD .. "_bronze_plate.png",
})

core.register_craftitem(MOD .. ":carbon_steel_plate", {
    description = "Carbon Steel Plate",
    inventory_image = MOD .. "_carbon_steel_plate.png",
})

core.register_craftitem(MOD .. ":mixed_metal_plate", {
    description = "Mixed Metal Plate",
    inventory_image = MOD .. "_mixed_metal_plate.png",
})

core.register_craftitem(MOD .. ":heavy_plate", {
    description = "Heavy Plate",
    inventory_image = MOD .. "_heavy_plate.png",
})

core.register_craftitem(MOD .. ":rocket_fins", {
    description = "Rocket Fins",
    inventory_image = MOD .. "_rocket_fins.png",
})

core.register_craftitem(MOD .. ":engine_tier_1", {
    description = "Engine Tier 1",
    inventory_image = MOD .. "_engine_tier_1.png",
})

core.register_craftitem(MOD .. ":nose_cone", {
    description = "Nose Cone",
    inventory_image = MOD .. "_nose_cone.png",
})

core.register_craftitem(MOD .. ":air_gear", {
    description = "Air Gear",
    inventory_image = MOD .. "_air_gear.png",
    stack_max = 1,
    groups = {galactictest_air_gear = 1},
})

core.register_craftitem(MOD .. ":parachute", {
    description = "Parachute",
    inventory_image = MOD .. "_parachute.png",
    stack_max = 1,
    groups = {galactictest_parachute = 1},
})

core.register_craftitem(MOD .. ":meteoric_iron_plate", {
    description = "Meteoric Iron Plate",
    inventory_image = MOD .. "_meteoric_iron_plate.png",
})

core.register_craftitem(MOD .. ":reinforced_plate_t2", {
    description = "Reinforced Plate Tier 2",
    inventory_image = MOD .. "_reinforced_plate_t2.png",
})
