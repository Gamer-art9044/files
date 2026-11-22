
-- =============================================
-- DIRECTGPU GIF PLAYER
-- CC:Tweaked + CC:DirectGPU
-- 3x2 monitor wall
-- RAM-only GIF download
-- =============================================

local URL = "https://static2.klipy.com/ii/4493325008d34b7bf8cd6813cd5c1619/09/c6/eJz5l8lT7zVQtIFnU.gif"

local RESOLUTION = 1

-- =============================================
-- INITIALIZATION
-- =============================================

local gpu = peripheral.find("directgpu")

if not gpu then
    error("No DirectGPU peripheral found")
end

if not http or not http.get then
    error("HTTP API is disabled")
end

local display = nil

-- =============================================
-- CLEANUP
-- =============================================

local function cleanup()
    if display then
        if gpu.stopGIF then
            pcall(gpu.stopGIF, display)
        end

        if gpu.removeDisplay then
            pcall(gpu.removeDisplay, display)
        end

        display = nil
    end
end

-- =============================================
-- MAIN
-- =============================================

local success, err = xpcall(function()

    -- -----------------------------------------
    -- DOWNLOAD GIF INTO RAM
    -- -----------------------------------------

    print("Downloading GIF...")

    local response, requestError = http.get(URL, nil, true)

    if not response then
        error("Download failed: " .. tostring(requestError))
    end

    local readOK, gif = pcall(function()
        return response.readAll()
    end)

    response.close()

    if not readOK then
        error("GIF read error: " .. tostring(gif))
    end

    if not gif or #gif == 0 then
        error("Downloaded GIF is empty")
    end

    -- Check GIF signature
    local signature = gif:sub(1, 6)

    if signature ~= "GIF87a" and signature ~= "GIF89a" then
        error("Invalid GIF data: " .. signature)
    end

    print("Downloaded: " .. #gif .. " bytes")

    -- -----------------------------------------
    -- DETECT MONITOR
    -- -----------------------------------------

    print("Detecting monitor...")

    local mon = gpu.autoDetectMonitorInfo()

    if not mon or not mon.found then
        error("No monitor detected")
    end

    local mw = mon.width
    local mh = mon.height
    local facing = mon.facing

    if mw < 3 or mh < 2 then
        error(
            "Monitor must be at least 3x2 blocks. Detected "
            .. mw .. "x" .. mh
        )
    end

    -- -----------------------------------------
    -- ORIENTATION
    -- -----------------------------------------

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
    local parsedFacing = nil

    for word in rawFacing:gmatch("[%a]+") do
        word = word:lower()

        if FACINGS[word] then
            parsedFacing = word
            break
        end
    end

    facing = parsedFacing

    local vec = facing and FACINGS[facing]

    if not vec then
        error("Unsupported monitor facing: " .. rawFacing)
    end

    -- -----------------------------------------
    -- BLOCK COORDINATES
    -- -----------------------------------------

    local function blockAt(column, row)
        local x =
            mon.x
            + vec.right[1] * column
            + vec.down[1] * row

        local y =
            mon.y
            + vec.right[2] * column
            + vec.down[2] * row

        local z =
            mon.z
            + vec.right[3] * column
            + vec.down[3] * row

        return x, y, z
    end

    -- -----------------------------------------
    -- CREATE ONE 3x2 DISPLAY
    -- -----------------------------------------

    print("Creating 3x2 display...")

    -- Same top-row anchor as the original layout
    local x, y, z = blockAt(0, -1)

    display = gpu.createDisplayWithResolution(
        x, y, z,
        facing,
        3, 2,
        RESOLUTION
    )

    if not display or display == -1 then
        error("Failed to create display")
    end

    -- -----------------------------------------
    -- DISPLAY INFORMATION
    -- -----------------------------------------

    local info = gpu.getDisplayInfo(display)

    if not info then
        error("Cannot get display information")
    end

    local width = info.pixelWidth
    local height = info.pixelHeight

    print("Display ID: " .. display)
    print("Resolution: " .. width .. "x" .. height)

    -- -----------------------------------------
    -- LOAD GIF
    -- -----------------------------------------

    print("Loading GIF...")

    if gpu.loadGIFRegion then

        -- Raw binary GIF
        gpu.loadGIFRegion(
            display,
            gif,
            0, 0,
            width, height
        )

    elseif gpu.loadGIFRegionBytes then

        -- Base64 GIF fallback
        local base64 = textutils.encodeBase64(gif)

        gpu.loadGIFRegionBytes(
            display,
            base64,
            0, 0,
            width, height
        )

    elseif gpu.loadGIFFullscreen then

        gpu.loadGIFFullscreen(display, gif)

    else
        error("No supported GIF loading method")
    end

    -- -----------------------------------------
    -- UPDATE DISPLAY
    -- -----------------------------------------

    gpu.updateDisplay(display)

    print("GIF PLAYING!")
    print("Press any key to stop.")

    -- -----------------------------------------
    -- WAIT
    -- -----------------------------------------

    os.pullEvent("key")

end, function(e)
    return tostring(e)
end)

-- =============================================
-- SHUTDOWN
-- =============================================

cleanup()

if success then
    print("Stopped.")
else
    print("ERROR:")
    print(err)
end
