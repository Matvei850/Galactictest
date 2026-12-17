local MOD = galactictest.modname

local function wherein_has(ore_def, node)
    local w = ore_def.wherein
    if type(w) == "string" then
        return w == node
    elseif type(w) == "table" then
        for _, n in ipairs(w) do
            if n == node then
                return true
            end
        end
    end
    return false
end

local replace = {"default:stone"}
local seen = {["default:stone"] = true}

for _, ore_def in pairs(core.registered_ores) do
    local name = ore_def.ore
    local node_def = type(name) == "string" and core.registered_nodes[name]
    if node_def and not seen[name]
            and name ~= "air"
            and node_def.liquidtype == "none"   -- keep lava etc. untouched
            and wherein_has(ore_def, "default:stone") then
        seen[name] = true
        table.insert(replace, name)
    end
end

core.register_ore({
    ore_type = "blob",
    ore = MOD .. ":oil_source",
    wherein = replace,
    clust_scarcity = 80 * 80 * 80,   
    clust_size = 10,                
    y_max = -100,
    y_min = -400,
    noise_threshold = 0.0,
    noise_params = {
        offset = 0.5,
        scale = 0.2,
        spread = {x = 8, y = 4, z = 8},
        seed = 7345,
        octaves = 1,
        persist = 0.0,
    },
})

if not galactictest.has_techage then
    core.register_ore({
    })
end