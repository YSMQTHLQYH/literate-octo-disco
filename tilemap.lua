local M = {}


M.test_tilemap_data = {
    { 1,  2,  3,  4,  5,  5, 5, 6,  8,  7, 9 },
    { 1,  2,  3,  4,  5,  5, 5, 6,  7,  8, 9 },
    { 31, 32, 33, 34, 35, 0, 0, 30, 31, 31 },
    { 31, 32, 33, 34, 35, 0, 0, 30, 31, 31 },
}

---@class TILEMAP.layer
---@field data              table --2D array of indexes
---@field z                 integer
---@field collision_layer?  integer
---@field collision_mask?   integer
---@field tile_width        integer  -- in multiples of usagi.SPRITE_SIZE
---@field tile_height       integer  -- in multiples of usagi.SPRITE_SIZE
---@field loaded_area?      table   -- x1, x2, y1, y2  --nil for just load the entiregmap
---@field tiles             table   -- sparse 2D "array" of entity ids
---@field map_width         integer -- number of tiles
---@field map_height        integer -- number of tiles
---@field last_loaded_area  table


-- create tilemap_layer component
function M.LAYER(data, z, collision_layer, collision_mask, tile_width, tile_height, loaded_area)
    return {
        data = data,
        z = z,
        collision_layer = collision_layer,
        collision_mask = collision_mask,
        tile_width = tile_width or 1,
        tile_height = tile_height or 1,
        tiles = nil,
        loaded_area = loaded_area or nil,
        last_loaded_area = nil,
    }
end

--returns width, height
local function layer_size(data)
    local max = 0
    for _, row in ipairs(data) do
        if #row > max then max = #row end
    end
    return max, #data
end

local function create_tile_entities(tilemap_entity, ecs, x1, x2, y1, y2)
    local tl = tilemap_entity.tilemap_layer
    tl.tiles = {}
    local tw = tl.tile_width * usagi.SPRITE_SIZE
    local th = tl.tile_height * usagi.SPRITE_SIZE
    local offset = VEC2(-tw / 2, -th / 2)
    local startx = math.max(x1 or 1, 1)
    local starty = math.max(y1 or 1, 1)
    local endx = x2 or tl.map_width
    local endy = math.min(y2 or tl.map_height, #tl.data)
    for y = starty, endy do
        if tl.tiles[y] == nil then tl.tiles[y] = {} end
        local ex = math.min(endx, #tl.data[y])
        for x = startx, ex do
            if tl.tiles[y][x] ~= nil then goto continue end -- already loaded
            local tile = tl.data[y][x]
            if tile == nil or tile == 0 then goto continue end
            local ent = ecs:create {
                pos = VEC2((x - 1) * tw, (y - 1) * th),
                parent_id = tilemap_entity.id,
                hitbox = HITBOX.AABB(tl.collision_layer, tl.collision_mask, tw, th, offset),
                draw_cmd = { z = tl.z, t = GFX.cmd_type.SPR, index = tile },
            }
            tl.tiles[y][x] = ent.id
            ::continue::
        end
    end
end

-- this function is also awful
local function check_loaded_area(tilemap_entity, ecs)
    local tl = tilemap_entity.tilemap_layer
    if tl.loaded_area == nil then
        tl.loaded_area = { x1 = 1, x2 = tl.map_width, y1 = 1, y2 = tl.map_height }
    end
    if tl.loaded_area.x1 >= tl.loaded_area.x2 then tl.loaded_area.x1, tl.loaded_area.x2 = 1, tl.map_width end
    if tl.loaded_area.y1 >= tl.loaded_area.y2 then tl.loaded_area.y1, tl.loaded_area.y2 = 1, tl.map_height end
    if tl.tiles == nil or tl.last_loaded_area == nil then
        create_tile_entities(tilemap_entity, ecs)
        tl.last_loaded_area = table.copy(tl.loaded_area) -- stoopid lua
        return
    end
    --if tl.last_loaded_area == tl.loaded_area then return end  -- xtra stoopid lua
    if tl.last_loaded_area.x1 ~= tl.loaded_area.x1 then goto actually_do_the_thing_the_tables_are_not_equal_dammit_lua end
    if tl.last_loaded_area.x2 ~= tl.loaded_area.x2 then goto actually_do_the_thing_the_tables_are_not_equal_dammit_lua end
    if tl.last_loaded_area.y1 ~= tl.loaded_area.y1 then goto actually_do_the_thing_the_tables_are_not_equal_dammit_lua end
    if tl.last_loaded_area.y2 ~= tl.loaded_area.y2 then goto actually_do_the_thing_the_tables_are_not_equal_dammit_lua end
    if true then return end -- lmao intellisense complains if I just put return alone ...
    ::actually_do_the_thing_the_tables_are_not_equal_dammit_lua::

    if tl.loaded_area.x1 < 1 then tl.loaded_area.x1 = 1 end
    if tl.loaded_area.y1 < 1 then tl.loaded_area.y1 = 1 end
    if tl.loaded_area.x2 > tl.map_width then tl.loaded_area.x2 = tl.map_width end
    if tl.loaded_area.y2 > tl.map_height then tl.loaded_area.y2 = tl.map_height end
    local x1, x2, y1, y2
    --****  unload  ****
    print("unload")
    -- inefficient af but idc
    -- the thing from the comment above didn't work, we just nuking everything now
    for _, row in pairs(tl.tiles) do
        for _, id in pairs(row) do
            ecs:remove_id(id)
        end
    end
    tl.tiles = {}
    create_tile_entities(tilemap_entity, ecs, tl.loaded_area.x1, tl.loaded_area.x2, tl.loaded_area.y1, tl.loaded_area.y2)
    --[[ this part actually worked, keeping it commented just in case
        --****  load  ****
        -- horizontally
        y1, y2 = tl.last_loaded_area.y1, tl.last_loaded_area.y2
        --left
        if not (tl.loaded_area.x1 < tl.last_loaded_area.x1) then goto right end
        x1, x2 = tl.loaded_area.x1, tl.last_loaded_area.x1
        create_tile_entities(tilemap_entity, ecs, x1, x2, y1, y2)
        ::right::
        if not (tl.loaded_area.x2 > tl.last_loaded_area.x2) then goto vertically end
        x1, x2 = tl.last_loaded_area.x2, tl.loaded_area.x2
        create_tile_entities(tilemap_entity, ecs, x1, x2, y1, y2)
        -- vertically
        ::vertically::
        x1, x2 = tl.loaded_area.x1, tl.loaded_area.x2
        --top
        if not (tl.loaded_area.y1 < tl.last_loaded_area.y1) then goto bottom end
        y1, y2 = tl.loaded_area.y1, tl.last_loaded_area.y1
        create_tile_entities(tilemap_entity, ecs, x1, x2, y1, y2)
        ::bottom::
        if not (tl.loaded_area.y2 > tl.last_loaded_area.y2) then goto loaded end
        y1, y2 = tl.last_loaded_area.y2, tl.loaded_area.y2
        create_tile_entities(tilemap_entity, ecs, x1, x2, y1, y2)
        ::loaded::
    ]]

    tl.last_loaded_area = table.copy(tl.loaded_area) -- stoopid lua
end


function M.update_layer(ecs, dt)
    for _, e in ipairs(ecs.ent) do
        if e.tilemap_layer == nil then goto next_ent end

        local tl = e.tilemap_layer
        tl.map_width, tl.map_height = layer_size(tl.data)
        check_loaded_area(e, ecs)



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

function M.draw_layer(ecs, dt)
    if not Debug.show_tilemap_layer_load_area then return end
    for _, e in ipairs(ecs.ent) do
        if e.tilemap_layer == nil then goto next_ent end
        local tl = e.tilemap_layer
        local area = tl.loaded_area
        State.camera:queue_draw {
            x = e.gpos.x,
            y = e.gpos.y,
            tx = (area.x1 - 1) * tl.tile_width,
            ty = (area.y1 - 1) * tl.tile_height,
            tw = (area.x2 - area.x1 + 1) * tl.tile_width,
            th = (area.y2 - area.y1 + 1) * tl.tile_height,
            z = tl.z - 1,
            t = GFX.cmd_type.RECT,
            color = gfx.COLOR_WHITE,
        }
        ::next_ent::
    end
end

return M
