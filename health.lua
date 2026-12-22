local M = {}


---@class HEALTH.health
---@field hp        number
---@field max_hp    number

local create_component = function(_, hp) --_ is dummy argument as this is the module's __call(), so it is just M
    local health = {
        hp = hp,
        max_hp = hp,
    }
    return health
end

function M.update(ecs, dt)
    for i, e in ipairs(ecs.ent) do
        if e.health == nil then goto next_ent end

        if e.health.hp == nil then e.health.hp = e.health.max_hp end
        if e.health.hp <= 0 then e.queued_for_remove = true end

        ::next_ent::
    end
end

function M.draw(ecs, dt)
    for i, e in ipairs(ecs.ent) do
        if e.health == nil then goto next_ent end

        --hp bar
        if e.gpos == nil then goto next_ent end
        local mhp = e.health.max_hp or 0
        local hp = e.health.hp or mhp
        --skip full hp bars
        if hp == mhp then goto next_ent end

        local x, y = State.camera:project_xy(e.gpos.x, e.gpos.y)
        local w, h = mhp * 4, 4
        local ratio = hp / mhp
        local align = GFX.align.MID_LEFT

        local offset_x = w / 2
        local offset_y = 20

        State.camera:queue_draw {
            x = x - offset_x,
            y = y - offset_y,
            z = 20001,
            t = GFX.cmd_type.RECT,
            fill = true,
            w = w * ratio,
            h = h,
            color = gfx.COLOR_GREEN,
            align = align,
        }
        State.camera:queue_draw {
            x = x - offset_x,
            y = y - offset_y,
            z = 20000,
            t = GFX.cmd_type.RECT,
            fill = true,
            w = w,
            h = h,
            color = gfx.COLOR_RED,
            align = align,
        }

        ::next_ent::
    end
end

--ok cool this survives hot reloading
setmetatable(M, { __call = create_component })

return M
