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

local M = {}

local STATE_KEY = "FindTakeReturn"
local TOLERANCE = 0.0001

function M.armed_folder(cache)
    for i = 0, CountTracks(0) - 1 do
        local track = GetTrack(0, i)
        if cache.parent[track] and not cache.is_special[track]
            and GetMediaTrackInfo_Value(track, "I_RECARM") == 1 then
            return cache.parent[track]
        end
    end
    return nil
end

function M.has_items_after(cache, folder, position)
    for i = 0, CountMediaItems(0) - 1 do
        local item = GetMediaItem(0, i)
        if cache.parent[GetMediaItemTrack(item)] == folder then
            local item_end = GetMediaItemInfo_Value(item, "D_POSITION")
                + GetMediaItemInfo_Value(item, "D_LENGTH")
            if item_end > position + TOLERANCE then return true end
        end
    end
    return false
end

local function load()
    local _, state = GetProjExtState(0, "ReaClassical", STATE_KEY)
    local guid, found_pos, return_pos = state:match("^([^|]+)|([^|]+)|([^|]+)$")
    return guid, tonumber(found_pos), tonumber(return_pos)
end

function M.clear()
    SetProjExtState(0, "ReaClassical", STATE_KEY, "")
end

function M.save(found_folder, previous_pos)
    local _, last_found_pos, last_return_pos = load()
    local return_pos = previous_pos
    if last_found_pos and last_return_pos and math.abs(previous_pos - last_found_pos) < TOLERANCE then
        return_pos = last_return_pos
    end
    SetProjExtState(0, "ReaClassical", STATE_KEY, string.format("%s|%.10f|%.10f",
        GetTrackGUID(found_folder), GetCursorPosition(), return_pos))
end

function M.consume(cache, selected_track)
    local guid, found_pos, return_pos = load()
    M.clear()
    if not (guid and found_pos and return_pos and selected_track) then return nil end

    local selected_folder = cache.parent[selected_track]
    if not selected_folder or GetTrackGUID(selected_folder) ~= guid then return nil end

    local armed = M.armed_folder(cache)
    if not armed or armed == selected_folder then return nil end

    if math.abs(GetCursorPosition() - found_pos) < TOLERANCE then
        SetEditCurPos(return_pos, true, false)
    end
    return armed
end

return M
