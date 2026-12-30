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

local URL = "https://www.paypal.com/donate/?hosted_button_id=AG386BGS42BJN"
local TITLE = "Support ReaClassical"
local SECTION = "ReaClassical"
local WAIT_SECONDS = 7 * 86400

M.LABEL = "ReaClassical is made by one person"
M.BUTTON = "Support ReaClassical"

function M.open()
    if APIExists("CF_ShellExecute") then
        CF_ShellExecute(URL)
    else
        MB("To donate, open this page in your browser:\n\n" .. URL, TITLE, 0)
    end
end

function M.ask_once()
    if GetExtState(SECTION, "DonationAsked") ~= "" then return end
    local _, workflow = GetProjExtState(0, SECTION, "Workflow")
    if workflow == "" or GetProjectName(0) == "" or GetPlayState() ~= 0 then return end

    local first_save = tonumber(GetExtState(SECTION, "DonationFirstSave"))
    if not first_save then
        SetExtState(SECTION, "DonationFirstSave", tostring(os.time()), true)
        return
    end
    if os.time() - first_save < WAIT_SECONDS then return end

    SetExtState(SECTION, "DonationAsked", "1", true)
    local answer = MB("Your project is saved.\n\nReaClassical is made by one person, and its future depends on support from the people " ..
        "who use it. If it helps your work, please consider donating.\n\n" ..
        "Open the donation page? You won't be asked again.", TITLE, 4)
    if answer == 6 then M.open() end
end

return M
