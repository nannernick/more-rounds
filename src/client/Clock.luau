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

-- Modified Watch: the enemies' own time. It stands still while they are stopped and carries on where it was, so everything of theirs
-- lands exactly as much later as on the server.
local behind, stoppedUntil = 0, 0

function Clock.foe(): number
	return math.max(Clock.now(), stoppedUntil) - behind
end

-- Seconds until they move again.
function Clock.stopped(): number
	return math.max(0, stoppedUntil - Clock.now())
end

function Clock.stopFoes(time: number)
	local now = Clock.now()
	behind += math.max(0, now + time - math.max(now, stoppedUntil))
	stoppedUntil = math.max(stoppedUntil, now + time)
end

function Clock.freeFoes()
	local left = Clock.stopped()
	behind -= left
	stoppedUntil -= left
end

return Clock
