-- Runs blocking work in a child process, so a slow or unreachable server never freezes KOReader

local UIManager = require("ui/uimanager")
local ffiutil = require("ffi/util")
local json = require("json")
local logger = require("logger")

local Background = {}

local FIRST_CHECK = 0.1
local MAX_CHECK = 1
-- Longer than the socket timeouts, in case the child gets stuck anyway
local GIVE_UP_AFTER = 60

local function collect(pid)
    if not ffiutil.isSubProcessDone(pid) then
        UIManager:scheduleIn(1, function() collect(pid) end)
    end
end

-- task runs in the child and returns (value, err), which must be JSON-friendly;
-- on_done(value, err) runs back in KOReader, or on_done(nil, nil) if the child gave nothing back
function Background.run(task, on_done)
    local pid, read_fd = ffiutil.runInSubProcess(function(_, write_fd)
        local ok, value, err = pcall(task)
        local encoded = ok and json.encode({ value = value, err = err }) or ""
        ffiutil.writeToFD(write_fd, encoded, true)
    end, true)
    if not pid then
        logger.warn("calibretypo: couldn't start a background task:", read_fd)
        on_done(nil, nil)
        return
    end

    local interval, waited = FIRST_CHECK, 0
    local function check()
        local done = ffiutil.isSubProcessDone(pid)
        local ready = ffiutil.getNonBlockingReadSize(read_fd) ~= 0
        if not done and not ready then
            if waited >= GIVE_UP_AFTER then
                ffiutil.terminateSubProcess(pid)
                ffiutil.readAllFromFD(read_fd)
                collect(pid)
                on_done(nil, nil)
                return
            end
            waited = waited + interval
            UIManager:scheduleIn(interval, check)
            interval = math.min(interval * 2, MAX_CHECK)
            return
        end
        local output = ffiutil.readAllFromFD(read_fd)
        if not done then
            collect(pid)
        end
        local ok, result = pcall(json.decode, output)
        if ok and type(result) == "table" then
            on_done(result.value, result.err)
        else
            on_done(nil, nil)
        end
    end
    UIManager:scheduleIn(FIRST_CHECK, check)
end

return Background
