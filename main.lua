function _config()
	---@type Usagi.Config
	return {
		name = "Game",
		game_id = "com.usagiengine.YOURGAMENAME",
		game_width = 320,
		game_height = 240,
		pixel_perfect = true,
		sprite_size = 8,
	}
end

-- why is there not a built in function for these?
SPRITE_SHEET_WIDTH = 352
SPRITE_SHEET_HEIGHT = 144
SPRITE_SHEET_TILE_COUNT_X = SPRITE_SHEET_WIDTH / usagi.SPRITE_SIZE
SPRITE_SHEET_TILE_COUNT_Y = SPRITE_SHEET_HEIGHT / usagi.SPRITE_SIZE

VEC2 = require("vector") --vector2 (hump.vector)
--MAF = require("maf") --vector3 (MAF) not actually using it here but I'll keep this line as a reminder if I need it later

UTIL = require("util")

ECS = require("ecs")
GFX = require("graphics")
POS = require("position")
COLLISION = require("collision")
TILEMAP = require("tilemap")
HEALTH = require("health")
DAMAGE = require("damage")
PROJECTILE = require("projectile")
LIFESPAN = require("lifespan")

SPAWN = require("spawner")


local debug_sel_ent = 1
function Debug_update(ecs, dt)
	local entitiy_count = #State.ecs.ent
	if input.key_pressed(input.KEY_V) then debug_sel_ent = debug_sel_ent - 1 end
	if input.key_pressed(input.KEY_B) then debug_sel_ent = debug_sel_ent + 1 end
	if debug_sel_ent > 0 then debug_sel_ent = util.clamp(debug_sel_ent, 0, entitiy_count) else debug_sel_ent = 0 end

	if input.pressed(input.BTN1) then
		--M.create_entity { ecs = ecs, pos = { 0, 1 } }
		local sp = State.ecs:create {
			pos = VEC2.new(math.random(-40, 40), math.random(-30, 30)),
			vel = VEC2.new(math.random() - 0.5, math.random() - 0.5) * 5,
			health = HEALTH(10),
			--spawner = SPAWN(Test_cfg)
			spawner = SPAWN(Test_cfg_3)
		}
		local rand = math.random(2)
		if rand == 1 then
			sp.hitbox = HITBOX.CIRC(1, 1, 20, VEC2(0, -8))
		elseif rand == 2 then
			sp.hitbox = HITBOX.AABB(1, 1, 50, 50, VEC2(0, -8))
			print(sp.hitbox.w, sp.hitbox.h, sp.hitbox.r)
		end
	end
	if input.pressed(input.BTN2) and #State.ecs.ent > 0 then
		--M.remove_entity(ecs, ecs.ent[1])
		--State.ecs:remove(State.ecs.ent[1])
		State.ecs:remove_index(1)
	end
	if input.pressed(input.BTN3) and #State.ecs.ent > 0 and debug_sel_ent > 0 then
		State.ecs:remove_index(debug_sel_ent)
	end


	if input.key_pressed(input.KEY_H) and debug_sel_ent > 0 then
		State.ecs.ent[debug_sel_ent].health.hp = State.ecs.ent[debug_sel_ent].health.hp - 1
	end
	if input.key_pressed(input.KEY_Q) and debug_sel_ent > 0 then
		State.ecs:create {
			pos = VEC2(10, 10),
			parent_id = State.ecs.ent[debug_sel_ent].id,
		}
	end
	if input.key_pressed(input.KEY_SPACE) then
		State.ecs:create {
			pos = VEC2(10, 10),
			damage = DAMAGE(2, false),
			projectile = PROJECTILE(-1, 1),
			hitbox = HITBOX.CIRC(nil, 1, 30),
		}
	end

	if input.key_pressed(input.KEY_U) then Debug.show_hitboxes = not Debug.show_hitboxes end

	if input.key_held(input.KEY_LSHIFT) then
		local camspeed = 100 * dt
		if input.held(input.UP) then State.camera.pos = State.camera.pos + VEC2(0, -camspeed) end
		if input.held(input.DOWN) then State.camera.pos = State.camera.pos + VEC2(0, camspeed) end
		if input.held(input.LEFT) then State.camera.pos = State.camera.pos + VEC2(-camspeed, 0) end
		if input.held(input.RIGHT) then State.camera.pos = State.camera.pos + VEC2(camspeed, 0) end
		if input.key_pressed(input.KEY_LCTRL) then State.camera.pos = VEC2(0, 0) end
	end

	if input.key_pressed(input.KEY_Y) then Debug.show_tilemap_layer_load_area = not Debug.show_tilemap_layer_load_area end
	if Debug.show_tilemap_layer_load_area then
		local ent
		for _, e in ipairs(ecs.ent) do
			if e.tilemap_layer ~= nil then
				ent = e
				break
			end
		end
		local tl = ent.tilemap_layer
		if input.key_held(input.KEY_LALT) then
			if input.pressed(input.UP) then tl.loaded_area.y2 = tl.loaded_area.y2 - 1 end
			if input.pressed(input.DOWN) then tl.loaded_area.y2 = tl.loaded_area.y2 + 1 end
			if input.pressed(input.LEFT) then tl.loaded_area.x2 = tl.loaded_area.x2 - 1 end
			if input.pressed(input.RIGHT) then tl.loaded_area.x2 = tl.loaded_area.x2 + 1 end
		else
			if input.pressed(input.UP) then tl.loaded_area.y1 = tl.loaded_area.y1 - 1 end
			if input.pressed(input.DOWN) then tl.loaded_area.y1 = tl.loaded_area.y1 + 1 end
			if input.pressed(input.LEFT) then tl.loaded_area.x1 = tl.loaded_area.x1 - 1 end
			if input.pressed(input.RIGHT) then tl.loaded_area.x1 = tl.loaded_area.x1 + 1 end
		end
	end
end

local function draw_align_test(align)
	local cmd = {
		t = GFX.cmd_type.RECT,
		x = 160,
		y = 120,
		w = 80,
		h = 60,
		r = 50,
		z = 1000,
		align = GFX.align.CENTER,
		color = gfx.COLOR_GREEN,
	}
	State.camera:queue_draw(cmd)
	cmd = {
		t = GFX.cmd_type.RECT,
		x = 160,
		y = 120,
		w = 80,
		h = 60,
		r = 50,
		z = 1001,
		fill = true,
		color = gfx.COLOR_YELLOW,
		alpha = 0.6,
		align = align,
	}
	State.camera:queue_draw(cmd)
	cmd = {
		t = GFX.cmd_type.CROSS,
		x = 160,
		y = 120,
		w = 80,
		h = 60,
		z = 1002,
		fill = true,
		color = gfx.COLOR_RED,
		align = align,
	}
	State.camera:queue_draw(cmd)

	gfx.text(tostring(align), 0, 200, gfx.COLOR_RED)
end


function Debug_draw(ecs, dt)
	if input.key_pressed(input.KEY_O) then
		if Debug.align_test == nil then Debug.align_test = 0 end
		Debug.align_test = Debug.align_test + 1
		if Debug.align_test > 9 then Debug.align_test = nil end
	end
	if Debug.align_test ~= nil then draw_align_test(Debug.align_test) end

	local x1, y1, x2, y2 = UTIL.rect_to_points_vars(0, 0, usagi.GAME_W, usagi.GAME_H)
	State.camera:line(x1 - 20, y1, x2 + 20, y1, gfx.COLOR_RED)
	State.camera:line(x1 - 20, y2, x2 + 20, y2, gfx.COLOR_RED)
	State.camera:line(x1, y1 - 20, x1, y2 + 20, gfx.COLOR_RED)
	State.camera:line(x2, y1 - 20, x2, y2 + 20, gfx.COLOR_RED)


	local s = string.format("Update Funcs %i, Draw Funcs %i", #State.ecs.update, #State.ecs.draw)
	gfx.text(s, 10, 20, gfx.COLOR_WHITE)
	local entitiy_count = #State.ecs.ent
	if debug_sel_ent > 0 then debug_sel_ent = util.clamp(debug_sel_ent, 0, entitiy_count) else debug_sel_ent = 0 end
	s = string.format("Entity count %i, selected idx ", entitiy_count)
	if debug_sel_ent > 0 then s = s .. debug_sel_ent else s = s .. "none" end
	if debug_sel_ent > 0 then
		local ent = State.ecs.ent[debug_sel_ent]
		local y = 30
		for k, v in pairs(ent) do
			y = y + 10
			local ss = string.format(tostring(k) .. ": ")
			if VEC2.isvector(v) then
				ss = ss .. string.format("x: %.4f y: %.4f", v.x, v.y)
			elseif type(v) == "table" then
				ss = ss .. "{ "
				for kk, vv in pairs(v) do ss = ss .. tostring(kk) .. ": " .. tostring(vv) .. " " end
				ss = ss .. " }"
			else
				ss = ss .. tostring(v)
			end
			gfx.text(ss, 20, y, gfx.COLOR_GREEN)
		end
		if ent.pos ~= nil then
			local ax, ay = State.camera:project_xy(ent.gpos.x, ent.gpos.y)
			gfx.circ_fill(ax, ay, 10, gfx.COLOR_WHITE, 0.4)
			local speed = 100 * dt
			if input.held(input.UP) then ent.pos.y = ent.pos.y - speed end
			if input.held(input.DOWN) then ent.pos.y = ent.pos.y + speed end
			if input.held(input.LEFT) then ent.pos.x = ent.pos.x - speed end
			if input.held(input.RIGHT) then ent.pos.x = ent.pos.x + speed end
		end
	end
	gfx.text(s, 20, 30, gfx.COLOR_WHITE)


	s = string.format("Camera: x %f y %f", State.camera.pos.x, State.camera.pos.y)
	gfx.text(s, 20, 220, gfx.COLOR_ORANGE)


	for i, v in ipairs(State.ecs.ent) do
		if v.gpos == nil or v.draw_cmd ~= nil then goto continue end
		local z = 10

		State.camera:queue_draw {
			x = v.gpos.x,
			y = v.gpos.y,
			z = z,
			t = GFX.cmd_type.CIRC,
			size = 5,
			color = gfx.COLOR_RED,
			alpha = 0.5,
		}
		::continue::
	end

	if Debug.show_sprite_sheet == nil then Debug.show_sprite_sheet = false end
	if input.key_pressed(input.KEY_I) then Debug.show_sprite_sheet = not Debug.show_sprite_sheet end
	if Debug.show_sprite_sheet == true then
		for j = 0, SPRITE_SHEET_TILE_COUNT_Y - 1 do
			for i = 1, SPRITE_SHEET_TILE_COUNT_X do
				State.camera:queue_draw {
					tx = i - 20 - 1,
					ty = j - 15,
					z = 10000,
					screen_coord = false,
					t = GFX.cmd_type.SPR,
					index = i + j * SPRITE_SHEET_TILE_COUNT_X,
					alpha = 12,
				}
			end
		end
	end
end

function _init()
	-- Live reload preserves globals across saved edits but resets locals.
	-- Stash mutable game state in a capitalized global like `State` so it
	-- survives reloads; F5 calls _init again to reset.
	State = {
		ecs = ECS.create_ecs(),
		camera = GFX.new_default_camera(),
	}
	State.ecs.update = {
		{ _table = "POS",        func = "update" },
		{ _table = "TILEMAP",    func = "update_layer" },
		{ _table = "COLLISION",  func = "update" },
		{ _table = "SPAWN",      func = "update" },
		{ _table = "PROJECTILE", func = "update" },
		{ _table = "HEALTH",     func = "update" },
		{ _table = "LIFESPAN",   func = "update" },
	}
	State.ecs.draw = {
		{ _table = "HEALTH",    func = "draw" },
		{ _table = "GFX",       func = "draw_component" }, -- generic simple draw
		--debug only
		{ _table = "COLLISION", func = "draw" },
		{ _table = "TILEMAP",   func = "draw_layer" },
	}
	if usagi.IS_DEV then
		table.insert(State.ecs.update, { _table = nil, func = "Debug_update" })
		table.insert(State.ecs.draw, { _table = nil, func = "Debug_draw" })
	end
	Debug = {
		selected_entity = 0,
		align_test = nil,
		show_sprite_sheet = false,
		show_hitboxes = false,
		show_tilemap_layer_load_area = true,
	}
	State.ecs:create {
		pos = VEC2(-usagi.GAME_W / 2, -usagi.GAME_H / 2),
		tilemap_layer = TILEMAP.LAYER(TILEMAP.test_tilemap_data, 10, 1, nil),
		health = HEALTH(1),
	}
end

function _update(dt)
	ECS.update(State.ecs, dt)
end

function _draw(dt)
	gfx.clear(gfx.COLOR_DARK_GRAY)
	gfx.text("Hello, Usagi!", 10, 10, gfx.COLOR_WHITE)
	ECS.draw(State.ecs, dt)
	GFX.camera_draw(State.camera)
end
