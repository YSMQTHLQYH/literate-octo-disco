local M = {}

---@class DAMGE.damage
---@field dmg           number
---@field continuous?   boolean

local create_component = function(_, dmg, continuous)
    return {
        dmg = dmg,
        continuous = continuous or false,
    }
end

function M.calculate(def_e, att_e, dt)
    if att_e.damage == nil or def_e.health == nil then return nil end
    if att_e.damage.continuous == true then
        return att_e.damage.dmg * dt
    end
    return att_e.damage.dmg
end

--[[
function M.update(ecs, dt)
end
]]


--[[
function M.draw(ecs, dt)
end
]]

setmetatable(M, { __call = create_component })

return M
