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


local RETIRED_FX = "RCDelay"
local DELAY_KEY = "P_EXT:delay"
local SPEED_OF_SOUND = 343

local M = {}

M.MAX_MS = 200

M.HELP = "Milliseconds (or metres 3.4m or samples 150s; minus for earlier)"

local function stored(track)
    local _, value = GetSetMediaTrackInfo_String(track, DELAY_KEY, "", false)
    return tonumber(value)
end

local function store(track, ms)
    local value = ms ~= 0 and string.format("%.10g", ms) or ""
    local _, current = GetSetMediaTrackInfo_String(track, DELAY_KEY, "", false)
    if current ~= value then GetSetMediaTrackInfo_String(track, DELAY_KEY, value, true) end
end

local function write_value(track, parm, value)
    if GetMediaTrackInfo_Value(track, parm) ~= value then
        SetMediaTrackInfo_Value(track, parm, value)
    end
end

local function set_source_offset(source, ms)
    store(source, ms)
    write_value(source, "I_PLAY_OFFSET_FLAG", ms ~= 0 and 0 or 1)
    write_value(source, "D_PLAY_OFFSET", ms / 1000)
end

local function source_tracks(mixer_track)
    local sources = {}
    for i = 0, GetTrackNumSends(mixer_track, -1) - 1 do
        sources[#sources + 1] = GetTrackSendInfo_Value(mixer_track, -1, i, "P_SRCTRACK")
    end
    return sources
end

local function find_retired_fx(track)
    for i = 0, TrackFX_GetCount(track) - 1 do
        local ok, ident = TrackFX_GetNamedConfigParm(track, i, "fx_ident")
        if ok and ident:find(RETIRED_FX .. ".jsfx", 1, true) then return i end
    end
    return nil
end

function M.applies_to(track)
    local _, state = GetSetMediaTrackInfo_String(track, "P_EXT:mixer", "", false)
    return state == "y"
end

function M.get(track)
    local ms = stored(track)
    if ms then return ms end
    local fx = find_retired_fx(track)
    if fx and TrackFX_GetEnabled(track, fx) then
        return (TrackFX_GetParam(track, fx, 0))
    end
    return 0
end

function M.set(track, ms)
    store(track, ms)
    for _, source in ipairs(source_tracks(track)) do
        set_source_offset(source, ms)
    end
    local fx = find_retired_fx(track)
    while fx do
        if not TrackFX_Delete(track, fx) then break end
        fx = find_retired_fx(track)
    end
end

function M.sync()
    for i = 0, CountTracks(0) - 1 do
        local track = GetTrack(0, i)
        if M.applies_to(track) then
            local ms = M.get(track)
            if ms ~= 0 or find_retired_fx(track) then
                M.set(track, ms)
            else
                for _, source in ipairs(source_tracks(track)) do
                    if stored(source) then set_source_offset(source, 0) end
                end
            end
        end
    end
end

function M.recall(track, state)
    if not M.applies_to(track) then return end
    local ms = state.delay
    if not ms and not find_retired_fx(track) then
        for _, fx in pairs(state.fx_chain) do
            if fx.name and fx.name:find(RETIRED_FX, 1, true) then
                ms = fx.enabled and fx.params[0] or 0
                break
            end
        end
    end
    if ms and ms ~= M.get(track) then M.set(track, ms) end
end

local function project_sample_rate()
    if GetSetProjectInfo(0, "PROJECT_SRATE_USE", 0, false) == 1 then
        return GetSetProjectInfo(0, "PROJECT_SRATE", 0, false)
    end
    local ok, rate = GetAudioDeviceInfo("SRATE")
    rate = ok and tonumber(rate)
    if rate and rate > 0 then return rate end
    return GetSetProjectInfo(0, "PROJECT_SRATE", 0, false)
end

function M.parse(text)
    local number, unit = text:lower():gsub("%s+", ""):gsub(",", "."):gsub("−", "-")
        :match("^([%+%-]?%d*%.?%d*)(%a*)$")
    local value = tonumber(number)
    if not value then return nil, "Please enter a delay in milliseconds" end
    local ms
    if unit == "" or unit == "ms" then
        ms = value
    elseif unit == "m" then
        ms = value / SPEED_OF_SOUND * 1000
    elseif unit == "s" then
        ms = value / project_sample_rate() * 1000
    else
        return nil, "Unknown unit. " .. M.HELP
    end
    if math.abs(ms) > M.MAX_MS then
        return nil, string.format("The delay must be between -%d and %d milliseconds", M.MAX_MS, M.MAX_MS)
    end
    return ms == 0 and 0 or ms
end

function M.format(ms)
    local text = string.format("%.2f", ms):gsub("0+$", ""):gsub("%.$", "")
    return (text == "-0" and "0" or text) .. " ms"
end

function M.prefill(track)
    return (M.format((M.get(track))):gsub(" ms$", ""))
end

function M.describe(track)
    local ms = M.get(track)
    if ms == 0 then return "No delay" end
    return "Delay " .. M.format(ms)
end

return M
