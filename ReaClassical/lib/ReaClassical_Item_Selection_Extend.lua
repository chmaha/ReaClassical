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
local xfu = require("ReaClassical_XFM_Utils")
local rank_info = require("ReaClassical_Rank_Info")
local automation_ownership = require("ReaClassical_Automation_Ownership")
local parent_items = require("ReaClassical_Parent_Item_Count")

local M = {}

local SECTION = "ReaClassical"
local STATE_KEY = "ItemSelectionExtent"
local TOLERANCE = 0.00001
local SELECT_GROUPED_ITEMS = 40034
local SPECIAL_KEYS = { "mixer", "aux", "submix", "roomtone", "live", "rcref", "listenback", "talkback", "rcmaster", "playback", "notes" }

local function is_special_track(track)
    for _, key in ipairs(SPECIAL_KEYS) do
        local _, val = GetSetMediaTrackInfo_String(track, "P_EXT:" .. key, "", false)
        if val == "y" then return true end
    end
    return false
end

local function get_folder(track)
    if not track or is_special_track(track) then return nil end
    if xfu.is_folder_track(track) then return track end
    local folder = xfu.get_parent_folder(track)
    if not folder or is_special_track(folder) then return nil end
    for _, child in ipairs(xfu.get_folder_children(folder)) do
        if child == track then return folder end
    end
    return nil
end

local function get_guid(item)
    local _, guid = GetSetMediaItemInfo_String(item, "GUID", "", false)
    return guid
end

local function item_bounds(item)
    local item_start = GetMediaItemInfo_Value(item, "D_POSITION")
    return item_start, item_start + GetMediaItemInfo_Value(item, "D_LENGTH")
end

local function get_folder_items(folder)
    local items = {}
    for i = 0, CountTrackMediaItems(folder) - 1 do
        items[#items + 1] = GetTrackMediaItem(folder, i)
    end
    return items
end

local function get_selected_range(items)
    local first, last
    local count = 0
    for i, item in ipairs(items) do
        if IsMediaItemSelected(item) then
            first = first or i
            last = i
            count = count + 1
        end
    end
    return first, last, count
end

local function get_stored_extent(items, first, last, count)
    local anchor_guid, head_guid = GetExtState(SECTION, STATE_KEY):match("^(%S+) (%S+)$")
    if not anchor_guid then return nil end
    local anchor, head
    for i, item in ipairs(items) do
        local guid = get_guid(item)
        if guid == anchor_guid then anchor = i end
        if guid == head_guid then head = i end
    end
    if not anchor or not head then return nil end
    if math.min(anchor, head) ~= first or math.max(anchor, head) ~= last or count ~= last - first + 1 then
        return nil
    end
    return anchor, head
end

local function find_start_item(items, direction)
    local cursor = GetCursorPosition()
    local under, ahead, behind
    for i, item in ipairs(items) do
        local item_start, item_end = item_bounds(item)
        if item_start > cursor + TOLERANCE then
            ahead = ahead or i
        elseif item_end > cursor + TOLERANCE then
            under = i
        else
            behind = i
        end
    end
    if under then return under end
    if direction > 0 then return ahead end
    return behind
end

local function describe(item)
    local take = GetActiveTake(item)
    local name = ""
    if take then
        _, name = GetSetMediaItemTakeInfo_String(take, "P_NAME", "", false)
    end
    local rank_suffix = rank_info.rank_announce_suffix(item)
    name = rank_info.strip_rank_prefix(name)
    if name == "" then return "(unnamed)" .. rank_suffix end
    local prefix, take_num = name:match("^(.+)_T(%d+)$")
    if take_num then return prefix .. " take " .. tonumber(take_num) .. rank_suffix end
    local only_num = name:match("^(%d+)$")
    if only_num then return "Take " .. tonumber(only_num) .. rank_suffix end
    return name .. rank_suffix
end

local function select_range(items, anchor, head)
    SelectAllMediaItems(0, false)
    for i = math.min(anchor, head), math.max(anchor, head) do
        SetMediaItemSelected(items[i], true)
    end
    Main_OnCommand(SELECT_GROUPED_ITEMS, 0)
end

function M.extend(direction)
    local reference = GetSelectedMediaItem(0, 0)
    local track = reference and GetMediaItemTrack(reference) or GetSelectedTrack(0, 0)
    if not track then
        say("No track selected")
        return
    end
    local folder = get_folder(track)
    if not folder then
        say("Not in a ReaClassical folder")
        return
    end

    local items = get_folder_items(folder)
    if #items == 0 then
        say("No items in folder")
        return
    end

    local first, last, count = get_selected_range(items)
    local anchor, head, boundary
    if first then
        anchor, head = get_stored_extent(items, first, last, count)
        if not anchor then
            anchor = direction > 0 and first or last
            head = direction > 0 and last or first
        end
        head = head + direction
        if head < 1 or head > #items then
            boundary = direction > 0 and "Last item" or "First item"
            head = head - direction
        end
    else
        anchor = find_start_item(items, direction)
        if not anchor then
            say(direction > 0 and "No item to the right" or "No item to the left")
            return
        end
        head = anchor
    end

    automation_ownership.deselect_all_automation_items()
    select_range(items, anchor, head)
    SetExtState(SECTION, STATE_KEY, get_guid(items[anchor]) .. " " .. get_guid(items[head]), false)
    SetEditCurPos(GetMediaItemInfo_Value(items[head], "D_POSITION"), true, false)
    SetCursorContext(1, nil)
    UpdateArrange()
    UpdateTimeline()

    local total = math.abs(head - anchor) + 1
    say((boundary and boundary .. ", " or "") .. describe(items[head]) .. ", "
        .. total .. (total == 1 and " item selected" or " items selected"))
end

local function find_selected_at_cursor(folder)
    if not folder then return nil end
    local cursor = GetCursorPosition()
    local items = get_folder_items(folder)
    for i = #items, 1, -1 do
        local item_start, item_end = item_bounds(items[i])
        if IsMediaItemSelected(items[i]) and cursor >= item_start - TOLERANCE and cursor <= item_end + TOLERANCE then
            return items, i
        end
    end
    return nil
end

function M.collapse_or_clear()
    if parent_items.count_selected_parent_items() > 1 then
        local items, index = find_selected_at_cursor(get_folder(GetSelectedTrack(0, 0)))
        for i = 0, CountSelectedMediaItems(0) - 1 do
            if items then break end
            items, index = find_selected_at_cursor(get_folder(GetMediaItemTrack(GetSelectedMediaItem(0, i))))
        end
        if items then
            select_range(items, index, index)
            SetCursorContext(1, nil)
            UpdateArrange()
            say(describe(items[index]) .. ", 1 item selected")
            return
        end
    end

    SelectAllMediaItems(0, false)
    UpdateArrange()
    say("No items selected")
end

return M
