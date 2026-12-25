# New Year Fireworks

[![CI](https://github.com/r1nwastaken/Day-02-New-Year-Fireworks/actions/workflows/ci.yml/badge.svg)](https://github.com/r1nwastaken/Day-02-New-Year-Fireworks/actions/workflows/ci.yml)

A showcase of realistic fireworks in Roblox, day 2 of my 30 days of Roblox projects.



https://github.com/user-attachments/assets/9c2e1c28-9a62-4661-8470-90445815c2b2



**See it in Roblox:** https://www.roblox.com/games/138503332952233/Day-02-New-Year-Fireworks-Showcase

## Some cool details

- **Light on the city.** that's it! firework goes brrr and lights the city!(everything in area)
- **Sound takes time to arrive.** just like in real life!
- **Pictures in the sky.** like hearts, numbers and avatar are small drawings, turned into star positions by a script
- **My own avatar as a firework!** technically, i can draw anyone's avatar 🤔

## Under the hood

- **Four threads.** Parallel Luau actors share the stars between them.
- **36 bytes per star.** All stars live in buffers, and their parts are reused, so none are created during the show.
- **Exact physics.** Drag and gravity are solved with a formula, so a star flies the same way at any frame rate.
- **One seed, one sky.** The server sends only a few numbers per shell. Every player's device works out the same burst from them.
- **Tested.** 163 tests run on a Roblox server for every pull request.

Made with Luau, Rojo, Lune, Blink, React, Jest and ❤️.

## About this repo

This is the code behind the showcase. The map is only in the published place, so a build from here won't run on its own.
