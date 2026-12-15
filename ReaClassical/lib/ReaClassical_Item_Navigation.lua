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

local PREVIOUS_ITEM = 40416
local NEXT_ITEM = 40417
local TOLERANCE = 0.00001

local function latest_item_at(cursor, include_end, accepts)
    local found, found_start
    for i = 0, CountMediaItems(0) - 1 do
        local item = GetMediaItem(0, i)
        if accepts(item) then
            local item_start = GetMediaItemInfo_Value(item, "D_POSITION")
            local item_end = item_start + GetMediaItemInfo_Value(item, "D_LENGTH")
            local limit = include_end and item_end + TOLERANCE or item_end - TOLERANCE
            if cursor >= item_start - TOLERANCE and cursor <= limit
                and (not found or item_start > found_start) then
                found, found_start = item, item_start
            end
        end
    end
    return found_start
end

function M.step(direction)
    local cursor = GetCursorPosition()
    local any_track = CountSelectedTracks(0) == 0

    local current_start = latest_item_at(cursor, true, IsMediaItemSelected)
    if not current_start and direction < 0 then
        current_start = latest_item_at(cursor, false, function(item)
            return any_track or IsTrackSelected(GetMediaItemTrack(item))
        end)
    end

    if current_start then SetEditCurPos(current_start, false, false) end
    local from = GetCursorPosition()
    Main_OnCommand(direction < 0 and PREVIOUS_ITEM or NEXT_ITEM, 0)
    if direction > 0 and GetCursorPosition() == from then
        SetEditCurPos(cursor, false, false)
    end
    Main_OnCommand(40034, 0)
end

return M
