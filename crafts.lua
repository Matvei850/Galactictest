local MOD = galactictest.modname

core.register_craft({
    output = MOD .. ":air_tank_small",
     recipe = {
    {"", MOD .. ":carbon_steel_plate", ""},
    {"", "bucket:bucket_empty", ""},
    {"", "technic:stainless_steel_ingot", ""},
    },
})

core.register_craft({
    output = MOD .. ":air_tank_medium",
     recipe = {
    {MOD .. ":carbon_steel_plate", MOD .. ":carbon_steel_plate"},
    {"bucket:bucket_empty", "bucket:bucket_empty"},
    {"technic:stainless_steel_ingot", "technic:stainless_steel_ingot"},
    },
})

core.register_craft({
    output = MOD .. ":air_tank_large",
     recipe = {
    { MOD .. ":carbon_steel_plate", MOD .. ":carbon_steel_plate",  MOD .. ":carbon_steel_plate"},
    {"bucket:bucket_empty", "bucket:bucket_empty", "bucket:bucket_empty"},
    {"technic:stainless_steel_ingot", "technic:stainless_steel_ingot", "technic:stainless_steel_ingot"},
    },
})

core.register_craft({
    output = MOD .. ":mv_air_compressor",
    recipe = {
        {"technic:stainless_steel_ingot", "basic_materials:motor", "technic:stainless_steel_ingot"},
        {"pipeworks:filter", "technic:mv_compressor", "pipeworks:filter"},
        {"technic:stainless_steel_ingot", "basic_materials:gear_steel", "technic:stainless_steel_ingot"},
    },
})

    core.register_craft({
        output = MOD .. ":mv_oil_refiner",
        recipe = {
            {"basic_materials:motor", "technic:mv_transformer",   "basic_materials:gear_steel"},
            {"bucket:bucket_empty", "technic:machine_casing", "bucket:bucket_empty"},
            {"technic:stainless_steel_ingot", "technic:mv_cable",       "technic:stainless_steel_ingot"},
        },
    })

core.register_craft({
    output = MOD .. ":nasa_workbench",
    recipe = {
        {"basic_materials:carbon_steel_bar", "technic:carbon_steel_block", "basic_materials:carbon_steel_bar"},
        { MOD .. ":steel_plate",    "basic_materials:energy_crystal_simple",   MOD .. ":steel_plate"},
        { MOD .. ":steel_plate", "pipeworks:autocrafter",               MOD .. ":steel_plate"},
    },
})


core.register_craft({
    output = MOD .. ":launch_pad 9",
    recipe = {
        {"technic:stainless_steel_ingot", "technic:stainless_steel_ingot", "technic:stainless_steel_ingot"},
        {"technic:stainless_steel_block",        "technic:stainless_steel_block",        "technic:stainless_steel_block"},
    },
})

    core.register_craft({
        output = MOD .. ":mv_fuel_filler",
        recipe = {
            {"technic:stainless_steel_ingot", "bucket:bucket_empty",    "technic:stainless_steel_ingot"},
            {"pipeworks:tube_1",              "technic:mv_transformer", "pipeworks:tube_1"},
            {"technic:stainless_steel_ingot", "technic:mv_cable",       "technic:stainless_steel_ingot"},
        },
    })


core.register_craft({
    output = MOD .. ":mixed_metal_plate",
    recipe = {
        {MOD .. ":carbon_steel_plate",  MOD .. ":steel_plate", MOD .. ":bronze_plate"},
        {MOD .. ":carbon_steel_plate", MOD .. ":steel_plate", MOD .. ":bronze_plate"},
        {MOD .. ":carbon_steel_plate", MOD .. ":steel_plate", MOD .. ":bronze_plate"},
    },
})

core.register_craft({
    output = MOD .. ":rocket_fins",
    recipe = {
        {"",                                MOD .. ":carbon_steel_plate", ""},
        {MOD .. ":heavy_plate",        MOD .. ":carbon_steel_plate", MOD .. ":heavy_plate"},
        {MOD .. ":heavy_plate", "",                                MOD .. ":heavy_plate"},
    },
})

core.register_craft({
    output = MOD .. ":engine_tier_1",
    recipe = {
        {MOD .. ":heavy_plate", "basic_materials:motor",  MOD .. ":heavy_plate"},
        {MOD .. ":heavy_plate",        "technic:lv_generator",  "basic_materials:gear_steel"},
        {MOD .. ":heavy_plate",       "pipeworks:storage_tank_0",    MOD .. ":heavy_plate"},
    },
})

core.register_craft({
    output = MOD .. ":nose_cone",
    recipe = {
        {"",                           "basic_materials:energy_crystal_simple", ""},
        {MOD .. ":heavy_plate",        MOD .. ":carbon_steel_plate", MOD .. ":heavy_plate"},
        {MOD .. ":heavy_plate",        MOD .. ":carbon_steel_plate",        MOD .. ":heavy_plate"},
    },
})

core.register_craft({
    output = MOD .. ":air_gear",
    recipe = {
        {"basic_materials:stainless_steel_bar", MOD .. ":carbon_steel_plate", "basic_materials:stainless_steel_bar"},
        {MOD .. ":steel_plate",        "pipeworks:storage_tank_0",  MOD .. ":steel_plate"},
        {"pipeworks:tube_1", "pipeworks:filter",       "pipeworks:tube_1"},
    },
})

core.register_craft({
    output = MOD .. ":spacesuit_chestplate",
    recipe = {
        {"technic:stainless_steel_ingot",  "basic_materials:energy_crystal_simple","technic:stainless_steel_ingot"},
        {"technic:stainless_steel_ingot",    "3d_armor:chestplate_steel",  "technic:stainless_steel_ingot"},
        {"technic:stainless_steel_ingot", "technic:stainless_steel_ingot",       "technic:stainless_steel_ingot"},
    },
})

core.register_craft({
    output = MOD .. ":spacesuit_leggings",
    recipe = {
        {"technic:stainless_steel_ingot",  "technic:stainless_steel_ingot","technic:stainless_steel_ingot"},
        {"technic:stainless_steel_ingot",    "3d_armor:leggings_steel",  "technic:stainless_steel_ingot"},
        {"technic:stainless_steel_ingot", "technic:stainless_steel_ingot",       "technic:stainless_steel_ingot"},
    },
})

core.register_craft({
    output = MOD .. ":spacesuit_boots",
    recipe = {
        {"technic:stainless_steel_ingot",  "technic:stainless_steel_ingot","technic:stainless_steel_ingot"},
        {"technic:stainless_steel_ingot",    "3d_armor:boots_steel",  "technic:stainless_steel_ingot"},
        {"technic:stainless_steel_ingot", "technic:stainless_steel_ingot",       "technic:stainless_steel_ingot"},
    },
})

core.register_craft({
    output = MOD .. ":spacesuit_helmet",
    recipe = {
        {"default:glass",  "default:glass","default:glass"},
        {"default:glass",    "3d_armor:helmet_steel",  "default:glass"},
        {"pipeworks:tube_1", "pipeworks:filter",       "technic:stainless_steel_ingot"},
    },
})

core.register_craft({
    output = MOD .. ":mv_air_distributor",
    recipe = {
        {"technic:stainless_steel_ingot", "technic:mv_transformer",       "pipeworks:filter"},
        {"basic_materials:gear_steel",         "technic:machine_casing", "pipeworks:pipe_1_empty"},
        {"technic:stainless_steel_ingot", "technic:mv_cable",       "basic_materials:motor"},
    },
})

core.register_craft({
    output = MOD .. ":air_storage",
    recipe = {
        {"technic:stainless_steel_ingot", "pipeworks:pipe_1_empty",   "technic:stainless_steel_ingot"},
        {"pipeworks:storage_tank_0",      "technic:machine_casing",   "pipeworks:storage_tank_0"},
        {"technic:stainless_steel_ingot", "pipeworks:pipe_1_empty",   "technic:stainless_steel_ingot"},
    },
})

core.register_craft({
    output = MOD .. ":hv_bubble_distributor",
    recipe = {
        {"technic:composite_plate", "technic:hv_transformer",       "technic:composite_plate"},
        {"basic_materials:motor",   "technic:machine_casing", "pipeworks:mese_filter"},
        {"technic:composite_plate", "technic:hv_cable",       "technic:composite_plate"},
    },
})

core.register_craft({
    output = MOD .. ":parachute",
    recipe = {
        {"wool:white",     "wool:white",     "wool:white"},
        {"farming:string", "",               "farming:string"},
        {"",               "farming:string", ""},
    },
})

-- ===== compressor recipes (technic compressor) =====

technic.register_compressor_recipe({
    input = {"default:steel_ingot 5"},
    output = MOD .. ":steel_plate",
})

technic.register_compressor_recipe({
    input = {"default:bronze_ingot 5"},
    output = MOD .. ":bronze_plate",
})

technic.register_compressor_recipe({
    input = {"technic:carbon_steel_ingot 5"},
    output = MOD .. ":carbon_steel_plate",
})

technic.register_compressor_recipe({
    input = {MOD .. ":mixed_metal_plate"},
    output = MOD .. ":heavy_plate",
})

technic.register_compressor_recipe({
    input = {MOD .. ":meteoric_iron_ingot"},
    output = MOD .. ":meteoric_iron_plate",
})

-- ===== Cooking =====

core.register_craft({
    type = "cooking",
    output = MOD .. ":mars_stone",
    recipe = MOD .. ":mars_cobble",
})

core.register_craft({
    type = "cooking",
    output = MOD .. ":moon_stone",
    recipe = MOD .. ":moon_cobble",
})

core.register_craft({
    type = "cooking",
    output = MOD .. ":meteoric_iron_ingot",
    recipe = MOD .. ":raw_meteoric_iron",
    cooktime = 10,
})

-- ===== Alloying =====
technic.register_alloy_recipe({
    input = {MOD .. ":heavy_plate", MOD .. ":meteoric_iron_plate"},
    output = MOD .. ":reinforced_plate_t2",
    time = 10,
})