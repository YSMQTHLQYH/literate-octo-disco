local M = {}

---@class SPAWN.repeat_type
M.repeat_type = {
    REMOVE = 1, -- removes the entire entity at the end, for dedicated spawner entities
    ONCE = 2,   -- keeps entity around, just removes the spawner component
    LOOP = 3,   -- keeps spawning until something else removes it
}
---@class SPAWN.pos_offset
M.pos_offset = {
    RELATIVE = 1, -- position in spawn is added to spawner's position
    ABSOLUTE = 2, -- position in spawn is left as is (ei same as global position)
}

---@class SPAWN.state
M.state = {
    INITIAL_DELAY = 1,
    MAIN = 2,
    DONE = 3,
    LOOP_DELAY = 4,
}





local test_data = function(i, icount)
    return {
        pos = VEC2(i * 3, 0),
        rot = ROT.DOWN + i * REV * 2 / icount,
        vel = VEC2(i * 0.5 + 30, 0),
        lifespan = 4,
        hitbox = HITBOX.CIRC(nil, 1, 15),
        health = HEALTH(30),
    }
end
Test_cfg = {
    data = test_data,
    repeat_type = M.repeat_type.REMOVE,
    start_delay = 0.25,
    loop_delay = 5,
    --pos_offset = M.pos_offset.RELATIVE, -- implied by default
    imin = -15, --inclusive   -- implied to 0 by default
    imax = 15,  --inclusive
    iinc = 1,
    idelay = 0.08,
}

---@class               SPAWN.spawner
---@field data          function --entity declaration
---@field repeat_type   SPAWN.repeat_type
---@field state         SPAWN.state
---@field loop_delay    number
---@field time_left     number
---@field pos_offset    SPAWN.pos_offset
---@field i?            integer
---@field imin?         integer
---@field imax?         integer
---@field icount        integer --size of range [imin, imax]
---@field iinc?         integer
---@field idelay?       number

local create_component = function(_, cfg)
    local sp = {
        data = cfg.data,
        repeat_type = cfg.repeat_type or M.repeat_type.ONCE,
        state = M.state.INITIAL_DELAY,
        time_left = cfg.start_delay or 0,
        loop_delay = cfg.loop_delay or 0,
        pos_offset = cfg.pos_offset or M.pos_offset.RELATIVE,
    }
    if cfg.imax ~= nil then
        sp.i = cfg.imin or 0
        sp.imin = cfg.imin or 0
        sp.imax = cfg.imax
        sp.icount = sp.imax - sp.imin + 1
        sp.iinc = cfg.iinc or 1
        sp.idelay = cfg.idelay or 0.0
    end
    return sp
end

local function spawn(offset_x, offset_y, data, i, icount)
    local E = data(i, icount)
    E.pos.x = E.pos.x + offset_x
    E.pos.y = E.pos.y + offset_y

    State.ecs:create(E)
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
                local x = 0
                local y = 0
                if sp.pos_offset == M.pos_offset.RELATIVE then
                    x, y = e.pos:unpack()
                end
                if sp.i == nil then
                    spawn(x, y, sp.data)
                    print("Spawning the one thing")
                    sp.state = M.state.DONE
                    goto continue
                end
                spawn(x, y, sp.data, sp.i, sp.icount)
                print("Spawning i: " .. tostring(sp.i))
                t = t + sp.idelay
                sp.i = sp.i + sp.iinc
                if sp.i > sp.imax then
                    sp.i = sp.imin --loop, might be redundant most of the time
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
