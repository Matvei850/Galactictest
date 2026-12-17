local MOD = galactictest.modname

if not core.get_modpath("bucket") then
    core.log("warning", "[galactictest] bucket mod missing, Oil Refiner disabled")
    return
end

technic.register_recipe_type("refining", {
    description = "Refining",
    icon = MOD .. "_mv_oil_refiner_front_active.png",
})

function galactictest.register_refiner_recipe(data)
    data.time = data.time or 10
    technic.register_recipe("refining", data)
end

galactictest.register_refiner_recipe({
    input = {MOD .. ":bucket_oil"},
    output = MOD .. ":bucket_fuel",
    time = 10,
})

technic.register_base_machine({
    typename = "refining",
    machine_name = "oil_refiner",
    machine_desc = "@1 Oil Refiner",
    modname = MOD,
    tier = "MV",
    demand = {500, 400, 300},
    speed = 1,
    upgrade = 1,
    tube = 1,
})


local TECHAGE_OIL_ITEM = "techage:bucket_oil"

local OIL_ITEM = galactictest.has_techage and TECHAGE_OIL_ITEM
    or (MOD .. ":bucket_oil")

galactictest.register_refiner_recipe({
    input = {OIL_ITEM},
    output = MOD .. ":bucket_fuel",
    time = 10,
})