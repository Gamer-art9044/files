local gpu = peripheral.find("directgpu")
if not gpu then error("No directgpu peripheral found") end

  local file = "test.gif"
  local fps = 11

  if not fs.exists(file) then
    error("Missing " .. file)
    end

    local mon = gpu.autoDetectMonitorInfo()
    if not mon or not mon.found then
      error("No monitor detected - check your wired modem/cords")
      end

      local mw, mh, facing = mon.width, mon.height, mon.facing

      if mw < 3 or mh < 2 then
        error("This layout needs a monitor at least 3 wide x 2 tall, detected " .. mw .. "x" .. mh)
        end

        local FACINGS = {
          north = { right = { 1, 0, 0 }, down = { 0, -1, 0 } },
          south = { right = { -1, 0, 0 }, down = { 0, -1, 0 } },
          east  = { right = { 0, 0, 1 }, down = { 0, -1, 0 } },
          west  = { right = { 0, 0, -1 }, down = { 0, -1, 0 } },
        }

        local rawFacing = tostring(facing)
        local parsedFacing = nil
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
              end

              local function blockAt(column, row)
              local x = mon.x + vec.right[1] * column + vec.down[1] * row
              local y = mon.y + vec.right[2] * column + vec.down[2] * row
              local z = mon.z + vec.right[3] * column + vec.down[3] * row
              return x, y, z
              end

              local displays = {}

              local tx, ty, tz = blockAt(0, -1)
              local topDisplay = gpu.createDisplayWithResolution(tx, ty, tz, facing, 3, 1, 1)
              table.insert(displays, topDisplay)

              local bottomOffset = -2

              for col = 0, 2 do
                local bx, by, bz = blockAt(col + bottomOffset, 0)
                local bottomDisp = gpu.createDisplayWithResolution(bx, by, bz, facing, 1, 1, 1)
                table.insert(displays, bottomDisp)
                end

                for _, id in ipairs(displays) do
                  if not id or id == -1 then
                    end
                    end

                    local main = displays[1]
                    local mirrors = { displays[2], displays[3], displays[4] }

                    if gpu.mirrorDisplay and #mirrors > 0 then
                      gpu.mirrorDisplay(main, mirrors)
                      end

                      local info = gpu.getDisplayInfo(main)
                      local w = info.pixelWidth
                      local h = info.pixelHeight

                      print("Main display " .. w .. "x" .. h)
                      print("Displays: " .. #displays)
                      print("Reading " .. file)

                      local f = fs.open(file, "rb")
                      local gif = f.readAll()
                      f.close()

                      print("GIF size " .. #gif .. " bytes")

                      local ok, err = pcall(function()
                      if gpu.loadGIFRegionBytes then
                        return gpu.loadGIFRegionBytes(main, gif, 0, 0, w, h, fps)
                        elseif gpu.loadGIFRegion then
                          return gpu.loadGIFRegion(main, gif, 0, 0, w, h, fps)
                          elseif gpu.loadGIFFullscreen then
                            return gpu.loadGIFFullscreen(main, gif, fps)
                            else
                              return gpu.loadGIFFrame(main, gif, 0, 0, 0, w, h)
                              end
                              end)

                      if not ok then
                        print("GIF start failed:")
                        print(err)
                        return
                        end

                        gpu.updateDisplay(main)

                        print("Press any key to stop.")

                        parallel.waitForAny(
                          function()
                          os.pullEvent("key")
                          end,
                          function()
                          while true do
                            sleep(1)
                            end
                            end
                        )

                        if gpu.stopGIF then
                          for i = 1, #displays do
                            pcall(gpu.stopGIF, displays[i])
                            end
                            end

                            for i = 1, #displays do
                              pcall(gpu.removeDisplay, displays[i])
                              end

                              print("Stopped")
