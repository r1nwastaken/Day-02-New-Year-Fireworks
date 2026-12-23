--!strict
-- The 34-second finale as data: 3, 2, 1 and the author's avatar, then quiet singles, overlapping pairs, a pause, and
-- 12 shells in 10 seconds up to "2027".

export type Shell = {
	-- Show seconds from the start to the launch. The burst comes 2 to 2.6 s later.
	time: number,
	shellId: string,
	-- Where it bursts: studs to the player's right of the barge's middle. A random place if missing.
	position: number?,
}

local Finale = {}

-- Seconds that the numbers count down before the first launch.
Finale.COUNTDOWN = 5

Finale.SHELLS = {
	-- One at a time in the middle: each burns out before the next one bursts.
	{ time = 0, shellId = "3", position = 0 },
	{ time = 2.4, shellId = "2", position = 0 },
	{ time = 4.8, shellId = "1", position = 0 },
	{ time = 7.2, shellId = "r1nwastaken_2", position = 0 },

	{ time = 9, shellId = "ring", position = 0 },
	{ time = 11.2, shellId = "heart", position = 0 },

	{ time = 13.4, shellId = "willow", position = -35 },
	{ time = 13.8, shellId = "willow", position = 35 },
	{ time = 14.8, shellId = "peony", position = -30 },
	{ time = 15.2, shellId = "crossette", position = 30 },

	{ time = 18.2, shellId = "peony", position = -20 },
	{ time = 19, shellId = "ring", position = 25 },
	{ time = 19.8, shellId = "star", position = 0 },
	{ time = 20.6, shellId = "crossette", position = -35 },
	{ time = 21.3, shellId = "crossette", position = 35 },
	{ time = 22, shellId = "peony", position = 15 },
	{ time = 22.6, shellId = "ring", position = -30 },
	{ time = 23.2, shellId = "heart", position = 20 },
	{ time = 23.7, shellId = "willow", position = -35 },
	{ time = 24.2, shellId = "willow", position = 35 },
	{ time = 24.7, shellId = "peony", position = 0 },
	-- Alone, when the others have almost burned out, so that it reads well.
	{ time = 28.2, shellId = "2027", position = 0 },
} :: { Shell }

return Finale
