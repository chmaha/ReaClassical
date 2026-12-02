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

local humanize_folder_phrase = require("ReaClassical_Folder_Naming")

local M = {}

local SECTION = "ReaClassical_MarkerFolder"

function M.guid(proj, marker)
    if not marker then return nil end
    local ok, guid = GetSetRegionOrMarkerInfo_String(proj, marker, "GUID", "", false)
    if ok and guid ~= "" then return guid end
    return nil
end

function M.guid_at(proj, idx)
    return M.guid(proj, GetRegionOrMarker(proj, idx, ""))
end

function M.folder_of_track(track)
    if not track then return nil end
    if GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") == 1 then return track end
    return GetParentTrack(track)
end

function M.is_destination(folder)
    if not folder then return false end
    local _, name = GetTrackName(folder)
    return name:match("^D:") ~= nil
end

function M.assign(proj, marker, folder)
    local guid = M.guid(proj, marker)
    if not guid or not folder then return end
    SetProjExtState(proj, SECTION, guid, GetTrackGUID(folder))
end

function M.folder_guid(proj, marker_guid)
    if not marker_guid then return nil end
    local _, value = GetProjExtState(proj, SECTION, marker_guid)
    if value == "" then return nil end
    return value
end

function M.folder(proj, marker_guid)
    local folder_guid = M.folder_guid(proj, marker_guid)
    if not folder_guid then return nil end
    for i = 0, CountTracks(proj) - 1 do
        local track = GetTrack(proj, i)
        if GetTrackGUID(track) == folder_guid then return track end
    end
    return nil
end

function M.phrase(proj, marker_guid)
    local folder = M.folder(proj, marker_guid)
    if not folder then return "" end
    local _, name = GetTrackName(folder)
    local prefix = name:match("^(.-):") or tostring(math.floor(GetMediaTrackInfo_Value(folder, "IP_TRACKNUMBER")))
    return humanize_folder_phrase(prefix)
end

return M
