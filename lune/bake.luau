--!strict
-- Turns the lit pixels of assets_raw/patterns into star positions in src/shared/patterns/Baked.luau.
-- A .pgm gives only positions and is thinned out. In a .ppm every lit pixel is a star of the pixel's color.
local fs = require("@lune/fs")

local SOURCE = "assets_raw/patterns"
local OUTPUT = "src/shared/patterns/Baked.luau"

local GRID = 3
local MAX_POINTS = 600
-- In a .ppm.
local MAX_COLOR_POINTS = 1200
local SEED = 2027
-- The points are stored as int16: SCALE stands for 1.
local SCALE = 32767
local BYTES_PER_LINE = 24

type Image = {
	width: number,
	height: number,
	isLit: (x: number, y: number) -> boolean,
	-- Red, green and blue as three bytes. Only in a .ppm.
	color: ((x: number, y: number) -> string)?,
}
type Point = { x: number, y: number }

local function readImage(path: string): Image
	local file = fs.readFile(path)
	local kind, width, height, white, start = file:match("^P([56])%s+(%d+)%s+(%d+)%s+(%d+)%s()")
	assert(kind and width and height and white and start, `{path} is not a binary PGM or PPM without comments`)

	local columns, rows, threshold =
		tonumber(width) :: number, tonumber(height) :: number, tonumber(white) :: number / 2
	local first = tonumber(start) :: number
	local channels = if kind == "6" then 3 else 1
	assert(
		threshold < 128 and #file == first - 1 + columns * rows * channels,
		`{path} is not 8-bit or has the wrong size`
	)

	local function pixel(x: number, y: number): string
		local at = first + (y * columns + x) * channels
		return file:sub(at, at + channels - 1)
	end
	return {
		width = columns,
		height = rows,
		isLit = function(x, y)
			return math.max(pixel(x, y):byte(1, -1)) > threshold
		end,
		color = if channels == 3 then pixel else nil,
	}
end

--- Keeps one random lit pixel per grid cell, so the stars are spread evenly but don't line up.
local function thin(image: Image, grid: number): { Point }
	math.randomseed(SEED)
	local points = {}
	for top = 0, image.height - 1, grid do
		for left = 0, image.width - 1, grid do
			local cell = {}
			for y = top, math.min(top + grid, image.height) - 1 do
				for x = left, math.min(left + grid, image.width) - 1 do
					if image.isLit(x, y) then
						table.insert(cell, { x = x, y = y })
					end
				end
			end
			if #cell > 0 then
				table.insert(points, cell[math.random(#cell)])
			end
		end
	end
	return points
end

--- Centers the drawing and fits its longer side into [-1, 1], with y pointing up.
local function normalize(image: Image, points: { Point }): { Point }
	local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
	for y = 0, image.height - 1 do
		for x = 0, image.width - 1 do
			if image.isLit(x, y) then
				minX, maxX = math.min(minX, x), math.max(maxX, x)
				minY, maxY = math.min(minY, y), math.max(maxY, y)
			end
		end
	end

	local centerX, centerY = (minX + maxX) / 2, (minY + maxY) / 2
	local halfSize = math.max(maxX - minX, maxY - minY) / 2
	local normalized = {}
	for _, point in points do
		table.insert(normalized, { x = (point.x - centerX) / halfSize, y = (centerY - point.y) / halfSize })
	end
	return normalized
end

local function packPoints(points: { Point }): buffer
	local packed = buffer.create(#points * 4)
	for index, point in points do
		buffer.writei16(packed, (index - 1) * 4, math.round(point.x * SCALE))
		buffer.writei16(packed, (index - 1) * 4 + 2, math.round(point.y * SCALE))
	end
	return packed
end

--- The entry of one image in a table of Baked.luau.
local function toEntry(name: string, packed: buffer): string
	local lines = {}
	for offset = 0, buffer.len(packed) - 1, BYTES_PER_LINE do
		local line = {}
		for byte = offset, math.min(offset + BYTES_PER_LINE, buffer.len(packed)) - 1 do
			table.insert(line, string.format("\\x%02x", buffer.readu8(packed, byte)))
		end
		table.insert(lines, `\t\t\t{table.concat(line)}`)
	end
	return `\t\t["{name}"] = buffer.fromstring("\\z\n{table.concat(lines, "\\z\n")}"),\n`
end

local files: { [string]: string } = {}
local names = {}
for _, file in fs.readDir(SOURCE) do
	local name = file:match("^(.+)%.p[gp]m$")
	if name then
		assert(not files[name], `{name} is there twice, as .pgm and .ppm`)
		files[name] = file
		table.insert(names, name)
	end
end
table.sort(names)

local pointEntries, colorEntries = {}, {}
for _, name in names do
	local image = readImage(`{SOURCE}/{files[name]}`)
	local grid = if image.color then 1 else GRID
	local points = thin(image, grid)
	assert(#points > 0, `{files[name]} has no lit pixels`)
	assert(not image.color or #points <= MAX_COLOR_POINTS, `{files[name]} has {#points} lit pixels, too many`)
	while not image.color and #points > MAX_POINTS do
		grid += 1
		points = thin(image, grid)
	end

	table.insert(pointEntries, toEntry(name, packPoints(normalize(image, points))))
	if image.color then
		local colors = {}
		for index, point in points do
			colors[index] = image.color(point.x, point.y)
		end
		table.insert(colorEntries, toEntry(name, buffer.fromstring(table.concat(colors))))
	end
	print(`{name}: {#points} points`)
end

fs.writeDir("src/shared/patterns")
fs.writeFile(
	OUTPUT,
	`--!strict\n-- Generated by \`lune run bake\`. Don't edit.\n-- Each point is two int16 (x, y); scale stands for 1.\n`
		.. `-- Each color is three bytes (red, green, blue), in the order of the points.\n`
		.. `return \{\n\tscale = {SCALE},\n\tpoints = \{\n{table.concat(pointEntries)}\t\} :: \{ [string]: buffer \},\n`
		.. `\tcolors = \{\n{table.concat(colorEntries)}\t\} :: \{ [string]: buffer \},\n\}\n`
)
