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
---@field loop_delay    number
---@field time_left     number



local test_data = function(i)
    return {
        pos = VEC2(10, 10),
        rot = i * math.pi / 10,
        vel = VEC2(i * 10, 10),
        hitbox = HITBOX.CIRC(nil, 1, 5 + i),
        health = HEALTH(30 * i),
    }
end
Test_cfg = {
    imin = 0, --inclusive
    imax = 5, --inclusive
    iinc = 1,
    idelay = 1.0,
    repeat_type = M.repeat_type.REMOVE,
    start_delay = 1,
    loop_delay = 1,
    data = test_data,
}

local create_component = function(_, cfg)
    local sp = {
        repeat_type = cfg.repeat_type or M.repeat_type.ONCE,
        state = M.state.INITIAL_DELAY,
        time_left = cfg.start_delay or 0,
        loop_delay = cfg.loop_delay or 0,
        data = cfg.data,
    }
    if cfg.imax ~= nil then
        sp.i = cfg.imin or 0
        sp.imax = cfg.imax
        sp.iinc = cfg.iinc or 1
        sp.idelay = cfg.idelay or 0.0
    end
    return sp
end

local function spawn(data, i)
    State.ecs:create(data(i))
end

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
                if sp.i == nil then
                    spawn(sp.data)
                    print("Spawning the one thing")
                    sp.state = M.state.DONE
                    goto continue
                end
                spawn(sp.data, sp.i)
                print("Spawning i: " .. tostring(sp.i))
                t = t + sp.idelay
                sp.i = sp.i + sp.iinc
                if sp.i > sp.imax then
                    sp.state = M.state.DONE
                    print("done")
                end
            elseif sp.state == M.state.DONE then
                -- done, repeat or get rid of spawner
                if sp.repeat_type == M.repeat_type.REMOVE then
                    e.queued_for_remove = true
                    break
                elseif sp.repeat_type == M.repeat_type.ONCE then
                    e.spawner = nil
                    break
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
            ::continue::
        end


        sp.time_left = t


        ::next_ent::
    end
end

--[[
function M.draw(ecs, dt)
end
]]



setmetatable(M, { __call = create_component })


return M
