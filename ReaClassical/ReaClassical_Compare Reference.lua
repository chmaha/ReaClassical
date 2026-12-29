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
local humanize_track_name = require("ReaClassical_Track_Naming")
local cue_solo = require("ReaClassical_Cue_Solo")
local track_scan = require("ReaClassical_Track_Scan")
local special_solo = require("ReaClassical_Special_Solo")
local active_folder = require("ReaClassical_Active_Folder")

local main, toggle_guide, go_to_ref, return_to_mix
local track_label, audible_folder, select_track

function track_label(track)
    local _, name = GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
    return humanize_track_name(name)
end

function audible_folder(cache)
    for _, folder in ipairs(cache.folders) do
        if GetMediaTrackInfo_Value(folder.track, "B_MUTE") == 0 then return folder.track end
    end
    return nil
end

function select_track(track)
    SetOnlyTrackSelected(track)
    Main_OnCommand(40914, 0)
    TrackList_AdjustWindows(false)
end

function toggle_guide(guides)
    local turn_off = false
    for _, ref in ipairs(guides) do
        if GetMediaTrackInfo_Value(ref, "B_MUTE") == 0 then turn_off = true end
    end
    special_solo.release(true)
    special_solo.set_guide_off(turn_off)
    for _, ref in ipairs(guides) do
        cue_solo.set(ref, false)
        SetMediaTrackInfo_Value(ref, "B_MUTE", turn_off and 1 or 0)
    end
    say(turn_off and "Mix without reference" or "Mix with reference")
end

function go_to_ref(selected, cache)
    local ref = special_solo.last_ref()
    local return_track = selected
    if not return_track or cache.is_special[return_track] then
        return_track = audible_folder(cache)
    end
    select_track(ref)
    special_solo.release()
    if return_track then special_solo.save_return(return_track) end
    special_solo.arrive(ref, "rcref")
    say(track_label(ref))
end

function return_to_mix(ref, cache)
    local audible = audible_folder(cache)
    if not audible then
        local folder = special_solo.last_folder() or (cache.folders[1] and cache.folders[1].track)
        if not folder then
            say("No ReaClassical folders found.")
            return
        end
        active_folder.set_active(folder)
        say("Mix: " .. track_label(folder))
        return
    end
    local track, solos = special_solo.take_return()
    track = track or audible
    select_track(track)
    special_solo.release()
    cue_solo.set(ref, false)
    SetMediaTrackInfo_Value(ref, "B_MUTE", 1)
    for _, entry in ipairs(solos or {}) do
        cue_solo.set(entry.track, true, entry.mode > 0 and entry.mode or nil)
    end
    say("Mix: " .. track_label(audible))
end

function main()
    local refs = special_solo.ref_tracks()
    if #refs == 0 then
        say("No reference track")
        return
    end
    if GetPlayState() & 4 == 4 then
        say("Not available while recording")
        return
    end

    PreventUIRefresh(1)
    local guides = special_solo.guide_tracks()
    if #guides > 0 then
        toggle_guide(guides)
    else
        special_solo.set_guide_off(false)
        local cache = track_scan.build()
        local selected = GetSelectedTrack(0, 0)
        local on_ref = selected and cache.tags[selected].rcref
        if on_ref and (cue_solo.is_soloed(selected) or GetMediaTrackInfo_Value(selected, "I_SOLO") > 0) then
            return_to_mix(selected, cache)
        else
            if on_ref then special_solo.release() end
            go_to_ref(selected, cache)
        end
    end
    PreventUIRefresh(-1)
    UpdateArrange()
end

main()
