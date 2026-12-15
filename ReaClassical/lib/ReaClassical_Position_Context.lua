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
local rank_info = require("ReaClassical_Rank_Info")

local M = {}

local TOLERANCE = 0.00001

local function item_bounds(item)
    local item_start = GetMediaItemInfo_Value(item, "D_POSITION")
    return item_start, item_start + GetMediaItemInfo_Value(item, "D_LENGTH")
end

local function spoken_name(item)
    local take = GetActiveTake(item)
    local name = ""
    if take then
        _, name = GetSetMediaItemTakeInfo_String(take, "P_NAME", "", false)
        name = rank_info.strip_rank_prefix(name)
    end
    if name == "" then return "unnamed item" end

    local prefix, take_num = name:match("^(.+)_T(%d+)$")
    if take_num then return prefix .. " take " .. tonumber(take_num) end
    local only_num = name:match("^(%d+)$")
    if only_num then return "take " .. tonumber(only_num) end
    return name
end

local function reference_track(position)
    for i = 0, CountSelectedMediaItems(0) - 1 do
        local item = GetSelectedMediaItem(0, i)
        local item_start, item_end = item_bounds(item)
        if position >= item_start - TOLERANCE and position <= item_end + TOLERANCE then
            return GetMediaItemTrack(item)
        end
    end
    return GetSelectedTrack(0, 0)
end

function M.describe(position)
    local track = reference_track(position)
    if not track then return nil end

    local inside = {}
    local before, before_end, after, after_start
    for i = 0, CountTrackMediaItems(track) - 1 do
        local item = GetTrackMediaItem(track, i)
        local item_start, item_end = item_bounds(item)
        if position < item_start - TOLERANCE then
            if not after or item_start < after_start then after, after_start = item, item_start end
        elseif position < item_end - TOLERANCE then
            inside[#inside + 1] = item
        elseif not before or item_end > before_end then
            before, before_end = item, item_end
        end
    end

    if #inside == 1 then return "in " .. spoken_name(inside[1]) end
    if #inside > 1 then
        return "in crossfade between " .. spoken_name(inside[#inside - 1])
            .. " and " .. spoken_name(inside[#inside])
    end
    if before and after then return "between " .. spoken_name(before) .. " and " .. spoken_name(after) end
    if before then return "after " .. spoken_name(before) end
    if after then return "before " .. spoken_name(after) end
    return nil
end

return M
