local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")

local Notify = {}

function Notify.show(text, timeout)
    local message = InfoMessage:new{ text = text, timeout = timeout }
    UIManager:show(message)
    return message
end

-- Until done() is called, e.g. while waiting for the server
function Notify.progress(text)
    local message = Notify.show(text)
    return function() UIManager:close(message) end
end

return Notify
