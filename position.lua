local M = {}


function M.update(ecs, dt)
    for i, e in ipairs(ecs.ent) do
        if e.pos == nil then goto continue end
        -- doing it with x and y separate avoids an allocation, this is a bit of a hotspot so whatever
        if e.vel ~= nil then
            if e.acc ~= nil then
                e.vel.x = e.vel.x + e.acc.x * dt
                e.vel.y = e.vel.y + e.acc.y * dt
            end
            e.pos.x = e.pos.x + e.vel.x * dt
            e.pos.y = e.pos.y + e.vel.y * dt
        end
        if ecs:ent_id(e.parent_id) == nil then
            e.gpos = e.pos
        else
            local ppos = ecs:ent_id(e.parent_id).gpos or VEC2(0, 0)
            e.gpos = e.pos + ppos
        end
        ::continue::
    end
end

--[[
function M.draw(ecs, dt)
end
]]


return M
