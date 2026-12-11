-- Development only: replaces this plugin's files with the server's copy.
-- Needs CALIBRE_TYPO_DEV_PLUGIN_UPDATE=1 on the server. To remove, delete this
-- file and the lines in main.lua that require it, and web/dev_plugin.py.

local NetworkMgr = require("ui/network/manager")
local UIManager = require("ui/uimanager")
local lfs = require("libs/libkoreader-lfs")
local _ = require("gettext")
local T = require("ffi/util").template

local Client = require("calibretypo/client")
local Notify = require("calibretypo/ui/notify")
local Settings = require("calibretypo/settings")

local DevUpdate = {}

local PATH = "/api/v1/dev/plugin"

local function isSafe(relative)
    return type(relative) == "string" and relative ~= ""
        and not relative:find("^/") and not relative:find("%.%.")
        and not relative:find("\\", 1, true)
        and relative ~= "calibretypo/config.lua"
end

local function makeParents(root, relative)
    local dir = root
    for part in relative:gmatch("([^/]+)/") do
        dir = dir .. "/" .. part
        if lfs.attributes(dir, "mode") ~= "directory" then
            lfs.mkdir(dir)
        end
    end
end

local function writeFile(path, content)
    local file, err = io.open(path, "wb")
    if not file then
        return nil, err
    end
    local ok, write_err = file:write(content)
    file:close()
    if not ok then
        return nil, write_err
    end
    return true
end

-- Every file is written aside first, so a failure leaves the old plugin intact
local function install(plugin_dir, files)
    local staged = {}
    for relative, content in pairs(files) do
        if not isSafe(relative) or type(content) ~= "string" then
            return nil, T(_("Refused file: %1"), tostring(relative))
        end
        local target = plugin_dir .. "/" .. relative
        makeParents(plugin_dir, relative)
        local ok, err = writeFile(target .. ".new", content)
        if not ok then
            for _, done in ipairs(staged) do
                os.remove(done .. ".new")
            end
            return nil, err
        end
        table.insert(staged, target)
    end
    for _, target in ipairs(staged) do
        local ok, err = os.rename(target .. ".new", target)
        if not ok then
            return nil, err
        end
    end
    return #staged
end

function DevUpdate.run(plugin_dir)
    if not Settings.isConfigured() then
        Notify.show(_("Address or token not set"))
        return
    end
    local done = Notify.progress(_("Downloading plugin…"))
    Client.new(Settings.server(), Settings.token()):requestInBackground("GET", PATH, nil, function(reply, err)
        done()
        if not reply then
            if err.message:find("HTTP 404", 1, true) then
                Notify.show(_("Dev updates are off on the server (CALIBRE_TYPO_DEV_PLUGIN_UPDATE=1)"))
            else
                Notify.show(T(_("Update failed: %1"), err.message))
            end
            return
        end
        local count, install_err = install(plugin_dir, type(reply.files) == "table" and reply.files or {})
        if not count then
            Notify.show(T(_("Update failed: %1"), install_err))
            return
        end
        UIManager:askForRestart(T(_("Plugin updated to %1 (%2 files). Restart KOReader to use it."),
            reply.version or "?", count))
    end)
end

function DevUpdate.menuItem(plugin_dir)
    return {
        text = _("Update plugin (dev)"),
        keep_menu_open = true,
        callback = function()
            NetworkMgr:runWhenOnline(function() DevUpdate.run(plugin_dir) end)
        end,
    }
end

return DevUpdate
