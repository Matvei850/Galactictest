local MOD = galactictest.modname

local function register_liquid(def)
    local source = MOD .. ":" .. def.name .. "_source"
    local flowing = MOD .. ":" .. def.name .. "_flowing"
    local color = "^[colorize:" .. def.color .. ":220"

    local function water_tile(texture, length, culling)
        return {
            name = texture .. color,
            backface_culling = culling,
            animation = {type = "vertical_frames", aspect_w = 16, aspect_h = 16, length = length},
        }
    end

    local common = {
        use_texture_alpha = "opaque",
        paramtype = "light",
        walkable = false,
        pointable = false,
        diggable = false,
        buildable_to = true,
        is_ground_content = false,
        drop = "",
        drowning = 1,
        liquid_alternative_flowing = flowing,
        liquid_alternative_source = source,
        liquid_viscosity = def.viscosity,
        liquid_renewable = false,
        post_effect_color = def.effect_color,
    }

    local source_def = table.copy(common)
    source_def.description = def.description .. " Source"
    source_def.drawtype = "liquid"
    source_def.tiles = {
        water_tile("default_water_source_animated.png", 2, false),
        water_tile("default_water_source_animated.png", 2, true),
    }
    source_def.liquidtype = "source"
    source_def.groups = {[def.name] = 3, liquid = 2}
    core.register_node(source, source_def)

    local flowing_def = table.copy(common)
    flowing_def.description = "Flowing " .. def.description
    flowing_def.drawtype = "flowingliquid"
    flowing_def.tiles = {"default_water_source_animated.png" .. color}
    flowing_def.special_tiles = {
        water_tile("default_water_flowing_animated.png", 0.5, false),
        water_tile("default_water_flowing_animated.png", 0.5, true),
    }
    flowing_def.paramtype2 = "flowingliquid"
    flowing_def.liquidtype = "flowing"
    flowing_def.groups = {[def.name] = 3, liquid = 2, not_in_creative_inventory = 1}
    core.register_node(flowing, flowing_def)

    if core.get_modpath("bucket") then
        bucket.register_liquid(source, flowing, MOD .. ":bucket_" .. def.name,
            MOD .. "_bucket_" .. def.name .. ".png", def.description .. " Bucket")
    end
end

register_liquid({
    name = "oil",
    description = "Oil",
    color = "#000000",
    strength = 255,
    effect_color = {a = 255, r = 0, g = 0, b = 0},
    viscosity = 6,
})

register_liquid({
    name = "fuel",
    description = "Fuel",
    color = "#e8d020",
    effect_color = {a = 200, r = 232, g = 208, b = 32},
    viscosity = 2,
})


local PAD_NAME = MOD .. ":launch_pad"
local PAD_GROUP = "galactictest_launch_pad"

core.register_node(PAD_NAME, {
    description = "Launch Pad",
    drawtype = "nodebox",
    node_box = {
        type = "fixed",
        fixed = {-0.5, -0.5, -0.5, 0.5, -0.5 + 2 / 16, 0.5},
    },
    selection_box = {
        type = "fixed",
        fixed = {-0.5, -0.5, -0.5, 0.5, -0.5 + 2 / 16, 0.5},
    },
        tiles = {MOD .. "_launch_pad.png"},
    paramtype = "light",
    sunlight_propagates = true,
    walkable = true,
    groups = {cracky = 2, [PAD_GROUP] = 1},
    sounds = default.node_sound_metal_defaults(),
})

function galactictest.is_launch_pad(pos)
    local node = core.get_node_or_nil(pos)
    return node ~= nil and core.get_item_group(node.name, PAD_GROUP) > 0
end

galactictest.has_techage = core.get_modpath("techage") ~= nil

if not galactictest.has_techage then
   register_liquid({
    name = "oil",
    description = "Oil",
    color = "#000000",
    strength = 255,
    effect_color = {a = 255, r = 0, g = 0, b = 0},
    viscosity = 6,
})
end