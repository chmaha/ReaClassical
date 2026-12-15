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

local PRE_FADER_POST_FX = 3

local M = {}

function M.find_send(src, dst)
    for i = 0, GetTrackNumSends(src, 0) - 1 do
        if GetTrackSendInfo_Value(src, 0, i, "P_DESTTRACK") == dst then return i end
    end
    return nil
end

function M.is_pre(src, dst)
    local idx = M.find_send(src, dst)
    return idx ~= nil and GetTrackSendInfo_Value(src, 0, idx, "I_SENDMODE") ~= 0
end

function M.set_pre(src, dst, pre)
    local idx = M.find_send(src, dst)
    if not idx then return false end
    if M.is_pre(src, dst) ~= pre then
        SetTrackSendInfo_Value(src, 0, idx, "I_SENDMODE", pre and PRE_FADER_POST_FX or 0)
    end
    return true
end

function M.label(src, dst)
    return M.is_pre(src, dst) and "pre-fader" or "post-fader"
end

return M
