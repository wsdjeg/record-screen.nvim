-- test/region_spec.lua
-- Tests for screen region recording: the selected region must be injected
-- only into the grabber input, never into other inputs (e.g. a dshow audio
-- device that happens to be listed first in `argvs`).

local lu = require('luaunit')
local notify = require('notify')

--- Index of the first occurrence of {value} in {list}, or nil.
---@param list any[]
---@param value any
---@return integer|nil
local function index_of(list, value)
    for i, v in ipairs(list) do
        if v == value then
            return i
        end
    end
    return nil
end

--- Minimal job module mock that records every started command.
---@return table
local function new_job_mock()
    local mock = { starts = {} }
    function mock.start(cmd, opts)
        table.insert(mock.starts, { cmd = vim.deepcopy(cmd), opts = opts })
        return #mock.starts
    end
    function mock.send() end
    function mock.stop() end
    function mock.is_running()
        return false
    end
    return mock
end

--- Load a fresh copy of record-screen that uses {job_mock}.
---@param job_mock table
---@param opts table
---@return table
local function load_plugin(job_mock, opts)
    package.loaded['record-screen'] = nil
    package.loaded['job'] = job_mock
    local plugin = require('record-screen')
    plugin.setup(opts)
    return plugin
end

--- Run the slop side of `select_region()` and feed it {region}.
---@param job_mock table
---@param plugin table
---@param region { x: integer, y: integer, w: integer, h: integer }
local function select_region(job_mock, plugin, region)
    plugin.select_region()
    local start = job_mock.starts[#job_mock.starts]
    lu.assertNotNil(start, 'slop job should have been started')
    start.opts.on_stdout(1, { vim.json.encode(region) })
    start.opts.on_exit(1, 0)
end

--- Start a recording and return the argv that was passed to the job.
---@param job_mock table
---@param plugin table
---@return string[]
local function start_recording(job_mock, plugin)
    plugin.start()
    local start = job_mock.starts[#job_mock.starts]
    lu.assertNotNil(start, 'recording job should have been started')
    return start.cmd
end

--- Return the tokens that describe the input named {input}: from the `-f
--- <format>` that opens it up to and including the input name.
---@param cmd string[]
---@param input string
---@return string
local function input_args(cmd, input)
    local i = index_of(cmd, input)
    lu.assertNotNil(i, 'input not found in argv: ' .. input)
    lu.assertNotEquals(i, 1, 'input has no -i before it: ' .. input)
    lu.assertEquals(cmd[i - 1], '-i', 'expected -i right before: ' .. input)
    local s = i - 1
    for j = i - 2, 1, -1 do
        if cmd[j] == '-f' or cmd[j] == '-format' then
            s = j
            break
        end
        if cmd[j] == '-i' then
            break
        end
    end
    return table.concat(cmd, ' ', s, i)
end

TestRegion = {}

local saved_job, saved_plugin

function TestRegion:setUp()
    notify.reset()
    saved_job = package.loaded['job']
    saved_plugin = package.loaded['record-screen']
    self.dir = vim.fn.tempname() .. '_record_screen_region_test'
    vim.fn.mkdir(self.dir, 'p')
    self.mock = new_job_mock()
end

function TestRegion:tearDown()
    package.loaded['job'] = saved_job
    package.loaded['record-screen'] = saved_plugin
    vim.fn.delete(self.dir, 'rf')
end

--- Base config with an audio input listed *before* the gdigrab input, which is
--- the configuration that triggered "Option offset_x not found".
---@return string[]
function TestRegion:audio_and_desktop_argv()
    return {
        '-f',
        'dshow',
        '-i',
        'audio=立体声混音 (Realtek(R) Audio)',
        '-f',
        'gdigrab',
        '-itsoffset',
        '0.8',
        '-i',
        'desktop',
        '-pix_fmt',
        'yuv420p',
        '-f',
        'mp4',
    }
end

function TestRegion:base_opts(argvs)
    return {
        command = 'ffmpeg',
        argvs = argvs,
        target_dir = self.dir,
        auto_create_target_dir = false,
        slop = vim.v.progpath,
    }
end

function TestRegion:test_gdigrab_region_options_go_to_the_desktop_input_only()
    local plugin = load_plugin(self.mock, self:base_opts(self:audio_and_desktop_argv()))
    select_region(self.mock, plugin, { x = 562, y = 551, w = 652, h = 298 })
    local cmd = start_recording(self.mock, plugin)

    -- The audio (dshow) input must stay untouched: no grabber options.
    lu.assertEquals(
        input_args(cmd, 'audio=立体声混音 (Realtek(R) Audio)'),
        '-f dshow -i audio=立体声混音 (Realtek(R) Audio)'
    )

    -- The desktop (gdigrab) input carries the region, before the `-i`.
    lu.assertEquals(
        input_args(cmd, 'desktop'),
        '-f gdigrab -itsoffset 0.8 -offset_x 562 -offset_y 551 -video_size 652x298'
            .. ' -i desktop'
    )
end

function TestRegion:test_full_cmd_for_audio_and_desktop()
    local plugin = load_plugin(self.mock, self:base_opts(self:audio_and_desktop_argv()))
    select_region(self.mock, plugin, { x = 562, y = 551, w = 652, h = 298 })
    local cmd = start_recording(self.mock, plugin)
    lu.assertTrue(cmd[#cmd]:match('%.mp4$') ~= nil, 'output file must be .mp4: ' .. cmd[#cmd])
    lu.assertEquals(cmd, {
        'ffmpeg',
        '-f',
        'dshow',
        '-i',
        'audio=立体声混音 (Realtek(R) Audio)',
        '-f',
        'gdigrab',
        '-itsoffset',
        '0.8',
        '-offset_x',
        '562',
        '-offset_y',
        '551',
        '-video_size',
        '652x298',
        '-i',
        'desktop',
        '-pix_fmt',
        'yuv420p',
        '-f',
        'mp4',
        cmd[#cmd],
    })
end

function TestRegion:test_default_gdigrab_argvs()
    local plugin = load_plugin(self.mock, self:base_opts({
        '-f',
        'gdigrab',
        '-i',
        'desktop',
        '-pix_fmt',
        'yuv420p',
        '-f',
        'mp4',
    }))
    select_region(self.mock, plugin, { x = 10, y = 20, w = 800, h = 600 })
    local cmd = start_recording(self.mock, plugin)
    lu.assertEquals(cmd, {
        'ffmpeg',
        '-f',
        'gdigrab',
        '-offset_x',
        '10',
        '-offset_y',
        '20',
        '-video_size',
        '800x600',
        '-i',
        'desktop',
        '-pix_fmt',
        'yuv420p',
        '-f',
        'mp4',
        cmd[#cmd],
    })
end

function TestRegion:test_x11grab_uses_input_position()
    local plugin = load_plugin(self.mock, self:base_opts({
        '-f',
        'x11grab',
        '-i',
        ':0.0',
        '-pix_fmt',
        'yuv420p',
        '-f',
        'mp4',
    }))
    select_region(self.mock, plugin, { x = 100, y = 200, w = 640, h = 480 })
    local cmd = start_recording(self.mock, plugin)
    lu.assertEquals(cmd, {
        'ffmpeg',
        '-f',
        'x11grab',
        '-video_size',
        '640x480',
        '-i',
        ':0.0+100,200',
        '-pix_fmt',
        'yuv420p',
        '-f',
        'mp4',
        cmd[#cmd],
    })
end

function TestRegion:test_no_region_leaves_argvs_unchanged()
    local plugin = load_plugin(self.mock, self:base_opts(self:audio_and_desktop_argv()))
    local cmd = start_recording(self.mock, plugin)
    lu.assertEquals(cmd, {
        'ffmpeg',
        '-f',
        'dshow',
        '-i',
        'audio=立体声混音 (Realtek(R) Audio)',
        '-f',
        'gdigrab',
        '-itsoffset',
        '0.8',
        '-i',
        'desktop',
        '-pix_fmt',
        'yuv420p',
        '-f',
        'mp4',
        cmd[#cmd],
    })
end

function TestRegion:test_region_is_rounded_down_to_even_size()
    local plugin = load_plugin(self.mock, self:base_opts({
        '-f',
        'gdigrab',
        '-i',
        'desktop',
        '-pix_fmt',
        'yuv420p',
        '-f',
        'mp4',
    }))
    select_region(self.mock, plugin, { x = 1, y = 3, w = 653, h = 299 })
    local cmd = start_recording(self.mock, plugin)
    local idx = index_of(cmd, '-video_size')
    lu.assertNotNil(idx)
    lu.assertEquals(cmd[idx + 1], '652x298')
end

function TestRegion:test_region_too_small_does_not_start_recording()
    local plugin = load_plugin(self.mock, self:base_opts({
        '-f',
        'gdigrab',
        '-i',
        'desktop',
    }))
    select_region(self.mock, plugin, { x = 0, y = 0, w = 1, h = 1 })
    local before = #self.mock.starts
    plugin.start()
    lu.assertEquals(#self.mock.starts, before)
    lu.assertEquals(notify.last_message(), 'selected region is too small to record!')
end

function TestRegion:test_clear_region_restores_full_screen_recording()
    local plugin = load_plugin(self.mock, self:base_opts({
        '-f',
        'gdigrab',
        '-i',
        'desktop',
        '-pix_fmt',
        'yuv420p',
    }))
    select_region(self.mock, plugin, { x = 5, y = 6, w = 100, h = 200 })
    lu.assertEquals(plugin.get_region(), { x = 5, y = 6, w = 100, h = 200 })
    plugin.clear_region()
    lu.assertNil(plugin.get_region())
    local cmd = start_recording(self.mock, plugin)
    lu.assertNil(index_of(cmd, '-offset_x'))
    lu.assertNil(index_of(cmd, '-offset_y'))
    lu.assertNil(index_of(cmd, '-video_size'))
end

function TestRegion:test_no_grabber_in_argvs_ignores_region()
    local plugin = load_plugin(self.mock, self:base_opts({
        '-i',
        'input.mp4',
        '-pix_fmt',
        'yuv420p',
        '-f',
        'mp4',
    }))
    select_region(self.mock, plugin, { x = 1, y = 2, w = 100, h = 200 })
    local cmd = start_recording(self.mock, plugin)
    lu.assertNil(index_of(cmd, '-offset_x'))
    lu.assertNil(index_of(cmd, '-offset_y'))
    lu.assertNil(index_of(cmd, '-video_size'))
end

