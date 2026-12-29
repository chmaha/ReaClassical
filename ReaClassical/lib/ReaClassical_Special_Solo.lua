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
local colors = require("ReaClassical_Colors_Table")

local M = {}

local EXT_SECTION = "ReaClassical"
local EXT_KEY = "SpecialAutoSolo"
local GUIDE_OFF_KEY = "GuideOff"
local LAST_REF_KEY = "LastRefTrack"
local RETURN_KEY = "CompareReturn"
local LAST_FOLDER_KEY = "LastAudibleFolder"
local GUIDE_TAG = "refguide"
local LEGACY_PREF = 7

local SOLO_MODES = { rcref = 1, live = 2, roomtone = 2 }

local function has_tag(track, tag)
    local _, v = GetSetMediaTrackInfo_String(track, "P_EXT:" .. tag, "", false)
    return v == "y"
end

local function split_prefs()
    local _, input = GetProjExtState(0, EXT_SECTION, "Preferences")
    local entries = {}
    for entry in input:gmatch('([^,]+)') do entries[#entries + 1] = entry end
    return entries
end

local function tag_color(track)
    return has_tag(track, GUIDE_TAG) and colors.ref_guide or colors.ref
end

function M.legacy_guide_pref()
    return tonumber(split_prefs()[LEGACY_PREF]) == 1 and 1 or 0
end

function M.migrate_guide_pref()
    if M.legacy_guide_pref() == 0 then return end
    local refs = M.ref_tracks()
    if #refs == 0 then return end
    for _, track in ipairs(refs) do
        GetSetMediaTrackInfo_String(track, "P_EXT:" .. GUIDE_TAG, "y", true)
        SetTrackColor(track, tag_color(track))
    end
    local entries = split_prefs()
    entries[LEGACY_PREF] = "0"
    SetProjExtState(0, EXT_SECTION, "Preferences", table.concat(entries, ","))
    TrackList_AdjustWindows(false)
end

function M.ref_color(track)
    M.migrate_guide_pref()
    return tag_color(track)
end

function M.is_guide(track)
    M.migrate_guide_pref()
    return has_tag(track, "rcref") and has_tag(track, GUIDE_TAG)
end

function M.guide_is_off()
    local _, v = GetProjExtState(0, EXT_SECTION, GUIDE_OFF_KEY)
    return v == "1"
end

function M.set_guide_off(off)
    if off == M.guide_is_off() then return end
    SetProjExtState(0, EXT_SECTION, GUIDE_OFF_KEY, off and "1" or "")
end

function M.ref_tracks()
    local refs = {}
    for i = 0, CountTracks(0) - 1 do
        local track = GetTrack(0, i)
        if has_tag(track, "rcref") then refs[#refs + 1] = track end
    end
    return refs
end

function M.guide_tracks()
    local guides = {}
    for _, track in ipairs(M.ref_tracks()) do
        if M.is_guide(track) then guides[#guides + 1] = track end
    end
    return guides
end

function M.guide_audible(track)
    return M.is_guide(track) and not M.guide_is_off()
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

function M.guide_in_mix(track)
    if not M.is_guide(track) then return false end
    if GetMediaTrackInfo_Value(track, "B_MUTE") > 0 then return false end
    return not (M.guide_is_off() and stored() == GetTrackGUID(track))
end

function M.set_guide(track, on)
    M.migrate_guide_pref()
    GetSetMediaTrackInfo_String(track, "P_EXT:" .. GUIDE_TAG, on and "y" or "", true)
    if #M.guide_tracks() == 0 then M.set_guide_off(false) end
    SetTrackColor(track, M.ref_color(track))
    if stored() ~= GetTrackGUID(track) and not cue_solo.is_soloed(track) then
        SetMediaTrackInfo_Value(track, "B_MUTE", M.guide_audible(track) and 0 or 1)
    end
    TrackList_AdjustWindows(false)
    UpdateArrange()
end

function M.any_guide_in_mix()
    for _, track in ipairs(M.guide_tracks()) do
        if M.guide_in_mix(track) then return true end
    end
    return false
end

local function restore_mute(track, saved_mute)
    local mute
    if has_tag(track, "roomtone") then
        mute = saved_mute or 0
    elseif M.guide_audible(track) then
        mute = 0
    else
        mute = 1
    end
    SetMediaTrackInfo_Value(track, "B_MUTE", mute)
end

function M.last_ref()
    local _, guid = GetProjExtState(0, EXT_SECTION, LAST_REF_KEY)
    local refs = M.ref_tracks()
    for _, track in ipairs(refs) do
        if GetTrackGUID(track) == guid then return track end
    end
    return refs[1]
end

local function note_selection()
    local selected = GetSelectedTrack(0, 0)
    if not selected then return end
    if has_tag(selected, "rcref") then
        SetProjExtState(0, EXT_SECTION, LAST_REF_KEY, GetTrackGUID(selected))
        return
    end
    local folder = GetParentTrack(selected)
    if not folder and GetMediaTrackInfo_Value(selected, "I_FOLDERDEPTH") == 1 then folder = selected end
    if folder then
        SetProjExtState(0, EXT_SECTION, LAST_FOLDER_KEY, GetTrackGUID(folder))
        SetProjExtState(0, EXT_SECTION, RETURN_KEY, "")
    end
end

function M.last_folder()
    local _, guid = GetProjExtState(0, EXT_SECTION, LAST_FOLDER_KEY)
    return guid ~= "" and find_by_guid(guid) or nil
end

function M.save_return(track)
    local parts = { GetTrackGUID(track) }
    for i = 0, CountTracks(0) - 1 do
        local t = GetTrack(0, i)
        if cue_solo.is_soloed(t) then
            parts[#parts + 1] = GetTrackGUID(t) .. "=" .. math.floor(GetMediaTrackInfo_Value(t, "I_SOLO"))
        end
    end
    SetProjExtState(0, EXT_SECTION, RETURN_KEY, table.concat(parts, "|"))
end

function M.take_return()
    local _, v = GetProjExtState(0, EXT_SECTION, RETURN_KEY)
    SetProjExtState(0, EXT_SECTION, RETURN_KEY, "")
    local track
    local solos = {}
    for entry in v:gmatch("[^|]+") do
        if not track then
            track = find_by_guid(entry)
            if not track then return nil, {} end
        else
            local guid, mode = entry:match("^(.-)=(%d+)$")
            local soloed = guid and find_by_guid(guid)
            if soloed then solos[#solos + 1] = { track = soloed, mode = tonumber(mode) } end
        end
    end
    return track, solos
end

function M.release(force)
    note_selection()
    local guid, saved_mute = stored()
    if guid then
        local track = find_by_guid(guid)
        if not track then
            SetProjExtState(0, EXT_SECTION, EXT_KEY, "")
        elseif force or not IsTrackSelected(track) then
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
