local M = {}

-- +X is right, +Y is down, +Z is away the camera:
-- right handed coordinates, positive angle is clockwise
ROT = {
    UP = -math.pi / 2,
    RIGHT = 0.0,
    DOWN = math.pi / 2,
    LEFT = math.pi
}
REV = math.pi * 2

function M.update(ecs, dt)
    for i, e in ipairs(ecs.ent) do
        if e.pos == nil then goto continue end

        if e.rot_vel ~= nil then
            if e.rot_acc ~= nil then e.rot_vel = e.rot_vel + e.rot_acc * dt end
            e.rot = e.rot + e.rot_vel * dt
        end
        -- doing it with x and y separate avoids an allocation, this is a bit of a hotspot so whatever
        local vx, vy = 0, 0
        if e.acc ~= nil then
            vx = e.acc.x * dt
            vy = e.acc.y * dt
        end
        if e.vel ~= nil then
            vx = vx + e.vel.x
            vy = vy + e.vel.y
            e.vel.x = vx
            e.vel.y = vy

            if e.rot ~= nil then
                local s, c = math.sin(e.rot), math.cos(e.rot)
                vx, vy = vx * c + vy * s, vx * s + vy * c
            end

            e.pos.x = e.pos.x + vx * dt
            e.pos.y = e.pos.y + vy * dt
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
