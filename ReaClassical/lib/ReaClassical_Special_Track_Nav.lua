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
local cue_solo = require("ReaClassical_Cue_Solo")
local special_solo = require("ReaClassical_Special_Solo")

local M = {}

local SPECIAL_PEXTS = {
    "mixer", "aux", "submix", "roomtone", "rcref", "live", "listenback", "talkback", "rcmaster", "playback",
}

function M.is_special_track(t)
    if not t then return false, nil end
    for _, pext in ipairs(SPECIAL_PEXTS) do
        local _, v = GetSetMediaTrackInfo_String(t, "P_EXT:" .. pext, "", false)
        if v == "y" then return true, pext end
    end
    return false, nil
end

function M.format_peak(track)
    local peak = -150.0
    local num_chans = math.min(GetMediaTrackInfo_Value(track, "I_NCHAN"), 2)
    for ch = 0, num_chans - 1 do
        local val = Track_GetPeakHoldDB(track, ch, false) * 100
        if val > peak then peak = val end
    end
    if peak <= -150.0 then return "silence" end
    return string.format("%.1f dB", peak)
end

function M.format_mute_solo(track)
    local muted = GetMediaTrackInfo_Value(track, "B_MUTE") > 0
    local soloed = cue_solo.is_soloed(track)
    if muted and soloed then return "muted and soloed" end
    if muted then return "muted" end
    if soloed then return "soloed" end
    return nil
end

function M.announce_special(t, pext)
    local _, name = GetSetMediaTrackInfo_String(t, "P_NAME", "", false)
    local label
    if pext == "mixer" then
        local s = name:match("^M:(.+)") or ""
        label = s ~= "" and ("mixer " .. s) or "mixer"
    elseif pext == "aux" then
        local s = name:match("^@(.+)") or ""
        label = s ~= "" and (s .. " auxiliary") or "auxiliary"
    elseif pext == "submix" then
        local s = name:match("^#(.+)") or ""
        label = s ~= "" and (s .. " submix") or "submix"
    elseif pext == "rcref" then
        local s = name:match("^REF:(.+)") or ""
        label = s ~= "" and (s .. " reference") or "reference"
        if special_solo.is_guide(t) then label = label .. ", overdub guide" end
    elseif pext == "live" then
        label = "live"
    elseif pext == "roomtone" then
        label = "room tone"
    elseif pext == "listenback" then
        label = "listenback"
    elseif pext == "talkback" then
        label = "talkback"
    elseif pext == "playback" then
        label = "playback"
    elseif pext == "rcmaster" then
        label = "RC Master"
    elseif pext == "notes" then
        label = "notes"
    else
        label = name ~= "" and name or pext
    end

    local parts = { label }
    if pext ~= "notes" then parts[#parts + 1] = M.format_peak(t) end
    local mute_solo_info = M.format_mute_solo(t)
    if mute_solo_info then parts[#parts + 1] = mute_solo_info end
    say(table.concat(parts, ", "))
end

local function special_type(track)
    local special, pext = M.is_special_track(track)
    if special then return pext end
    local _, notes = GetSetMediaTrackInfo_String(track, "P_EXT:notes", "", false)
    if notes == "y" then return "notes" end
    return nil
end

function M.visible_specials()
    local list = {}
    for i = 0, CountTracks(0) - 1 do
        local track = GetTrack(0, i)
        if GetMediaTrackInfo_Value(track, "B_SHOWINTCP") == 1 then
            local pext = special_type(track)
            if pext then list[#list + 1] = { track = track, pext = pext } end
        end
    end
    return list
end

function M.position_in(list, track)
    for i, entry in ipairs(list) do
        if entry.track == track then return i end
    end
    return nil
end

function M.go_to(entry)
    SetOnlyTrackSelected(entry.track)
    Main_OnCommand(40914, 0)
    TrackList_AdjustWindows(false)
    special_solo.arrive(entry.track, entry.pext)
    M.announce_special(entry.track, entry.pext)
end

return M
