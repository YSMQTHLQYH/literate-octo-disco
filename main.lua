function _config()
	---@type Usagi.Config
	return { name = "Game", game_id = "com.usagiengine.YOURGAMENAME" }
end

--idk where to put this, lua not having this built in is dumb
function table.copy(t)
	local u = {}
	for k, v in pairs(t) do u[k] = v end
	return setmetatable(u, getmetatable(t))
end

VEC2 = require("vector") --vector2 (hump.vector)
--MAF = require("maf") --vector3 (MAF) not actually using it here but I'll keep this line as a reminder if I need it later
ECS = require("ecs")


local debug_sel_ent = 1
function Debug_update()
	local entitiy_count = #State.ecs.ent
	if input.pressed(input.LEFT) then debug_sel_ent = debug_sel_ent - 1 end
	if input.pressed(input.RIGHT) then debug_sel_ent = debug_sel_ent + 1 end
	if debug_sel_ent > 0 then debug_sel_ent = util.clamp(debug_sel_ent, 0, entitiy_count) else debug_sel_ent = 0 end

	if input.pressed(input.BTN1) then
		--M.create_entity { ecs = ecs, pos = { 0, 1 } }
		State.ecs:create { pos = VEC2.new(10, 20), vel = VEC2.new(math.random() - 0.5, math.random() - 0.5), hp = 10 }
	end
	if input.pressed(input.BTN2) and #State.ecs.ent > 0 then
		--M.remove_entity(ecs, ecs.ent[1])
		--State.ecs:remove(State.ecs.ent[1])
		State.ecs:remove_idx(1)
	end
	if input.pressed(input.BTN3) and #State.ecs.ent > 0 and debug_sel_ent > 0 then
		State.ecs:remove_idx(debug_sel_ent)
	end
	if input.key_pressed(input.KEY_DELETE) then
		State.ecs.ent = {}
	end

	for i, v in ipairs(State.ecs.ent) do
		v.pos = v.pos + v.vel / 60
	end
end

function Debug_draw()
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
	end
	gfx.text(s, 20, 30, gfx.COLOR_WHITE)
end

function _init()
	-- Live reload preserves globals across saved edits but resets locals.
	-- Stash mutable game state in a capitalized global like `State` so it
	-- survives reloads; F5 calls _init again to reset.
	State = {
		ecs = ECS.create_ecs()
	}
	if usagi.IS_DEV then
		table.insert(State.ecs.update, { _table = nil, func = "Debug_update" })
		table.insert(State.ecs.draw, { _table = nil, func = "Debug_draw" })
	end
end

function _update(dt)
	ECS.update(State.ecs, dt)
end

function _draw(dt)
	gfx.clear(gfx.COLOR_BLACK)
	gfx.text("Hello, Usagi!", 10, 10, gfx.COLOR_WHITE)
	ECS.draw(State.ecs, dt)
end
