local M = {}

--[[
local create_component = function(_, arg)
    return {
        arg = arg,
    }
end
setmetatable(M, { __call = create_component })
]]

--[[
function M.update(ecs, dt)
    for _, e in ipairs(ecs.ent) do

    end
end
]]


--[[
function M.draw(ecs, dt)
    for _, e in ipairs(ecs.ent) do

    end
end
]]


return M
