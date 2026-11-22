local gpu = peripheral.find("directgpu")
if not gpu then
    error("No directgpu peripheral found")
end

if not http or not http.get then
    error("HTTP API is disabled")
end

-- Настройки
local URL = "https://static2.klipy.com/ii/4493325008d34b7bf8cd6813cd5c1619/09/c6/eJz5l8lT7zVQtIFnU.gif"

-- =========================================
-- DOWNLOAD GIF INTO RAM
-- =========================================

print("Downloading GIF...")

local response, requestError = http.get(URL, nil, true)

if not response then
    error("Download failed: " .. tostring(requestError))
end

local readOK, gif = pcall(function()
    return response.readAll()
end)

pcall(response.close)

if not readOK then
    error("Failed to read GIF: " .. tostring(gif))
end

if not gif or #gif == 0 then
    error("Downloaded GIF is empty")
end

local signature = gif:sub(1, 6)

if signature ~= "GIF87a" and signature ~= "GIF89a" then
    error("Downloaded data is not a valid GIF")
end

print("GIF downloaded: " .. #gif .. " bytes")

-- =========================================
-- MONITOR DETECTION
-- =========================================

local mon = gpu.autoDetectMonitorInfo()

if not mon or not mon.found then
    error("No monitor detected - check wired modem/cords")
end

local mw, mh, facing = mon.width, mon.height, mon.facing

if mw < 3 or mh < 2 then
    error("Monitor needs at least 3x2 blocks, detected " .. mw .. "x" .. mh)
end

-- =========================================
-- MONITOR ORIENTATION
-- =========================================

local FACINGS = {
    north = {
        right = { 1, 0, 0 },
        down  = { 0, -1, 0 }
    },

    south = {
        right = { -1, 0, 0 },
        down  = { 0, -1, 0 }
    },

    east = {
        right = { 0, 0, 1 },
        down  = { 0, -1, 0 }
    },

    west = {
        right = { 0, 0, -1 },
        down  = { 0, -1, 0 }
    }
}

local rawFacing = tostring(facing)
local parsedFacing

for word in rawFacing:gmatch("[%a]+") do
    local w = word:lower()

    if FACINGS[w] then
        parsedFacing = w
        break
    end
end

facing = parsedFacing

local vec = facing and FACINGS[facing]

if not vec then
    error("Unsupported monitor facing: " .. rawFacing)
end

-- =========================================
-- BLOCK COORDINATES
-- =========================================

local function blockAt(column, row)
    local x = mon.x + vec.right[1] * column + vec.down[1] * row
    local y = mon.y + vec.right[2] * column + vec.down[2] * row
    local z = mon.z + vec.right[3] * column + vec.down[3] * row

    return x, y, z
end

-- =========================================
-- CREATE DISPLAYS
-- =========================================

local displays = {}

local function addDisplay(id)
    if not id or id == -1 then
        error("Failed to create display")
    end

    table.insert(displays, id)
    return id
end

-- Top display: 3x1
local tx, ty, tz = blockAt(0, -1)

local main = addDisplay(
    gpu.createDisplayWithResolution(
        tx, ty, tz,
        facing,
        3, 1,
        1
    )
)

-- Bottom displays: 1x1 each
local bottomOffset = -2

for col = 0, 2 do
    local bx, by, bz = blockAt(col + bottomOffset, 0)

    addDisplay(
        gpu.createDisplayWithResolution(
            bx, by, bz,
            facing,
            1, 1,
            1
        )
    )
end

-- =========================================
-- MIRROR DISPLAYS
-- =========================================

local mirrors = {
    displays[2],
    displays[3],
    displays[4]
}

if gpu.mirrorDisplay then
    gpu.mirrorDisplay(main, mirrors)
end

-- =========================================
-- DISPLAY INFORMATION
-- =========================================

local info = gpu.getDisplayInfo(main)

if not info then
    error("Could not retrieve display information")
end

local w = info.pixelWidth
local h = info.pixelHeight

print("Main display: " .. w .. "x" .. h)
print("Displays: " .. #displays)

-- =========================================
-- GIF PLAYBACK
-- =========================================

local function cleanup()
    if gpu.stopGIF then
        for _, id in ipairs(displays) do
            pcall(gpu.stopGIF, id)
        end
    end

    for _, id in ipairs(displays) do
        pcall(gpu.removeDisplay, id)
    end
end

print("Starting GIF playback...")

local ok, err = pcall(function()

    -- Prefer raw binary GIF loading.
    if gpu.loadGIFRegion then

        gpu.loadGIFRegion(
            main,
            gif,
            0, 0,
            w, h
        )

    -- Alternative: Base64 GIF loading.
    elseif gpu.loadGIFRegionBytes then

        local base64 = textutils.encodeBase64(gif)

        gpu.loadGIFRegionBytes(
            main,
            base64,
            0, 0,
            w, h
        )

    elseif gpu.loadGIFFullscreen then

        gpu.loadGIFFullscreen(main, gif)

    else
        error("No supported GIF loading method found")
    end

    gpu.updateDisplay(main)

end)

if not ok then
    print("GIF playback failed:")
    print(tostring(err))

    cleanup()
    return
end

-- =========================================
-- WAIT FOR EXIT
-- =========================================

print("GIF is playing!")
print("Press any key to stop.")

local waitOK, waitError = pcall(os.pullEvent, "key")

cleanup()

if not waitOK and waitError ~= "Terminated" then
    error(waitError, 0)
end

print("Stopped")
