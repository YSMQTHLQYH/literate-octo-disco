local M = {}

---@class SPAWN.repeat_type
M.repeat_type = {
    REMOVE = 1, -- removes the entire entity at the end, for dedicated spawner entities
    ONCE = 2,   -- keeps entity around, just removes the spawner component
    LOOP = 3,   -- keeps spawning until something else removes it
}

---@class SPAWN.state
M.state = {
    INITIAL_DELAY = 1,
    MAIN = 2,
    DONE = 3,
    LOOP_DELAY = 4,
}

---@class               SPAWN.spawner
---@field repeat_type   SPAWN.repeat_type
---@field state         SPAWN.state
---@field start_delay   number
---@field loop_delay    number
---@field time_left     number


function M.update(ecs, dt)
    for _, e in ipairs(ecs.ent) do
        if e.spawner == nil then goto next_ent end
        local sp = e.spawner

        local t = sp.time_left or 0
        t = t - dt

        while t <= 0 do --ready to do something
            print("do the thing " .. tostring(sp.state))
            if sp.state == M.state.INITIAL_DELAY then
                sp.state = M.state.MAIN
            elseif sp.state == M.state.MAIN then
                -- actually spawn something here
                t = t + 1.0
            elseif sp.state == M.state.DONE then
                -- done, repeat or get rid of spawner
                if sp.repeat_type == M.repeat_type.REMOVE then
                    e.queued_for_remove = true
                elseif sp.repeat_type == M.repeat_type.ONCE then
                    e.spawner = nil
                elseif sp.repeat_type == M.repeat_type.LOOP then
                    sp.state = M.state.LOOP_DELAY
                    t = t + sp.loop_delay
                else
                    error("spawner invalid repeat_type")
                end
            elseif sp.state == M.state.LOOP_DELAY then
                sp.state = M.state.MAIN
            else
                error("spawner invalid state")
            end
        end


        sp.time_left = t


        ::next_ent::
    end
end

--[[
function M.draw(ecs, dt)
end
]]


return M
