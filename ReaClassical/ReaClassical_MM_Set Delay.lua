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
package.path = package.path .. ";" .. script_path .. "?.lua;" .. script_path .. "lib/?.lua;"
local say = require("ReaClassical_Announce")
local say_after_dialog = require("ReaClassical_Announce_After_Dialog")
local mm = require("ReaClassical_MM_Utils")
local track_delay = require("ReaClassical_Track_Delay")

local track = mm.get_current_target()
if not track then
    say("No special tracks found")
    return
end

if not track_delay.applies_to(track) then
    say("No delay available for " .. mm.get_label(track))
    return
end

local label = mm.get_label(track)
local ok, entered = GetUserInputs("Track Delay: " .. label, 1,
    track_delay.HELP .. ",extrawidth=200", track_delay.prefill(track))
if not ok then return end

local ms, err = track_delay.parse(entered)
if ms then
    Undo_BeginBlock()
    ok, err = track_delay.set(track, ms)
    Undo_EndBlock("Set Track Delay", -1)
end
say_after_dialog(err or (label .. ": " .. track_delay.describe(track)))
