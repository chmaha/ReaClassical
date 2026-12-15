--[[
@noindex

This file is a part of "ReaClassical" package.
See "ReaClassical.lua" for more information.

Copyright (C) 2022–2026 chmaha

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.
This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.
You should have received a copy of the GNU General Public License
along with this program. If not, see <https://www.gnu.org/licenses/>.
]]

-- luacheck: ignore 113

for key in pairs(reaper) do _G[key] = reaper[key] end

local script_path = debug.getinfo(1, "S").source:match("@(.+[\\/])")
package.path = package.path .. ";" .. script_path .. "?.lua;"
local say = require("ReaClassical_Announce")

local DELAY = 0.5

local function say_after_dialog(msg)
    msg = tostring(msg)
    set_action_options(3)
    SetProjExtState(0, "ReaClassical", "LastAnnouncement", msg)

    local start = time_precise()
    local function wait()
        if time_precise() - start < DELAY then
            defer(wait)
            return
        end
        local _, last = GetProjExtState(0, "ReaClassical", "LastAnnouncement")
        if last == msg then say(msg) end
    end
    defer(wait)
end

return say_after_dialog
