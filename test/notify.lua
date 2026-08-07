-- test/notify.lua
-- Mock notify module for testing
-- Records all notifications for assertion in tests

local M = {}

-- Store all notifications for test assertions
M.notifications = {}

function M.notify(msg, level)
    table.insert(M.notifications, {
        message = msg,
        level = level,
    })
    return 1
end

-- Reset notifications (call before each test)
function M.reset()
    M.notifications = {}
end

-- Get the last notification message
function M.last_message()
    if #M.notifications == 0 then
        return nil
    end
    return M.notifications[#M.notifications].message
end

return M

