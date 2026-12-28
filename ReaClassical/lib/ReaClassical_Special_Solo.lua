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

local cue_solo = require("ReaClassical_Cue_Solo")

local M = {}

local EXT_SECTION = "ReaClassical"
local EXT_KEY = "SpecialAutoSolo"

local SOLO_MODES = { rcref = 1, live = 2, roomtone = 2 }

local function has_tag(track, tag)
    local _, v = GetSetMediaTrackInfo_String(track, "P_EXT:" .. tag, "", false)
    return v == "y"
end

function M.ref_is_guide()
    local _, input = GetProjExtState(0, "ReaClassical", "Preferences")
    local i = 0
    for entry in input:gmatch('([^,]+)') do
        i = i + 1
        if i == 7 then return tonumber(entry) == 1 end
    end
    return false
end

local function stored()
    local _, v = GetProjExtState(0, EXT_SECTION, EXT_KEY)
    if v == "" then return nil end
    local guid, mute = v:match("^(.-)|(%d)$")
    return guid, tonumber(mute)
end

local function find_by_guid(guid)
    for i = 0, CountTracks(0) - 1 do
        local track = GetTrack(0, i)
        if GetTrackGUID(track) == guid then return track end
    end
    return nil
end

local function restore_mute(track, saved_mute)
    local mute
    if has_tag(track, "roomtone") then
        mute = saved_mute or 0
    elseif has_tag(track, "rcref") and M.ref_is_guide() then
        mute = 0
    else
        mute = 1
    end
    SetMediaTrackInfo_Value(track, "B_MUTE", mute)
end

function M.release()
    local guid, saved_mute = stored()
    if guid then
        local track = find_by_guid(guid)
        if not track then
            SetProjExtState(0, EXT_SECTION, EXT_KEY, "")
        elseif not IsTrackSelected(track) then
            SetProjExtState(0, EXT_SECTION, EXT_KEY, "")
            cue_solo.set(track, false)
            restore_mute(track, saved_mute)
        end
    end

    if cue_solo.enabled() then
        for i = 0, CountTracks(0) - 1 do
            local track = GetTrack(0, i)
            if has_tag(track, "rcref") and not IsTrackSelected(track) and cue_solo.is_soloed(track) then
                cue_solo.set(track, false)
            end
        end
    end
end

function M.arrive(track, pext)
    M.release()
    local mode = SOLO_MODES[pext]
    if not mode then return end
    if stored() ~= GetTrackGUID(track) then
        local mute = GetMediaTrackInfo_Value(track, "B_MUTE") > 0 and 1 or 0
        SetProjExtState(0, EXT_SECTION, EXT_KEY, GetTrackGUID(track) .. "|" .. mute)
    end
    SetMediaTrackInfo_Value(track, "B_MUTE", 0)
    cue_solo.exclusive(track, mode)
end

return M
