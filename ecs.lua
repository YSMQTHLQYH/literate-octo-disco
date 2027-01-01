local M = {}

-- done like this to not have global state, mostly so live reloading actually works
-- needs functions to have several arguments though, not like I'm not used to this due to comming from C anyways
function M.create_ecs()
	E = {
		ent = {},           -- the actual entities
		next_id = 1,
		id = {},            -- mapping from id to index in ent[]
		ent_id = function(self, id) return self.ent[self.id[id]] end,
		update = {},        -- list of functions to call in _update
		draw = {},          -- list of functions to call in _draw
		create = M.create_entity, -- only works with live reloading by reasigning this every frame...
		remove = M.remove_entity, -- redundant as it doesn't need a reference to the ecs but for consistency
		remove_index = function(self, index) self:remove(self.ent[index]) end,
		remove_id = function(self, id) self:remove(self.ent[self.id[id]]) end,
	}
	return E
end

-- creates new entity, arg is a table of each component
-- makes a (shallow) copy of each component because lua is dumb and has no pass by value (otherwise entities would share the same component instance...)
function M.create_entity(self, arg)
	local ent = {}
	local id = self.next_id
	ent.id = id
	for k, v in pairs(arg) do
		if type(v) == "table" then
			ent[k] = table.copy(v)
		else
			ent[k] = v
		end
	end
	table.insert(self.ent, ent)
	self.id[id] = #self.ent -- always inserted at the end
	self.next_id = id + 1
	ent.index = #self.ent
	if ent.gpos == nil and ent.pos ~= nil then ent.gpos = ent.pos end
	return ent
end

-- doesn't actually need a reference to the ecs but here becasue of consistency
-- entity is the actual table, marks it for removal at the end of _update()
function M.remove_entity(self, entity)
	entity.queued_for_remove = true
end

--we don't care about order in array so we are doing a swapabck delete
--means we can't delete while iterating though
local function remove(ecs, index)
	local rem_id = ecs.ent[index].id
	local rep_id = ecs.ent[#ecs.ent].id
	if ecs.id[rem_id] ~= index then error("remove was already invalid") end
	ecs.id[rem_id] = nil
	if index ~= #ecs.ent then ecs.id[rep_id] = index end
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

local function base_component_update(ecs, dt)
	--TODO: find another time we loop through the entire array to sneak this in as an optimization
	-- or just actually track this between update ticks
	for _, e in ipairs(ecs.ent) do
		if (e.child_count == nil or e.child_count <= 0) and e.remove_when_no_children == true then
			e.queued_for_remove = true
		end
		e.child_count = 0
	end

	for i, e in ipairs(ecs.ent) do
		e.index = i
		if e.parent_id ~= nil then
			--if ecs:ent_id(e.parent_id) == nil then error("invalid parent") end
			if ecs.id[e.parent_id] == nil then
				e.queued_for_remove = true
			else
				--print(usagi.dump(ecs.id), e.parent_id, usagi.dump(ecs:ent_id(e.parent_id)))
				ecs:ent_id(e.parent_id).child_count = ecs:ent_id(e.parent_id).child_count + 1
				--ecs.id[e.parent_id].child_count = ecs.id[e.parent_id].child_count + 1
			end
		end
		if e.gpos == nil and e.pos ~= nil then e.gpos = e.pos end
	end
end

function M.update(ecs, dt)
	base_component_update(ecs, dt)
	for i, f in pairs(ecs.update) do
		local _table = _G[f._table] or _G
		local func = f.func
		if func and type(_table[func]) == "function" then
			_table[func](ecs, dt)
		else
			error("update function not found " .. (f._table or "_G") .. "." .. func)
		end
	end

	if usagi.IS_DEV then
		--sanity check
		for i, e in ipairs(State.ecs.ent) do
			if i ~= e.index then error("wrong index" .. i .. " " .. e.index) end
		end
	end


	-- removal is separate from other systems to guarantee it happens last
	local remove_array = {}
	for i, ent in ipairs(ecs.ent) do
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
