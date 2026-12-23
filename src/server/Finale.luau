--!strict
-- The 25-second finale as data: quiet singles, overlapping pairs, a pause, then 12 shells in 10 seconds up to "2027".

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
	{ time = 0, shellId = "ring", position = 0 },
	{ time = 2.2, shellId = "heart", position = 0 },

	{ time = 4.4, shellId = "willow", position = -35 },
	{ time = 4.8, shellId = "willow", position = 35 },
	{ time = 5.8, shellId = "peony", position = -30 },
	{ time = 6.2, shellId = "crossette", position = 30 },

	{ time = 9.2, shellId = "peony", position = -20 },
	{ time = 10, shellId = "ring", position = 25 },
	{ time = 10.8, shellId = "star", position = 0 },
	{ time = 11.6, shellId = "crossette", position = -35 },
	{ time = 12.3, shellId = "crossette", position = 35 },
	{ time = 13, shellId = "peony", position = 15 },
	{ time = 13.6, shellId = "ring", position = -30 },
	{ time = 14.2, shellId = "heart", position = 20 },
	{ time = 14.7, shellId = "willow", position = -35 },
	{ time = 15.2, shellId = "willow", position = 35 },
	{ time = 15.7, shellId = "peony", position = 0 },
	-- Alone, when the others have almost burned out, so that it reads well.
	{ time = 19.2, shellId = "2027", position = 0 },
} :: { Shell }

return Finale
