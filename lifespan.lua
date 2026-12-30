local M = {}


function M.update(ecs, dt)
    for _, e in ipairs(ecs.ent) do
        if e.lifespan ~= nil then
            e.lifespan = e.lifespan - dt
            if e.lifespan <= 0 then e.queued_for_remove = true end
        end
    end
end

--[[
function M.draw(ecs, dt)
end
]]


return M
