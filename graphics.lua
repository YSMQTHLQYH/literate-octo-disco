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
    SPRITE = 3,
    LINE = 4,
    CROSS = 5,
}

---@class               draw_cmd
---@field t          GFX.cmd_type
---@field x             number
---@field y             number
---@field z             integer --layer
---@field size?         number -- generic number that acts as both w, h and 2*r
---@field r?            number
---@field w?            number
---@field h?            number
---@field color?        integer
---@field alpha?        number --nil for alpha 1 (opaque)
---@field thickness?    number
---@field fill?         boolean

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
    table.sort(order)
    for l, z in ipairs(order) do
        --draw the list here
        gfx.text("layer " .. z, 240, 0 + l * 20, gfx.COLOR_YELLOW)
        gfx.text("count " .. #self.drawn_layer[z], 240, 10 + l * 20, gfx.COLOR_YELLOW)
        for i, cmd in ipairs(self.drawn_layer[z]) do
            if cmd.t == M.cmd_type.CIRC then
                local r = cmd.r or cmd.size / 2
                if cmd.fill == true then
                    gfx.circ_fill(cmd.x, cmd.y, r, cmd.color, cmd.alpha)
                elseif cmd.thickness ~= nil then
                    gfx.circ_ex(cmd.x, cmd.y, r, cmd.thickness, cmd.color, cmd.alpha)
                else
                    gfx.circ(cmd.x, cmd.y, r, cmd.color, cmd.alpha)
                end
            elseif cmd.t == M.cmd_type.RECT then
                local w = cmd.w or cmd.size
                local h = cmd.h or cmd.size
                if cmd.fill == true then
                    gfx.rect_fill(cmd.x, cmd.y, w, h, cmd.color, cmd.alpha)
                elseif cmd.thickness ~= nil then
                    gfx.rect_ex(cmd.x, cmd.y, w, h, cmd.thickness, cmd.color, cmd.alpha)
                else
                    gfx.rect(cmd.x, cmd.y, w, h, cmd.color, cmd.alpha)
                end
            elseif cmd.t == M.cmd_type.CROSS then
                local w = cmd.r or math.ceil((cmd.w or cmd.size) / 2)
                local h = cmd.r or math.ceil((cmd.h or cmd.size) / 2)
                local x1 = cmd.x - w - 1
                local xc = cmd.x
                local x2 = cmd.x + w
                local y1 = cmd.y - h - 1
                local yc = cmd.y
                local y2 = cmd.y + h
                if cmd.thickness ~= nil then
                    gfx.line_ex(x1, yc, x2, yc, cmd.thickness, cmd.color, cmd.alpha)
                    gfx.line_ex(xc, y1, xc, y2, cmd.thickness, cmd.color, cmd.alpha)
                else
                    gfx.line(x1, yc, x2, yc, cmd.color, cmd.alpha)
                    gfx.line(xc, y1, xc, y2, cmd.color, cmd.alpha)
                end
            else
                error("not implemented cmd_type" .. tostring(cmd.t))
            end
        end
    end
    -- cleanup for next frame
    self.drawn_layer = {}
end

return M
