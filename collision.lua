local M = {}
HITBOX = {} -- not super clean but whatever making an AABB hitbox calling COLLISION.AABB() feel wrong

---@class COLLISION.hitbox_type
M.hitbox_type = {
    CIRC = 1,
    AABB = 2,
}
HITBOX.TYPE_CIRC = M.hitbox_type.CIRC
HITBOX.TYPE_AABB = M.hitbox_type.AABB

---@class COLLISION.hitbox
---@field t             COLLISION.hitbox_type
---@field layer         table -- layer this hitbox is on                    -- array of layer indexes
---@field mask          table -- layer this hitbox checks for collisions    -- array of layer indexes
---@field r             number  --if hitbox is not a circle this is radius of bounding circle
---@field w?            number
---@field h?            number
---@field offset?       table --VEC2
--not that this is stored one-way
---@field collisions    table -- array of things currently colliding with, calculated every frame --stores entity indexes



local function wrap_layer_mask(layer, mask)
    local l, m
    if type(layer) == "table" then
        l = layer
    else
        l = {}
        table.insert(l, layer)
    end
    if type(mask) == "table" then
        m = mask
    else
        m = {}
        table.insert(m, mask)
    end
    return l, m
end

function HITBOX.CIRC(layer, mask, r, offset)
    local l, m = wrap_layer_mask(layer, mask)
    local hitbox = {
        t = HITBOX.TYPE_CIRC,
        layer = l,
        mask = m,
        r = r,
        offset = offset,
        collisions = {},
    }
    return hitbox
end

function HITBOX.AABB(layer, mask, w, h, offset)
    local l, m = wrap_layer_mask(layer, mask)
    local hitbox = {
        t = HITBOX.TYPE_AABB,
        layer = l,
        mask = m,
        offset = offset,
        collisions = {},
    }
    return M.hitbox_AABB_size(hitbox, w, h)
end

function M.hitbox_AABB_size(hitbox, w, h)
    hitbox.w = w
    hitbox.h = h
    local ww = w * w / 4
    local hh = h * h / 4
    hitbox.r = math.sqrt(ww + hh)
    return hitbox
end

function M.update(ecs, dt)
    local layers = {}
    for i, e in ipairs(ecs.ent) do
        if e.hitbox == nil then goto next_ent end
        e.hitbox.collisions = {}

        for _, l in ipairs(e.hitbox.layer) do
            if layers[l] == nil then layers[l] = {} end
            table.insert(layers[l], i)
        end
        ::next_ent::
    end
    for i, e in ipairs(ecs.ent) do
        if e.hitbox == nil then goto next_ent end
        if e.gpos == nil then error("missing gpos on " .. usagi.dump(e)) end

        local this = { x = e.gpos.x, y = e.gpos.y, r = e.hitbox.r }
        if e.hitbox.offset ~= nil then
            this.x = this.x - e.hitbox.offset.x
            this.y = this.y - e.hitbox.offset.y
        end
        for _, l in ipairs(e.hitbox.mask) do
            if layers[l] == nil then goto next_layer end

            for _, target_i in ipairs(layers[l]) do
                if i == target_i then goto next_target end -- no self collisions
                local target = ecs.ent[target_i]
                if target == nil then error("nil target") end
                if target.index == nil then error(usagi.dump(target)) end

                local that = { x = target.gpos.x, y = target.gpos.y, r = target.hitbox.r } --I named the other one this...
                if target.hitbox.offset ~= nil then
                    that.x = that.x - target.hitbox.offset.x
                    that.y = that.y - target.hitbox.offset.y
                end
                if not util.circ_overlap(this, that) then goto next_target end

                local type_a = e.hitbox.t
                local type_b = target.hitbox.t
                -- if bounding circles are both hitboxes being here is already a collision
                if type_a == HITBOX.TYPE_CIRC and type_b == HITBOX.TYPE_CIRC then goto collision end
                --lmao reusing Usagi.circ for the rects
                if type_a == HITBOX.TYPE_AABB then
                    this.w = e.hitbox.w or 0
                    this.h = e.hitbox.h or 0
                    this.x = this.x - this.w / 2
                    this.y = this.y - this.h / 2
                end
                if type_b == HITBOX.TYPE_AABB then
                    that.w = target.hitbox.w or 0
                    that.h = target.hitbox.h or 0
                    that.x = that.x - that.w / 2
                    that.y = that.y - that.h / 2
                end
                if type_a == HITBOX.TYPE_AABB and type_b == HITBOX.TYPE_CIRC then
                    if util.circ_rect_overlap(that, this) then goto collision else goto next_target end
                end
                if type_a == HITBOX.TYPE_CIRC and type_b == HITBOX.TYPE_AABB then
                    if util.circ_rect_overlap(this, that) then goto collision else goto next_target end
                end
                if type_a == HITBOX.TYPE_AABB and type_b == HITBOX.TYPE_AABB then
                    if util.rect_overlap(this, that) then goto collision else goto next_target end
                end

                --defualt fallback, no collision in case of invalid hitbox_type
                goto next_target

                ::collision::
                if target.index ~= target_i then
                    error("index of colliding object doesn't match: " ..
                        tostring(target.index) .. " " .. tostring(target_i))
                end --will probably delete
                table.insert(e.hitbox.collisions, target_i)

                ::next_target::
            end


            ::next_layer::
        end
        ::next_ent::
    end
end

function M.draw(ecs, dt)
    if not Debug.show_hitboxes then return end
    local z = -10

    for i, v in ipairs(State.ecs.ent) do
        if v.hitbox == nil or v.gpos == nil then goto continue end
        local xbase, ybase = v.gpos.x, v.gpos.y
        local xoff, yoff = xbase, ybase
        if v.hitbox.offset ~= nil then
            xoff, yoff = v.gpos.x - v.hitbox.offset.x, v.gpos.y - v.hitbox.offset.y
        end
        local color = gfx.COLOR_GREEN
        if #v.hitbox.collisions > 0 then color = gfx.COLOR_YELLOW end
        local cmd = {
            x = xoff,
            y = yoff,
            z = z + 1,
            fill = true,
            color = color,
            alpha = 0.75,
        }
        if v.hitbox.t == HITBOX.TYPE_CIRC then
            cmd.t = GFX.cmd_type.CIRC
            cmd.r = v.hitbox.r
        elseif v.hitbox.t == HITBOX.TYPE_AABB then
            cmd.t = GFX.cmd_type.RECT
            cmd.w = v.hitbox.w
            cmd.h = v.hitbox.h
            cmd.x = cmd.x - cmd.w / 2
            cmd.y = cmd.y - cmd.h / 2
        end
        State.camera:queue_draw(cmd)
        State.camera:queue_draw {
            x = xbase,
            y = ybase,
            z = z,
            t = GFX.cmd_type.CROSS,
            r = 2,
            color = gfx.COLOR_WHITE,
            alpha = 0.8,
        }
        --TODO add a camera function for text?
        local textx, texty = State.camera:project_xy(v.gpos.x, v.gpos.y)
        gfx.text(tostring(#v.hitbox.collisions), textx + 3, texty - 5, gfx.COLOR_WHITE)

        State.camera:queue_draw {
            x = xoff,
            y = yoff,
            z = z,
            t = GFX.cmd_type.CROSS,
            r = 3,
            color = gfx.COLOR_GREEN
        }
        ::continue::
    end
end

return M
