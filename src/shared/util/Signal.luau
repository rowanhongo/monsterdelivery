--!strict
-- Signal
--
-- A tiny in-process event: one module fires, others listen, neither requires the other's
-- internals. Used between services on the same side (never across the network; that is
-- what shared/net is for).
--
--     local onHatched = Signal.new()
--     local disconnect = onHatched:connect(function(player, babyId) ... end)
--     onHatched:fire(player, babyId)
--
-- Listeners run synchronously in connection order, each in a pcall so one bad listener
-- cannot stop the rest. A listener that needs to yield must task.spawn itself.

local Signal = {}
Signal.__index = Signal

export type Signal = typeof(setmetatable(
	{} :: {
		listeners: { (...any) -> () },
	},
	Signal
))

function Signal.new(): Signal
	return setmetatable({ listeners = {} }, Signal)
end

-- Returns a disconnect function.
function Signal.connect(self: Signal, listener: (...any) -> ()): () -> ()
	table.insert(self.listeners, listener)
	return function()
		local index = table.find(self.listeners, listener)
		if index then
			table.remove(self.listeners, index)
		end
	end
end

function Signal.fire(self: Signal, ...: any)
	-- Iterate a copy, so a listener that disconnects itself does not skip its neighbour.
	for _, listener in table.clone(self.listeners) do
		local ok, err = pcall(listener, ...)
		if not ok then
			warn(`[Signal] listener errored: {err}`)
		end
	end
end

function Signal.destroy(self: Signal)
	table.clear(self.listeners)
end

return Signal
