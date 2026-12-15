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


local FX_NAME = "RCDelay"
local SPEED_OF_SOUND = 343

local M = {}

M.MAX_MS = 200

M.HELP = "Milliseconds (or 3.4m for metres or 150s for samples)"

function M.applies_to(track)
    for _, kind in ipairs({ "mixer", "aux", "submix" }) do
        local _, state = GetSetMediaTrackInfo_String(track, "P_EXT:" .. kind, "", false)
        if state == "y" then return true end
    end
    return false
end

function M.find(track)
    for i = 0, TrackFX_GetCount(track) - 1 do
        local ok, ident = TrackFX_GetNamedConfigParm(track, i, "fx_ident")
        if ok and ident:find(FX_NAME .. ".jsfx", 1, true) then return i end
    end
    return nil
end

function M.get(track)
    local fx = M.find(track)
    if not fx then return 0, true end
    return (TrackFX_GetParam(track, fx, 0)), TrackFX_GetEnabled(track, fx)
end

function M.set(track, ms)
    local fx = M.find(track)
    if not fx then
        if ms == 0 then return true end
        fx = TrackFX_AddByName(track, "JS:" .. FX_NAME, false, -1000)
        if fx < 0 then return false, "The RCDelay plugin was not found. Please update ReaClassical" end
        fx = M.find(track) or fx
    end
    TrackFX_SetParam(track, fx, 0, ms)
    if ms > 0 then TrackFX_SetEnabled(track, fx, true) end
    return true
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
    local number, unit = text:lower():gsub("%s+", ""):gsub(",", "."):match("^(%d*%.?%d*)(%a*)$")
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
    if ms > M.MAX_MS then
        return nil, string.format("The longest delay is %d milliseconds", M.MAX_MS)
    end
    return ms
end

function M.format(ms)
    return (string.format("%.2f", ms):gsub("0+$", ""):gsub("%.$", "")) .. " ms"
end

function M.prefill(track)
    return (M.format((M.get(track))):gsub(" ms$", ""))
end

function M.describe(track)
    local ms, enabled = M.get(track)
    if ms == 0 then return "No delay" end
    return "Delay " .. M.format(ms) .. (enabled and "" or ", bypassed")
end

return M
