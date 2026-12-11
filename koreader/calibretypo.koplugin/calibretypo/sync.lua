local Client = require("calibretypo/client")
local Queue = require("calibretypo/queue")
local Settings = require("calibretypo/settings")
local _ = require("gettext")

local Sync = {}

local running = false

local function newClient()
    return Client.new(Settings.server(), Settings.token())
end

local NOT_CONFIGURED = _("Address or token not set")

-- on_done(result) or on_done(nil, message)
function Sync.run(on_done)
    if running then
        return on_done(nil, _("Already sending"))
    end
    if not Settings.isConfigured() then
        return on_done(nil, NOT_CONFIGURED)
    end
    local edits = Queue.all()
    if #edits == 0 then
        return on_done({ sent = 0, remaining = 0 })
    end

    running = true
    newClient():sendEdits(edits, function(reply, err)
        running = false
        if not reply then
            return on_done(nil, err.message)
        end
        -- Fixes saved while sending stay queued: only accepted ones are removed
        local sent = Queue.remove(reply.accepted or {})
        on_done({ sent = sent, remaining = Queue.count(), plugin_version = reply.plugin_version })
    end)
end

-- on_done(reply) or on_done(nil, failure)
function Sync.testConnection(on_done)
    if not Settings.isConfigured() then
        return on_done(nil, { kind = "config", message = NOT_CONFIGURED })
    end
    newClient():ping(on_done)
end

return Sync
