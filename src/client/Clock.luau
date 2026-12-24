-- Game time. It stops while the game is paused, so cooldowns, bullets and effects all freeze together.
local Clock = { paused = false }
local lost, stoppedAt = 0, 0

function Clock.now(): number
	return (if Clock.paused then stoppedAt else os.clock()) - lost
end

function Clock.pause(on: boolean)
	if on == Clock.paused then
		return
	end
	if on then
		stoppedAt = os.clock()
	else
		lost += os.clock() - stoppedAt
	end
	Clock.paused = on
end

return Clock
