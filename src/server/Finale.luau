--!strict
-- The 41-second finale as data: 3, 2, 1 and the head of the author's avatar, then quiet singles, overlapping pairs, a
-- pause, 11 shells in 7 seconds, and at the end the whole avatar, a heart and "2027" between two stars.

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

	{ time = 9.4, shellId = "ring", position = 0 },
	{ time = 11.6, shellId = "heart", position = 0 },

	{ time = 13.8, shellId = "willow", position = -35 },
	{ time = 14.2, shellId = "willow", position = 35 },
	{ time = 15.2, shellId = "peony", position = -30 },
	{ time = 15.6, shellId = "crossette", position = 30 },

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

	-- One at a time again: each bursts when everything before it has burned out.
	{ time = 28.8, shellId = "r1nwastaken", position = 0 },
	{ time = 31.4, shellId = "heart", position = 0 },
	{ time = 35.2, shellId = "2027", position = 0 },
	-- Just far enough out not to cover the number.
	{ time = 35.2, shellId = "star", position = -175 },
	{ time = 35.2, shellId = "star", position = 175 },
} :: { Shell }

return Finale
