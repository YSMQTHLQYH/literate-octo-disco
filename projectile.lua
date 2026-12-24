local M = {}

---@class PROJECTILE.projectile
---@field pierce?           integer    --nil for infinite
---@field max_targets?      integer     --number of hits in a single tick, nil for same as pierce (allows for infinite pierce but only one hit at a time)
---@field hit_count         integer
---@field currently_hitting table       --to not hit the same target every tick, contains ids

-- pass nil on pierce to default to just 1 pierce
-- negative for infinite
local create_component = function(_, pierce, max_targets)
    local proj = {
        pierce = pierce or 1,
        max_targets = max_targets,
        hit_count = 0,
        currently_hitting = {},
    }
    print(proj.pierce, proj.max_targets)
    if proj.pierce < 0 then proj.pierce = nil end
    return proj
end


-- I do not like this function
function M.update(ecs, dt)
    for _, proj in ipairs(ecs.ent) do
        if proj.projectile == nil then goto next_ent end
        assert(proj.gpos ~= nil and proj.hitbox ~= nil)

        local cont = false
        if (proj.damage and proj.damage.continuous == true) then cont = true end
        local inf = proj.projectile.pierce == nil
        local mt = proj.projectile.max_targets or math.maxinteger
        local hits_left
        if inf == true then
            hits_left = mt
        else
            hits_left = math.min(proj.projectile.pierce - proj.projectile.hit_count, mt)
        end

        local hit_list = {}
        local hold_alive = false

        for __, tar in ipairs(proj.hitbox.collisions) do
            if hits_left <= 0 and cont == false then break end
            local tar_e = ecs.ent[tar]
            if tar_e.health == nil then goto next_tar end

            local target_id = tar_e.id
            table.insert(hit_list, target_id)

            for i, v in ipairs(proj.projectile.currently_hitting) do
                if v == target_id then
                    -- we already hit this thing
                    if cont == true then
                        goto ignore_repeated_hit
                    else
                        goto next_tar
                    end
                end
            end
            if hits_left <= 0 and cont == true then
                table.remove(hit_list)
                goto next_tar
            end
            --hit
            proj.projectile.hit_count = proj.projectile.hit_count + 1
            ::ignore_repeated_hit::
            hits_left = hits_left - 1

            --ok we actually do hit this thing

            local dmg = DAMAGE.calculate(tar_e, proj, dt)
            tar_e.health.hp = tar_e.health.hp - dmg

            if cont == true then hold_alive = true end
            ::next_tar::
        end
        print(#hit_list, hits_left, hold_alive)
        if inf == false then
            if proj.projectile.hit_count >= proj.projectile.pierce then
                if hold_alive == false then
                    proj.queued_for_remove = true
                    goto next_ent
                end
            end
        end
        -- hit list for next tick
        proj.projectile.currently_hitting = hit_list

        ::next_ent::
    end
end

--[[
function M.draw(ecs, dt)
end
]]


setmetatable(M, { __call = create_component })


return M
