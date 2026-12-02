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

local marker_folder = require("ReaClassical_Marker_Folder")

local M = {}

local MIN_GAP = 0.001

function M.set_item_edge(item, is_right_edge, new_pos)
    local pos = GetMediaItemInfo_Value(item, "D_POSITION")
    local len = GetMediaItemInfo_Value(item, "D_LENGTH")
    if is_right_edge then
        SetMediaItemInfo_Value(item, "D_LENGTH", math.max(0, new_pos - pos))
    else
        local delta = new_pos - pos
        local take = GetActiveTake(item)
        if take then
            local rate = GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
            local soffs = GetMediaItemTakeInfo_Value(take, "D_STARTOFFS")
            SetMediaItemTakeInfo_Value(take, "D_STARTOFFS", soffs + delta * rate)
        end
        SetMediaItemInfo_Value(item, "D_POSITION", new_pos)
        SetMediaItemInfo_Value(item, "D_LENGTH", math.max(0, len - delta))
    end
end

function M.get_extend_room(item, is_right_edge)
    local take = GetActiveTake(item)
    if not take then return 0 end
    local rate = GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
    if rate == 0 then return 0 end
    local soffs = GetMediaItemTakeInfo_Value(take, "D_STARTOFFS")
    if is_right_edge then
        local source = GetMediaItemTake_Source(take)
        if not source then return 0 end
        local src_len, length_is_qn = GetMediaSourceLength(source)
        if length_is_qn then return 0 end
        local len = GetMediaItemInfo_Value(item, "D_LENGTH")
        local used_end = soffs + len * rate
        return math.max(0, (src_len - used_end) / rate)
    else
        return math.max(0, soffs / rate)
    end
end

function M.get_adjacent_neighbors(items, edge)
    local neighbors = {}
    for idx, item in ipairs(items) do
        local track = GetMediaItemTrack(item)
        local n = CountTrackMediaItems(track)
        local pos = GetMediaItemInfo_Value(item, "D_POSITION")
        local item_end = pos + GetMediaItemInfo_Value(item, "D_LENGTH")
        for j = 0, n - 1 do
            if GetTrackMediaItem(track, j) == item then
                if edge == "right" then
                    local nb = (j < n - 1) and GetTrackMediaItem(track, j + 1) or nil
                    if nb and GetMediaItemInfo_Value(nb, "D_POSITION") <= item_end + MIN_GAP then
                        neighbors[idx] = nb
                    end
                else
                    local nb = (j > 0) and GetTrackMediaItem(track, j - 1) or nil
                    if nb then
                        local nb_end = GetMediaItemInfo_Value(nb, "D_POSITION")
                            + GetMediaItemInfo_Value(nb, "D_LENGTH")
                        if nb_end >= pos - MIN_GAP then neighbors[idx] = nb end
                    end
                end
                break
            end
        end
    end
    return neighbors
end

function M.create_crossfade(items, neighbors, edge, requested_len)
    local is_right_edge = (edge == "right")

    local has_any_neighbor = false
    for i = 1, #items do
        if neighbors[i] then has_any_neighbor = true end
    end
    if not has_any_neighbor then return 0, false end

    local clamped = requested_len
    for i, item in ipairs(items) do
        clamped = math.min(clamped, M.get_extend_room(item, is_right_edge))
        local nb = neighbors[i]
        if nb then
            clamped = math.min(clamped, GetMediaItemInfo_Value(nb, "D_LENGTH") - MIN_GAP)
        end
    end
    clamped = math.max(0, clamped)

    for i, item in ipairs(items) do
        local pos = GetMediaItemInfo_Value(item, "D_POSITION")
        local len = GetMediaItemInfo_Value(item, "D_LENGTH")
        local new_edge_pos = is_right_edge and (pos + len + clamped) or (pos - clamped)
        M.set_item_edge(item, is_right_edge, new_edge_pos)

        if is_right_edge then
            SetMediaItemInfo_Value(item, "D_FADEOUTLEN", clamped)
            SetMediaItemInfo_Value(item, "D_FADEOUTLEN_AUTO", clamped)
        else
            SetMediaItemInfo_Value(item, "D_FADEINLEN", clamped)
            SetMediaItemInfo_Value(item, "D_FADEINLEN_AUTO", clamped)
        end

        local nb = neighbors[i]
        if nb then
            if is_right_edge then
                SetMediaItemInfo_Value(nb, "D_FADEINLEN", clamped)
                SetMediaItemInfo_Value(nb, "D_FADEINLEN_AUTO", clamped)
            else
                SetMediaItemInfo_Value(nb, "D_FADEOUTLEN", clamped)
                SetMediaItemInfo_Value(nb, "D_FADEOUTLEN_AUTO", clamped)
            end
        end
    end

    return clamped, clamped < requested_len - 0.0001
end

function M.create_out_crossfade(items, requested_len)
    local neighbors = M.get_adjacent_neighbors(items, "right")
    local right_items, left_items = {}, {}
    for i, item in ipairs(items) do
        local nb = neighbors[i]
        if nb then
            local item_end = GetMediaItemInfo_Value(item, "D_POSITION") + GetMediaItemInfo_Value(item, "D_LENGTH")
            if GetMediaItemInfo_Value(nb, "D_POSITION") <= item_end + MIN_GAP then
                right_items[#right_items + 1] = nb
                left_items[#left_items + 1] = item
            end
        end
    end
    if #right_items == 0 then return 0, false end
    return M.create_crossfade(right_items, left_items, "left", requested_len)
end

function M.get_in_crossfade_overlap(item)
    local track = GetMediaItemTrack(item)
    local pos = GetMediaItemInfo_Value(item, "D_POSITION")
    local item_end = pos + GetMediaItemInfo_Value(item, "D_LENGTH")
    local epsilon = 0.0001
    local in_overlap = 0
    for i = 0, CountTrackMediaItems(track) - 1 do
        local other = GetTrackMediaItem(track, i)
        if other ~= item then
            local o_pos = GetMediaItemInfo_Value(other, "D_POSITION")
            local o_end = o_pos + GetMediaItemInfo_Value(other, "D_LENGTH")
            if o_pos < pos - epsilon and o_end > pos + epsilon and o_end < item_end - epsilon then
                in_overlap = math.max(in_overlap, o_end - pos)
            end
        end
    end
    return in_overlap
end

function M.folder_tracks(ref_track)
    if not ref_track then return nil end
    if math.floor(GetMediaTrackInfo_Value(ref_track, "I_FOLDERDEPTH")) ~= 1 then
        return nil
    end
    local tracks = { ref_track }
    local num_tracks = CountTracks(0)
    local x = math.floor(GetMediaTrackInfo_Value(ref_track, "IP_TRACKNUMBER"))
    while x < num_tracks do
        local track = GetTrack(0, x)
        local depth = GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH")
        table.insert(tracks, track)
        if depth < 0 then break end
        x = x + 1
    end
    return tracks
end

function M.remove_extra_overlaps(tracks, t_left, t_right)
    local epsilon = 0.0001
    local removed = {}
    local pending = {}
    local by_track = {}

    if not tracks then return 0, removed end

    for _, track in ipairs(tracks) do
        local n = CountTrackMediaItems(track)
        local entries = {}
        by_track[track] = entries
        for i = 0, n - 1 do
            local item = GetTrackMediaItem(track, i)
            local pos = GetMediaItemInfo_Value(item, "D_POSITION")
            local len = GetMediaItemInfo_Value(item, "D_LENGTH")
            if len <= epsilon then
                table.insert(removed, item)
                table.insert(pending, { track = track, item = item })
            elseif pos + len > t_left + epsilon and pos < t_right - epsilon then
                entries[#entries + 1] =
                    { item = item, pos = pos, end_pos = pos + len }
            end
        end
    end

    local function find_crowded_moment(entries)
        local events = {}
        for _, entry in ipairs(entries) do
            events[#events + 1] = { t = entry.pos, delta = 1, entry = entry }
            events[#events + 1] = { t = entry.end_pos, delta = -1, entry = entry }
        end
        table.sort(events, function(a, b)
            if a.t ~= b.t then return a.t < b.t end
            return a.delta < b.delta
        end)
        local live = {}
        local count = 0
        for _, ev in ipairs(events) do
            if ev.delta == 1 then
                count = count + 1
                live[ev.entry] = true
            else
                count = count - 1
                live[ev.entry] = nil
            end
            if count >= 3 then return live end
        end
        return nil
    end

    for _, entries in pairs(by_track) do
        while true do
            local live = find_crowded_moment(entries)
            if not live then break end
            local victim, victim_len, victim_pos
            for entry in pairs(live) do
                local len = entry.end_pos - entry.pos
                if not victim
                    or len < victim_len - epsilon
                    or (len < victim_len + epsilon and entry.pos > victim_pos) then
                    victim, victim_len, victim_pos = entry, len, entry.pos
                end
            end
            table.insert(removed, victim.item)
            table.insert(pending, { track = GetMediaItemTrack(victim.item), item = victim.item })
            for idx, entry in ipairs(entries) do
                if entry == victim then
                    table.remove(entries, idx)
                    break
                end
            end
        end
    end

    for _, entry in ipairs(pending) do
        DeleteTrackMediaItem(entry.track, entry.item)
    end

    return #removed, removed
end

local SD_MARKER_IDS = { [996] = true, [997] = true, [998] = true, [999] = true, [1000] = true, [1001] = true }

local function find_marker_by_number(id)
    for i = 0, GetNumRegionsOrMarkers(0) - 1 do
        local marker = GetRegionOrMarker(0, i, "")
        if marker and GetRegionOrMarkerInfo_Value(0, marker, "B_ISREGION") ~= 1
            and math.floor(GetRegionOrMarkerInfo_Value(0, marker, "I_NUMBER")) == id then
            return marker
        end
    end
    return nil
end

local function folder_prefix(folder)
    local _, name = GetTrackName(folder)
    return name:match("^(.-):") or tostring(math.floor(GetMediaTrackInfo_Value(folder, "IP_TRACKNUMBER")))
end

local function last_item_end(tracks)
    local last = nil
    for _, track in ipairs(tracks) do
        for i = 0, CountTrackMediaItems(track) - 1 do
            local item = GetTrackMediaItem(track, i)
            local item_end = GetMediaItemInfo_Value(item, "D_POSITION") + GetMediaItemInfo_Value(item, "D_LENGTH")
            if not last or item_end > last then last = item_end end
        end
    end
    return last
end

function M.capture_ripple_markers(tracks, dest_folder)
    local epsilon = 0.0001
    if not tracks then return nil end
    local dest_out_marker = find_marker_by_number(997)
    if not dest_out_marker then return nil end
    local dest_out = GetRegionOrMarkerInfo_Value(0, dest_out_marker, "D_STARTPOS")
    local old_end = last_item_end(tracks)
    if not old_end or old_end <= dest_out + epsilon then return nil end
    local dest_prefix = dest_folder and folder_prefix(dest_folder)
    local dest_guid = dest_folder and GetTrackGUID(dest_folder)
    local entries = {}
    for i = 0, GetNumRegionsOrMarkers(0) - 1 do
        local marker = GetRegionOrMarker(0, i, "")
        if marker and GetRegionOrMarkerInfo_Value(0, marker, "B_ISREGION") ~= 1 then
            local pos = GetRegionOrMarkerInfo_Value(0, marker, "D_STARTPOS")
            local id = math.floor(GetRegionOrMarkerInfo_Value(0, marker, "I_NUMBER"))
            local guid = marker_folder.guid(0, marker)
            local follows = false
            if id == 998 or id == 999 then
                local _, label = GetSetRegionOrMarkerInfo_String(0, marker, "P_NAME", "", false)
                local prefix = label:match("^(.-):")
                follows = not dest_folder or not prefix or prefix == dest_prefix
            elseif not SD_MARKER_IDS[id] and dest_guid then
                follows = marker_folder.folder_guid(0, guid) == dest_guid
            end
            if follows and guid and pos >= dest_out - epsilon then
                entries[#entries + 1] = { guid = guid, pos = pos }
            end
        end
    end
    if #entries == 0 then return nil end
    return { tracks = tracks, old_end = old_end, entries = entries }
end

function M.restore_ripple_markers(state)
    if not state then return end
    local new_end = last_item_end(state.tracks)
    if not new_end then return end
    local delta = new_end - state.old_end
    if math.abs(delta) < 0.0001 then return end
    for _, entry in ipairs(state.entries) do
        local marker = GetRegionOrMarker(0, -1, entry.guid)
        if marker then
            SetRegionOrMarkerInfo_Value(0, marker, "D_STARTPOS", entry.pos + delta)
        end
    end
end

return M
