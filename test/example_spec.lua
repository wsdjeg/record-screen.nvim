-- test/example_spec.lua
-- Example test file demonstrating how to write tests for record-screen.nvim

local lu = require('luaunit')
local record_screen = require('record-screen')
local notify = require('notify')

-- Reset mock state before each test
function setup()
    notify.reset()
end

TestRecordScreen = {}

function TestRecordScreen:test_module_loaded()
    lu.assertNotNil(record_screen)
    lu.assertEquals(type(record_screen), 'table')
end

function TestRecordScreen:test_setup_exists()
    lu.assertEquals(type(record_screen.setup), 'function')
end

function TestRecordScreen:test_start_exists()
    lu.assertEquals(type(record_screen.start), 'function')
end

function TestRecordScreen:test_stop_exists()
    lu.assertEquals(type(record_screen.stop), 'function')
end

function TestRecordScreen:test_setup_with_config()
    local test_dir = vim.fn.tempname() .. '_test_setup'
    record_screen.setup({
        target_dir = test_dir,
        auto_create_target_dir = false,
        command = 'ffmpeg',
        argvs = { '-f', 'gdigrab', '-i', 'desktop' },
    })
    -- setup should not throw any errors
    lu.assertTrue(true)
end

function TestRecordScreen:test_setup_default_values()
    -- Call setup with no arguments should not error
    record_screen.setup({})
    lu.assertTrue(true)
end

os.exit(lu.LuaUnit.run())

