# New Year Fireworks

[![CI](https://github.com/r1nwastaken/Day-02-New-Year-Fireworks/actions/workflows/ci.yml/badge.svg)](https://github.com/r1nwastaken/Day-02-New-Year-Fireworks/actions/workflows/ci.yml)

A showcase of realistic fireworks in Roblox: midnight on a city waterfront, up to 4,096 stars in the sky, and a 41-second finale that ends with "2027".

Day 2 of my 30 days of Roblox projects.

TODO clip or screenshot

**See it in Roblox:** TODO link

## The show

It counts down 3, 2, 1 in fireworks, draws the head of my avatar, and builds up from quiet single shells to 11 launches in 7 seconds. Then the sky clears for the whole avatar, a heart, and "2027" between two stars.

## The details

- **Real colors.** The palette follows the metals in real fireworks: strontium red, barium green, sodium gold, copper blue and magnesium white.
- **Light on the city.** Every burst tints the houses in its own color for half a second.
- **Sound takes time to arrive.** Each boom comes after its flash, at the speed of sound. Far bursts sound duller, and all of them echo.
- **Different shells.** Willows hang in the air with long gold trails, crossettes split into four, and Saturn has a ring.
- **Pictures in the sky.** The hearts, numbers and avatar are small drawings, turned into star positions by a script. The avatar keeps its own colors.

## Under the hood

- **Four threads.** Parallel Luau actors share the stars between them.
- **36 bytes per star.** All stars live in buffers, and their parts are reused, so none are created during the show.
- **Exact physics.** Drag and gravity are solved with a formula, so a star flies the same way at any frame rate.
- **One seed, one sky.** The server sends only a few numbers per shell. Every player's device works out the same burst from them.
- **Tested.** 163 tests run on a Roblox server for every pull request.

Made with Luau, Rojo, Lune, Blink, React and Jest.

## About this repo

This is the code behind the showcase. The map is only in the published place, so a build from here won't run on its own.

The textures in `assets_raw` are CC0, from [Poly Haven](https://polyhaven.com) and [ambientCG](https://ambientcg.com), and the ambience recordings are CC0, from [Freesound](https://freesound.org).
