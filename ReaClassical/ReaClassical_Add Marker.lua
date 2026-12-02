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
local humanize_timestr = require("ReaClassical_Time_Naming")
local enum_project_markers = require("ReaClassical_Marker_Enum")
local marker_folder = require("ReaClassical_Marker_Folder")

local function is_sd_marker(num)
    return num >= 996 and num <= 999
end

local function regular_marker_at(target_pos)
    local num_markers = GetNumRegionsOrMarkers(0)
    for i = 0, num_markers - 1 do
        local _, isrgn, pos, _, _, markrgnindexnumber = enum_project_markers(0, i)
        if not isrgn and not is_sd_marker(markrgnindexnumber)
            and math.abs(pos - target_pos) < 1e-6 then
            return markrgnindexnumber
        end
    end
end

local function find_marker_number(target_pos)
    local num_markers = GetNumRegionsOrMarkers(0)
    local closest_num, closest_diff
    for i = 0, num_markers - 1 do
        local _, isrgn, pos, _, _, markrgnindexnumber = enum_project_markers(0, i)
        if not isrgn and not is_sd_marker(markrgnindexnumber) then
            local diff = math.abs(pos - target_pos)
            if not closest_diff or diff < closest_diff then
                closest_diff = diff
                closest_num = markrgnindexnumber
            end
        end
    end
    return closest_num
end

local function new_marker_at(target_pos)
    local num_markers = GetNumRegionsOrMarkers(0)
    for i = 0, num_markers - 1 do
        local marker = GetRegionOrMarker(0, i, "")
        if marker and GetRegionOrMarkerInfo_Value(0, marker, "B_ISREGION") == 0
            and not is_sd_marker(math.floor(GetRegionOrMarkerInfo_Value(0, marker, "I_NUMBER")))
            and math.abs(GetRegionOrMarkerInfo_Value(0, marker, "D_STARTPOS") - target_pos) < 1e-6 then
            return marker
        end
    end
    return nil
end

local function get_marker_offset()
    local _, saved = GetProjExtState(0, "ReaClassical", "Preferences")
    local entries = {}
    for entry in saved:gmatch("([^,]+)") do entries[#entries + 1] = entry end
    local offset = tonumber(entries[16]) or 0
    return math.max(offset, 0)
end

local function main()
    local _, workflow = GetProjExtState(0, "ReaClassical", "Workflow")
    if workflow == "" then
        local modifier = "Ctrl"
        local system = GetOS()
        if string.find(system, "^OSX") or string.find(system, "^macOS") then
            modifier = "Cmd"
        end
        MB("Please create a ReaClassical project via " .. modifier
            .. "+N to use this function.", "ReaClassical Error", 0)
        return
    end

    local play_state = GetPlayState()
    local active = (play_state & 1) == 1 or (play_state & 4) == 4
    local pos = (play_state == 0) and GetCursorPosition() or GetPlayPosition()
    if active then
        pos = math.max(pos - get_marker_offset(), 0)
    end
    local existing = regular_marker_at(pos)
    if existing then
        say("Marker " .. existing .. " already exists @ " .. humanize_timestr(format_timestr_pos(pos, "", -1)))
        return
    end
    Undo_BeginBlock()
    AddProjectMarker(0, false, pos, 0, "", -1)
    local folder_phrase = ""
    if workflow == "Vertical" then
        local folder = marker_folder.folder_of_track(GetSelectedTrack(0, 0))
        local marker = new_marker_at(pos)
        if folder and marker then
            marker_folder.assign(0, marker, folder)
            if marker_folder.is_destination(folder) then
                local colors = require("ReaClassical_Colors_Table")
                SetRegionOrMarkerInfo_Value(0, marker, "I_CUSTOMCOLOR", colors.dest_generic_marker)
            end
            folder_phrase = marker_folder.phrase(0, marker_folder.guid(0, marker))
        end
    end
    Undo_EndBlock("Add Marker", -1)
    local marker_num = find_marker_number(pos)
    local marker_label = marker_num and ("Marker " .. marker_num .. " added @ ") or "Marker added @ "
    say(marker_label .. humanize_timestr(format_timestr_pos(pos, "", -1))
        .. (folder_phrase ~= "" and (" in " .. folder_phrase) or ""))
end

main()
