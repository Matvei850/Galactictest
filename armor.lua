local MOD = galactictest.modname


if not core.get_modpath("3d_armor") then
    core.log("warning", "[galactictest] 3d_armor missing, spacesuit disabled")
    return
end

if not (armor.registered_groups and armor.registered_groups["radiation"]) then
    armor:register_armor_group("radiation", 100)
end

local ARMOR_USE = 150


local PIECES = {
    helmet = {
        description = "Space Helmet",
        slot = "armor_head",
        fleshy = 15, heal = 12, radiation = 10,
    },
    chestplate = {
        description = "Space Chestplate",
        slot = "armor_torso",
        fleshy = 25, heal = 14, radiation = 12,
    },
    leggings = {
        description = "Space Leggings",
        slot = "armor_legs",
        fleshy = 20, heal = 12, radiation = 10,
    },
    boots = {
        description = "Space Boots",
        slot = "armor_feet",
        fleshy = 10, heal = 12, radiation = 8,
    },
}

for piece, def in pairs(PIECES) do
    armor:register_armor(MOD .. ":spacesuit_" .. piece, {
        description = def.description,
        inventory_image = MOD .. "_inv_spacesuit_" .. piece .. ".png",
        texture = MOD .. "_spacesuit_" .. piece .. ".png",
        preview = MOD .. "_spacesuit_" .. piece .. "_preview.png",
        groups = {
            [def.slot] = 1,
            armor_heal = def.heal,
            armor_use = ARMOR_USE,
        },
        armor_groups = {fleshy = def.fleshy, radiation = def.radiation},
        damage_groups = {cracky = 2, snappy = 2, choppy = 2, crumbly = 2, level = 2},
    })

    local name = MOD .. ":spacesuit_" .. piece
    local groups = table.copy(core.registered_items[name].groups)
    groups.not_in_creative_inventory = nil
    groups.not_in_craft_guide = nil
    core.override_item(name, {groups = groups})
end


local function worn_items(player)
    local worn = {}
    local inv = core.get_inventory({
        type = "detached",
        name = player:get_player_name() .. "_armor",
    })
    if inv then
        for _, stack in ipairs(inv:get_list("armor") or {}) do
            if not stack:is_empty() then
                worn[stack:get_name()] = true
            end
        end
    end
    return worn
end

function galactictest.has_spacesuit(player)
    local worn = worn_items(player)
    for piece in pairs(PIECES) do
        if not worn[MOD .. ":spacesuit_" .. piece] then
            return false
        end
    end
    return true
end
