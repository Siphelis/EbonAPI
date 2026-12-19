local _, ns = ...

local api = ns.api
local REPLY_DELAY = ns.K.REPLY_DELAY

local Request = {}
ns.Request = Request

local pending = {}
local expirers = {}
local ids = {}

local function finish(name, ok, text)
    local done = pending[name]
    if not done then return false end
    pending[name] = nil
    api:CancelAfter(ids[name])
    done(ok, text)
    return true
end

function Request.Open(name, done, delay)
    if pending[name] then return false end
    local expire = expirers[name]
    if not expire then
        ids[name] = "Request." .. name
        expire = function() finish(name, false) end
        expirers[name] = expire
    end
    pending[name] = done
    api:After(ids[name], delay or REPLY_DELAY, expire)
    return true
end

function Request.Close(name, ok, text)
    return finish(name, ok, text)
end

function Request.Drop(name)
    if not pending[name] then return false end
    pending[name] = nil
    api:CancelAfter(ids[name])
    return true
end

function Request.Pending(name)
    return pending[name] ~= nil
end
