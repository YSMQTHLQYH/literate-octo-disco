local M = {}

-- done like this to not have global state, mostly so live reloading actually works
-- needs functions to have several arguments though, not like I'm not used to this due to comming from C anyways
function M.create_ecs()
	E = {}
	E.ent = {}              -- the actual entities
	E.update = {}           -- list of functions to call in _update
	E.draw = {}             -- list of functions to call in _draw
	E.create = M.create_entity -- only works with live reloading by reasigning this every frame...
	E.remove = M.remove_entity -- redundant as it doesn't need a reference to the ecs but for consistency
	E.remove_idx = function(self, idx) self:remove(self.ent[idx]) end
	return E
end

-- creates new entity, arg is a table of each component
-- makes a (shallow) copy of each component because lua is dumb and has no pass by value (otherwise entities would share the same component instance...)
function M.create_entity(self, arg)
	local ent = {}
	for k, v in pairs(arg) do
		if type(v) == "table" then
			ent[k] = table.copy(v)
		else
			ent[k] = v
		end
	end
	table.insert(self.ent, ent)
end

-- doesn't actually need a reference to the ecs but here becasue of consistency
-- entity is the actual table, marks it for removal at the end of _update()
function M.remove_entity(self, entity)
	entity.queued_for_remove = true
end

--we don't care about order in array so we are doing a swapabck delete
--means we can't delete while iterating though
local function remove(ecs, index)
	ecs.ent[index] = ecs.ent[#ecs.ent]
	table.remove(ecs.ent)
end


--[[
example of jank setup so live reloading works without needing to make everything a global function
function F1()
	gfx.text("function 1", 100, 30, gfx.COLOR_WHITE)
end
function M.F2()
	gfx.text("function 2", 100, 60, gfx.COLOR_WHITE)
end
function M.update(ecs, dt)
	if input.pressed(input.BTN1) then
		table.insert(ecs.draw, { _table = nil, func = "F1" })
		table.insert(ecs.draw, { _table = "ECS", func = "F2" })
	end
end
]]

function M.update(ecs, dt)
	for i, f in pairs(ecs.update) do
		local _table = _G[f._table] or _G
		local func = f.func
		if func and type(_table[func]) == "function" then
			_table[func](ecs, dt)
		else
			error("update function not found " .. (f._table or "_G") .. "." .. func)
		end
	end

	-- removal is separate from other systems to guarantee it happens last
	local remove_array = {}
	for i, ent in pairs(ecs.ent) do
		if ent.queued_for_remove == true then
			table.insert(remove_array, i)
		end
	end
	-- remove entities in reverse order to avoid index issues
	for i = #remove_array, 1, -1 do
		remove(ecs, remove_array[i])
	end

	-- I give up, live reload kinda hack
	if usagi.IS_DEV then
		ecs.create = M.create_entity
		ecs.remove = M.remove_entity
	end
end

--usagi requires draw as a separate funcition
function M.draw(ecs, dt)
	for i, f in pairs(ecs.draw) do
		local _table = _G[f._table] or _G
		local func = f.func
		if func and type(_table[func]) == "function" then
			_table[func](ecs, dt)
		else
			error("draw function not found " .. (f._table or "_G") .. "." .. func)
		end
	end
end

return M
