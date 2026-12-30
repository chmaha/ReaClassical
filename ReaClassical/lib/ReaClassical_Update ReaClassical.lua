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

local HELP_URL = "https://reaclassical.com/manual/getting-started/update/#linux-reapack-does-not-load"

local function reapack_missing_libxml2()
    if GetOS() ~= "Other" then return false end
    local dir = GetResourcePath() .. "/UserPlugins/"
    local i = 0
    local file = EnumerateFiles(dir, i)
    while file do
        if file:match("^reaper_reapack.*%.so$") then
            local pipe = io.popen("LC_ALL=C ldd '" .. (dir .. file):gsub("'", "'\\''") .. "' 2>/dev/null")
            local output = pipe and pipe:read("a") or ""
            if pipe then pipe:close() end
            return output:find("libxml2.so.2 => not found", 1, true) ~= nil
        end
        i = i + 1
        file = EnumerateFiles(dir, i)
    end
    return false
end

local sync_cid = NamedCommandLookup("_REAPACK_SYNC")
if sync_cid == 0 then
    if reapack_missing_libxml2() then
        local answer = MB("ReaPack is installed but can't load, because your Linux distribution " ..
            "doesn't provide the older library it needs (libxml2.so.2). " ..
            "ReaClassical can't be updated until this is fixed.\n\n" ..
            "On Arch-based systems, install the libxml2-legacy package and restart REAPER. " ..
            "For other distributions, see the Update page of the ReaClassical manual:\n" ..
            HELP_URL .. "\n\nOpen that page now?",
            "ReaClassical Update", 4)
        if answer == 6 then
            os.execute("xdg-open '" .. HELP_URL .. "' >/dev/null 2>&1 &")
        end
        return
    end
    MB("ReaPack is not installed, so ReaClassical can't be updated this way.\n\n" ..
        "Install ReaPack from https://reapack.com/ to enable updates.",
        "ReaClassical Update", 0)
    return
end

Main_OnCommand(sync_cid, 0)
