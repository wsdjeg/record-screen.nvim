local M = {}

local target_dir = vim.fn.stdpath('cache') .. '/record-screen.nvim'
local job = require('job')
local nt = require('notify')
local jobid = -1
local slop_jobid = -1
local command = 'ffmpeg'
local argvs = { '-f', 'gdigrab', '-i', 'desktop', '-pix_fmt', 'yuv420p', '-f', 'mp4' }
local log = require('record-screen.logger')
local env
local auto_create_target_dir = true
local region
local slop = vim.env.WSLOP_EXE or (vim.fn.has('win32') == 1 and 'wslop.exe' or 'slop')
local slop_format = '{"x":%x,"y":%y,"w":%w,"h":%h}'

local function get_output_file_name()
    local t = os.date('*t')
    return string.format('%d-%d-%d-%d-%d-%d', t.year, t.month, t.day, t.hour, t.min, t.sec)
end

local function creaet_dir(dir)
    local ok, rst = pcall(vim.fn.mkdir, dir, 'p')
    if ok and rst ~= 0 then
        return true
    end
end

--- Get the even width and height of the selected region.
--- yuv420p and most other pixel formats require even dimensions.
---@param r { w: integer, h: integer }
---@return integer w, integer h
local function even_size(r)
    return r.w - r.w % 2, r.h - r.h % 2
end

local function has_arg(name)
    for _, v in ipairs(argvs) do
        if v == name then
            return true
        end
    end
    return false
end

--- Return the input grabber which supports recording a region.
---@return string|nil
local function region_grabber()
    if has_arg('gdigrab') then
        return 'gdigrab'
    elseif has_arg('x11grab') then
        return 'x11grab'
    end
end

local function region_enabled()
    return region ~= nil and region_grabber() ~= nil
end

--- Build the ffmpeg arguments from `argvs`, injecting the selected region
--- options into the grabber input only.
---
--- `argvs` may describe several inputs (for example a dshow audio device plus
--- a gdigrab desktop input), and region options such as `-offset_x` are
--- private to the grabber. They must only be added to the input whose format
--- is the region grabber, and never to other inputs.
---@param cmd string[]
local function append_input_args(cmd)
    local grabber = region and region_grabber()
    local w, h
    if grabber then
        w, h = even_size(region)
    end
    -- Format of the input currently being described. Updated by `-f`/`-format`
    -- and reset by `-i`, so region options land on the right input.
    local input_format
    local i = 1
    while i <= #argvs do
        local v = argvs[i]
        local value = argvs[i + 1]
        if (v == '-f' or v == '-format') and value then
            input_format = value
            table.insert(cmd, v)
            table.insert(cmd, value)
            i = i + 2
        elseif v == '-i' and value then
            if grabber and input_format == grabber then
                -- Input options must be placed before the input they belong to.
                if grabber == 'gdigrab' then
                    table.insert(cmd, '-offset_x')
                    table.insert(cmd, tostring(region.x))
                    table.insert(cmd, '-offset_y')
                    table.insert(cmd, tostring(region.y))
                end
                table.insert(cmd, '-video_size')
                table.insert(cmd, w .. 'x' .. h)
                if grabber == 'x11grab' then
                    -- x11grab expects the position in the input name.
                    value = value .. '+' .. region.x .. ',' .. region.y
                end
                grabber = nil
            end
            table.insert(cmd, v)
            table.insert(cmd, value)
            input_format = nil
            i = i + 2
        else
            table.insert(cmd, v)
            i = i + 1
        end
    end
end

local function region_info()
    return string.format('x=%d y=%d w=%d h=%d', region.x, region.y, region.w, region.h)
end

function M.select_region(on_result)
    if slop_jobid > 0 then
        nt.notify('previous region selection has not finished!')
        if on_result then
            on_result(nil)
        end
        return
    end
    if vim.fn.executable(slop) == 0 then
        nt.notify('region selector "' .. slop .. '" is not executable!')
        if on_result then
            on_result(nil)
        end
        return
    end
    local stdout = {}
    local stderr = {}
    local cmd = { slop, '-f', slop_format }
    log.info('cmd is: ' .. table.concat(cmd, ' '))
    slop_jobid = job.start(cmd, {
        on_stdout = function(_, data)
            for _, v in ipairs(data) do
                table.insert(stdout, v)
            end
        end,
        on_stderr = function(_, data)
            for _, v in ipairs(data) do
                table.insert(stderr, v)
            end
        end,
        on_exit = function(_, code)
            slop_jobid = -1
            if code ~= 0 then
                local err = table.concat(stderr, '\n')
                if code == 1 then
                    nt.notify('Region selection canceled.')
                else
                    log.error('select region failed: ' .. err)
                    nt.notify('Failed to select region: ' .. err)
                end
                if on_result then
                    on_result(nil)
                end
                return
            end
            local out = table.concat(stdout, '')
            local ok, data = pcall(vim.json.decode, out)
            if
                not ok
                or type(data) ~= 'table'
                or type(data.x) ~= 'number'
                or type(data.y) ~= 'number'
                or type(data.w) ~= 'number'
                or type(data.h) ~= 'number'
            then
                log.error('invalid region output: ' .. out)
                nt.notify('Failed to parse region: ' .. out)
                if on_result then
                    on_result(nil)
                end
                return
            end
            region = { x = data.x, y = data.y, w = data.w, h = data.h }
            log.info('region is: ' .. region_info())
            nt.notify('Region selected: ' .. region_info())
            if on_result then
                on_result(vim.deepcopy(region))
            end
        end,
        env = env,
    })
    if slop_jobid <= 0 then
        slop_jobid = -1
        nt.notify('Failed to start region selector: ' .. slop)
        if on_result then
            on_result(nil)
        end
    end
end

function M.clear_region()
    region = nil
    log.info('region cleared')
end

function M.get_region()
    return region and vim.deepcopy(region) or nil
end

function M.start()
    if jobid > 0 then
        return nt.notify('previous recording has not finished!')
    end
    if region_enabled() then
        local w, h = even_size(region)
        if w <= 0 or h <= 0 then
            return nt.notify('selected region is too small to record!')
        end
    end
    local dir = vim.fs.normalize(target_dir)
    if vim.fn.isdirectory(dir) == 0 then
        if auto_create_target_dir then
            vim.api.nvim_echo({
                -- yes: create and start recording
                -- other: cancel recording screen
                {
                    'target_dir:"' .. dir .. '" does not exist, create target_dir?  Yes/No',
                    'WarningMsg',
                },
            }, false, {})
            local c = vim.fn.getchar()
            -- clear cmdline text
            vim.cmd.mode()
            if c == 121 then
                if not creaet_dir(dir) then
                    vim.api.nvim_echo({
                        { 'failed to create target_dir', 'ModeMsg' },
                    }, false, {})
                    return
                end
            else
                vim.api.nvim_echo({
                    { 'canceled!', 'ModeMsg' },
                }, false, {})
                return
            end
        else
            vim.api.nvim_echo({
                {
                    'target_dir:"' .. dir .. '" does not exist.',
                    'ModeMsg',
                },
            }, false, {})
            return
        end
    end
    local cmd = { command }
    append_input_args(cmd)
    table.insert(cmd, dir .. '/' .. get_output_file_name() .. '.mp4')
    log.info('cmd is: ' .. table.concat(cmd, ' '))
    jobid = job.start(cmd, {
        on_stderr = function(id, data)
            for _, v in ipairs(data) do
                log.error(v)
            end
        end,
        on_stdout = function(id, data)
            for _, v in ipairs(data) do
                log.info(v)
            end
        end,
        on_exit = function(id, data, single)
            log.info(string.format('job exit with: code %s single %s', data, single))
            if data == 0 and single == 0 then
                nt.notify('Recording completed')
            else
                nt.notify('Failed to record')
            end
            jobid = -1
        end,
        env = env,
    })
    if jobid > 0 then
        if region_enabled() then
            nt.notify('Start recording region: ' .. region_info())
        else
            nt.notify('Start recording.')
        end
    end
end

function M.stop()
    if jobid > 0 then
        job.send(jobid, 'q')
    end
end

--- Select a screen region and start recording it immediately.
function M.start_region()
    if jobid > 0 then
        return nt.notify('previous recording has not finished!')
    end
    M.select_region(function(r)
        if r then
            M.start()
        end
    end)
end

function M.setup(opt)
    opt = opt or {}

    target_dir = opt.target_dir or target_dir
    auto_create_target_dir = opt.auto_create_target_dir or auto_create_target_dir
    command = opt.command or command
    argvs = opt.argvs or argvs
    env = opt.env
    slop = opt.slop or slop
    slop_format = opt.slop_format or slop_format
end

return M

