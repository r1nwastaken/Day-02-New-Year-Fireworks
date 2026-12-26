--!strict
-- Reads the flattened picture of a .kra file: a zip archive in which Krita keeps mergedimage.png.
local fs = require("@lune/fs")
local serde = require("@lune/serde")

export type Image = {
	width: number,
	height: number,
	-- False if the document's color model is grayscale.
	isColor: boolean,
	-- Red, green, blue and alpha of each pixel, row by row.
	pixels: buffer,
}

local END_OF_ZIP = "PK\5\6"
local ZIP_ENTRY = "PK\1\2"
local ZIP_FILE = "PK\3\4"
local STORED, DEFLATED = 0, 8
local PNG_SIGNATURE = "\137PNG\r\n\26\n"
local RGBA = 6
local CHANNELS = 4

-- string.unpack, typed for formats that hold only numbers.
local unpackNumbers = (string.unpack :: any) :: (format: string, data: string, at: number) -> ...number

local krita = {}

--- Unpacks one file of a zip archive.
local function unzip(archive: string, name: string): string?
	local last: number? = nil
	local found = archive:find(END_OF_ZIP, 1, true)
	while found do
		last = found
		found = archive:find(END_OF_ZIP, found + 1, true)
	end
	assert(last, "not a zip archive")

	local count, _, at = unpackNumbers("<I2I4I4", archive, last + 10)
	at += 1
	for _ = 1, count do
		assert(archive:sub(at, at + 3) == ZIP_ENTRY, "damaged zip archive")
		local method = unpackNumbers("<I2", archive, at + 10)
		local checksum, packedSize, size, nameLength, extraLength, commentLength =
			unpackNumbers("<I4I4I4I2I2I2", archive, at + 16)
		if archive:sub(at + 46, at + 45 + nameLength) == name then
			local file = unpackNumbers("<I4", archive, at + 42) + 1
			assert(archive:sub(file, file + 3) == ZIP_FILE, "damaged zip archive")
			local fileNameLength, fileExtraLength = unpackNumbers("<I2I2", archive, file + 26)
			local start = file + 30 + fileNameLength + fileExtraLength
			local packed = archive:sub(start, start + packedSize - 1)
			if method == STORED then
				return packed
			end
			assert(method == DEFLATED, `{name} is packed in an unknown way`)
			-- Zip and gzip pack data the same way and differ only in the header and footer.
			return serde.decompress(
				"gzip",
				"\31\139\8\0\0\0\0\0\0\255" .. packed .. string.pack("<I4I4", checksum, size)
			)
		end
		at += 46 + nameLength + extraLength + commentLength
	end
	return nil
end

--- The PNG filter that predicts a byte from its left, upper and upper left neighbors.
local function paeth(left: number, up: number, corner: number): number
	local guess = left + up - corner
	local toLeft, toUp, toCorner = math.abs(guess - left), math.abs(guess - up), math.abs(guess - corner)
	if toLeft <= toUp and toLeft <= toCorner then
		return left
	end
	return if toUp <= toCorner then up else corner
end

local function readPng(file: string): (number, number, buffer)
	assert(file:sub(1, #PNG_SIGNATURE) == PNG_SIGNATURE, "the picture is not a PNG")
	local width, height, depth, colorType, _, _, interlace = unpackNumbers(">I4I4BBBBB", file, #PNG_SIGNATURE + 9)
	assert(depth == 8 and colorType == RGBA and interlace == 0, "the picture is not 8 bits per channel")

	local parts = {}
	local at = #PNG_SIGNATURE + 1
	while at < #file do
		local length = unpackNumbers(">I4", file, at)
		if file:sub(at + 4, at + 7) == "IDAT" then
			table.insert(parts, file:sub(at + 8, at + 7 + length))
		end
		at += length + 12
	end

	local rows = buffer.fromstring(serde.decompress("zlib", table.concat(parts)))
	local stride = width * CHANNELS
	local pixels = buffer.create(stride * height)
	for y = 0, height - 1 do
		local filter = buffer.readu8(rows, y * (stride + 1))
		for x = 0, stride - 1 do
			local here = y * stride + x
			local left = if x >= CHANNELS then buffer.readu8(pixels, here - CHANNELS) else 0
			local up = if y > 0 then buffer.readu8(pixels, here - stride) else 0
			local corner = if x >= CHANNELS and y > 0 then buffer.readu8(pixels, here - stride - CHANNELS) else 0
			local guess = if filter == 1
				then left
				elseif filter == 2 then up
				elseif filter == 3 then (left + up) // 2
				elseif filter == 4 then paeth(left, up, corner)
				else 0
			buffer.writeu8(pixels, here, (buffer.readu8(rows, y * (stride + 1) + 1 + x) + guess) % 256)
		end
	end
	return width, height, pixels
end

function krita.read(path: string): Image
	local archive = fs.readFile(path)
	local document = assert(unzip(archive, "maindoc.xml"), `{path} is not a Krita document`)
	local colorModel = assert(document:match('<IMAGE[^>]-colorspacename="(%w+)"'), `{path} has no color model`)
	local picture = assert(unzip(archive, "mergedimage.png"), `{path} has no flattened picture`)
	local width, height, pixels = readPng(picture)
	return { width = width, height = height, isColor = not colorModel:find("^GRAY"), pixels = pixels }
end

return krita
