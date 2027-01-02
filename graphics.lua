-- wrappers for usagi's functions
-- camera actually stores all the "draw calls", dunno if it's a good idea
local M = {}

-- x y is center position
function M.new_camera(x, y, w, h)
    local C = {
        pos = VEC2(x, y),
        size = VEC2(w, h),
        hsize = VEC2(w / 2, h / 2), --micro optimization to not divide every time we draw, mostly to not allocate a new vector by accident
        project_xy = M.camera_project_xy,
        --project_rect_to_points = M.camera_project_xywh_xyxy,
        -- functions for drawing directly to the screen
        line = M.camera_draw_line,
        line_ex = M.camera_draw_line_ex,
        -- things using the ECS
        drawn_layer = {}, -- list of things to draw, each layer is a separate table for simple z sorting
        queue_draw = M.drawn_layer_insert,
    }
    return C
end

function M.new_default_camera()
    return M.new_camera(0, 0, usagi.GAME_W, usagi.GAME_H)
end

function M.camera_project_xy(self, x, y)
    x = x - self.pos.x + self.hsize.x
    y = y - self.pos.y + self.hsize.y
    return x, y
end

--[[
function M.camera_project_xywh_xyxy(self, x, y, w, h)
    local xx, yy = self:project_xy(x, y)
    return xx - w / 2, yy - h / 2, xx + w / 2, yy + h / 2
end
]]

-- just for the gfx.line() function basically
local function camera_project_xyxy(self, x1, y1, x2, y2)
    x1 = x1 - self.pos.x + self.hsize.x
    y1 = y1 - self.pos.y + self.hsize.y
    x2 = x2 - self.pos.x + self.hsize.x
    y2 = y2 - self.pos.y + self.hsize.y
    return x1, y1, x2, y2
end

function M.camera_draw_line(self, x1, y1, x2, y2, color, alpha)
    x1, y1, x2, y2 = camera_project_xyxy(self, x1, y1, x2, y2)
    gfx.line(x1, y1, x2, y2, color, alpha)
end

function M.camera_draw_line_ex(self, x1, y1, x2, y2, thickness, color, alpha)
    x1, y1, x2, y2 = camera_project_xyxy(self, x1, y1, x2, y2)
    gfx.line_ex(x1, y1, x2, y2, thickness, color, alpha)
end

---@class GFX.cmd_type
M.cmd_type = {
    CIRC = 1,
    RECT = 2,
    SPR = 3,
    LINE = 4,
    CROSS = 5,
}
---@class GFX.align
M.align = {
    TOP_LEFT  = 1,
    TOP_MID   = 2,
    TOP_RIGHT = 3,
    MID_LEFT  = 4,
    CENTER    = 5,
    MID_RIGHT = 6,
    BOT_LEFT  = 7,
    BOT_MID   = 8,
    BOT_RIGHT = 9,
}

---@class               GFX.draw_cmd
---@field t             GFX.cmd_type
---@field x             number
---@field y             number
---@field z             integer --layer
---@field screen_coord  boolean -- if true x, y are screen coordinates, else projects to camera position
---@field size?         number -- generic number that acts as both w, h and 2*r
---@field r?            number
---@field w?            number
---@field h?            number
---@field color?        integer
---@field alpha?        number --nil for alpha 1 (opaque)
---@field thickness?    number
---@field fill?         boolean
---@field index?        integer --sprite index for spr()
---@field align?        GFX.align --nil for whatever is defualt for cmd_type
--used for coordinates in tiles instead of pixels (actually added to pixel coordinates as an offset)
---@field tx            integer
---@field ty            integer
---@field tw            integer
---@field th            integer

function M.drawn_layer_insert(self, cmd)
    local z = cmd.z or 0
    if self.drawn_layer[z] == nil then self.drawn_layer[z] = {} end
    table.insert(self.drawn_layer[z], cmd)
end

-- actually draws things to the screen
function M.camera_draw(self)
    -- live reloading hack
    -- half the reason for storing draw calls in camera is an excuse to call a camera function every frame to sneak this in
    if usagi.IS_DEV then
        self.project_xy = M.camera_project_xy
        --self.project_rect_to_points = M.camera_project_xywh_xyxy
        self.line = M.camera_draw_line
        self.line_ex = M.camera_draw_line_ex
    end
    self.hsize = self.size / 2

    -- actually draw
    local order = {}
    for k, _ in pairs(self.drawn_layer) do table.insert(order, k) end
    -- order is backwards so +Z is behind, just to keep coordinates right handed
    table.sort(order, function(a, b) return a > b end)
    for l, z in ipairs(order) do
        --draw the list here
        gfx.text("layer " .. z, 240, 0 + l * 20, gfx.COLOR_YELLOW)
        gfx.text("count " .. #self.drawn_layer[z], 240, 10 + l * 20, gfx.COLOR_YELLOW)
        for i, cmd in ipairs(self.drawn_layer[z]) do
            local x = (cmd.x or 0) + (cmd.tx or 0) * usagi.SPRITE_SIZE
            local y = (cmd.y or 0) + (cmd.ty or 0) * usagi.SPRITE_SIZE
            if cmd.screen_coord ~= true then
                x, y = self:project_xy(x, y)
            end

            local w, h, size = nil, nil, nil
            if cmd.w ~= nil or cmd.tw ~= nil then w = (cmd.w or 0) + (cmd.tw or 0) * usagi.SPRITE_SIZE end
            if cmd.h ~= nil or cmd.th ~= nil then h = (cmd.h or 0) + (cmd.th or 0) * usagi.SPRITE_SIZE end
            if cmd.size ~= nil or cmd.tsize ~= nil then size = (cmd.size or 0) + (cmd.tsize or 0) * usagi.SPRITE_SIZE end

            if cmd.t == M.cmd_type.CIRC then
                local r = cmd.r or size / 2
                local color, alpha = cmd.color, cmd.alpha
                --align
                local al = cmd.align
                if al == nil then goto draw end
                if al == M.align.TOP_LEFT or al == M.align.MID_LEFT or al == M.align.BOT_LEFT then
                    x = x + r
                elseif al == M.align.TOP_RIGHT or al == M.align.MID_RIGHT or al == M.align.BOT_RIGHT then
                    x = x - r
                end
                if al == M.align.TOP_LEFT or al == M.align.TOP_MID or al == M.align.TOP_RIGHT then
                    y = y + r
                elseif al == M.align.BOT_LEFT or al == M.align.BOT_MID or al == M.align.BOT_RIGHT then
                    y = y - r
                end
                --draw
                ::draw::
                if cmd.fill == true then
                    gfx.circ_fill(x, y, r, color, alpha)
                elseif cmd.thickness ~= nil then
                    gfx.circ_ex(x, y, r, cmd.thickness, color, alpha)
                else
                    gfx.circ(x, y, r, color, alpha)
                end
            elseif cmd.t == M.cmd_type.RECT then
                if w == nil or h == nil then w, h = size or 1, size or 1 end
                local color, alpha = cmd.color, cmd.alpha
                --align
                local al = cmd.align
                if al == nil then goto draw end
                if al == M.align.TOP_RIGHT or al == M.align.MID_RIGHT or al == M.align.BOT_RIGHT then
                    x = x - w
                elseif al == M.align.TOP_MID or al == M.align.CENTER or al == M.align.BOT_MID then
                    x = x - w / 2
                end
                if al == M.align.BOT_LEFT or al == M.align.BOT_MID or al == M.align.BOT_RIGHT then
                    y = y - h
                elseif al == M.align.MID_LEFT or al == M.align.CENTER or al == M.align.MID_RIGHT then
                    y = y - h / 2
                end
                --draw
                ::draw::
                if cmd.fill == true then
                    gfx.rect_fill(x, y, w, h, color, alpha)
                elseif cmd.thickness ~= nil then
                    gfx.rect_ex(x, y, w, h, cmd.thickness, color, alpha)
                else
                    gfx.rect(x, y, w, h, color, alpha)
                end
            elseif cmd.t == M.cmd_type.CROSS then
                local ww = cmd.r or math.ceil((w or size) / 2)
                local hh = cmd.r or math.ceil((h or size) / 2)
                local color, alpha = cmd.color, cmd.alpha
                --align
                local al = cmd.align
                if al == nil then goto draw end
                if al == M.align.TOP_LEFT or al == M.align.MID_LEFT or al == M.align.BOT_LEFT then
                    x = x + ww
                elseif al == M.align.TOP_RIGHT or al == M.align.MID_RIGHT or al == M.align.BOT_RIGHT then
                    x = x - ww
                end
                if al == M.align.TOP_LEFT or al == M.align.TOP_MID or al == M.align.TOP_RIGHT then
                    y = y + hh
                elseif al == M.align.BOT_LEFT or al == M.align.BOT_MID or al == M.align.BOT_RIGHT then
                    y = y - hh
                end
                --draw
                ::draw::
                local x1 = x - ww - 1
                local xc = x
                local x2 = x + ww
                local y1 = y - hh - 1
                local yc = y
                local y2 = y + hh
                if cmd.thickness ~= nil then
                    gfx.line_ex(x1, yc, x2, yc, cmd.thickness, color, alpha)
                    gfx.line_ex(xc, y1, xc, y2, cmd.thickness, color, alpha)
                else
                    gfx.line(x1, yc, x2, yc, color, alpha)
                    gfx.line(xc, y1, xc, y2, color, alpha)
                end
            elseif cmd.t == M.cmd_type.SPR then
                local tw = cmd.tw or cmd.tsize or 1
                local th = cmd.th or cmd.tsize or 1
                local sw, sh = tw * usagi.SPRITE_SIZE, th * usagi.SPRITE_SIZE
                local idx = cmd.index
                local sc, sr = (idx - 1) % SPRITE_SHEET_TILE_COUNT_X, math.floor((idx - 1) / SPRITE_SHEET_TILE_COUNT_X)
                local sx, sy = sc * usagi.SPRITE_SIZE, sr * usagi.SPRITE_SIZE
                --TODO align
                gfx.sspr(sx, sy, sw, sh, x, y, cmd.alpha)
            else
                error("not implemented cmd_type" .. tostring(cmd.t))
            end
        end
    end
    -- cleanup for next frame
    self.drawn_layer = {}
end

function M.draw_component(ecs, dt)
    for _, e in ipairs(ecs.ent) do
        if e.draw_cmd == nil then goto next_ent end

        local cmd = table.copy(e.draw_cmd)
        local x, y = cmd.x or 0, cmd.y or 0
        if e.gpos ~= nil then
            x = x + e.gpos.x
            y = y + e.gpos.y
        end
        cmd.x, cmd.y = x, y
        State.camera:queue_draw(cmd)

        ::next_ent::
    end
end

return M
