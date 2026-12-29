local M = {}

--idk where to put this, lua not having this built in is dumb
function table.copy(t)
    local u = {}
    for k, v in pairs(t) do u[k] = v end
    return setmetatable(u, getmetatable(t))
end

function table.copy_recursive(t)
    local u = {}
    for k, v in pairs(t) do
        if type(v) == "table" then
            u[k] = table.copy_recursive(v)
        else
            u[k] = v
        end
    end
    return setmetatable(u, getmetatable(t))
end

-- just to avoid needing to wrap things in a table
-- local x1, y1, x2, y2 = UTIL.rect_to_points_vars(x, y, w, h)
function M.rect_to_points_vars(x, y, w, h)
    return x - w / 2, y - h / 2, x + w / 2, y + h / 2
end

return M
