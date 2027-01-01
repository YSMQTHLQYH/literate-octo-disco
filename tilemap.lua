local M = {}


M.test_tilemap_data = {
    { 1,  2,  3,  4,  5, 5, 5, 6 },
    { 1,  2,  3,  4,  5, 5, 5, 6 },
    { 31, 32, 33, 34, 35 },
}

---@class TILEMAP.layer
---@field data              table --2D array of indexes
---@field collision_layer?  integer
---@field collision_mask?   integer
---@field tile_width        integer  -- in multiples of usagi.SPRITE_SIZE
---@field tile_height       integer  -- in multiples of usagi.SPRITE_SIZE
---@field tiles             table   -- sparse 2D "array" of entity ids


-- create tilemap_layer component
function M.LAYER(data, collision_layer, collision_mask, tile_width, tile_height)
    return {
        data = data,
        collision_layer = collision_layer,
        collision_mask = collision_mask,
        tile_width = tile_width or 1,
        tile_height = tile_height or 1,
        tiles = nil,
    }
end

local function create_tile_entities(tilemap_entity, ecs)
    local tl = tilemap_entity.tilemap_layer
    tl.tiles = {}
    local tw = tl.tile_width * usagi.SPRITE_SIZE
    local th = tl.tile_height * usagi.SPRITE_SIZE
    local offset = VEC2(-tw / 2, -th / 2)
    for y, row in ipairs(tl.data) do
        tl.tiles[y] = {}
        for x = 1, #row do
            local tile = tl.data[y][x]
            if tile == nil or tile == 0 then goto continue end
            local ent = ecs:create {
                pos = VEC2((x - 1) * tw, (y - 1) * th),
                parent_id = tilemap_entity.id,
                hitbox = HITBOX.AABB(tl.collision_layer, tl.collision_mask, tw, th, offset),
                draw_cmd = { z = 10, t = GFX.cmd_type.SPR, index = tile, alpha = 1 },
            }
            tl.tiles[y][x] = ent.id
            print(x, y, ent.id, ent.parent_id)
            ::continue::
        end
    end
end


function M.update_layer(ecs, dt)
    for _, e in ipairs(ecs.ent) do
        if e.tilemap_layer == nil then goto next_ent end

        local tl = e.tilemap_layer
        if tl.tiles == nil then
            create_tile_entities(e, ecs)
        end

        if input.key_pressed(input.KEY_1) then print(usagi.dump(ecs.id)) end
        if usagi.IS_DEV and input.key_pressed(input.KEY_R) and not input.key_held(input.KEY_LCTRL) then
            for _, row in pairs(tl.tiles) do
                for _, id in pairs(row) do
                    ecs:remove_id(id)
                end
            end
            tl.tiles = {}
            create_tile_entities(e, ecs)
        end


        ::next_ent::
    end
end

--[[
function M.draw_layer(ecs, dt)
    for _, e in ipairs(ecs.ent) do

    end
end
]]

return M
