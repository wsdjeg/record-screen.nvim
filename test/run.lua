-- test/run.lua
-- Test runner using luaunit
-- Discovers and runs all *_spec.lua files in the test/ directory
-- Supports PATTERN filtering via _G.TEST_PATTERN

local lu = require('luaunit')

-- Discover test files
local test_files = {}

-- Determine the search pattern based on _G.TEST_PATTERN
local pattern = _G.TEST_PATTERN
-- luaunit collects every global whose name starts with 'test' (case
-- insensitive) as a test suite, so drop the helper global before running.
_G.TEST_PATTERN = nil
if pattern and pattern ~= '' then
    -- If pattern looks like a full path (contains / or \), use it directly
    if pattern:match('[/\\]') then
        table.insert(test_files, pattern)
    else
        -- Otherwise, search for files matching the pattern
        -- e.g., PATTERN=setup matches test/**/*setup*_spec.lua
        local found = vim.fn.glob('test/**/*' .. pattern .. '*_spec.lua', false, true)
        if type(found) == 'string' then
            if found ~= '' then
                table.insert(test_files, found)
            end
        elseif type(found) == 'table' then
            for _, f in ipairs(found) do
                table.insert(test_files, f)
            end
        end
    end
else
    -- No pattern: discover all *_spec.lua files
    local found = vim.fn.glob('test/**/*_spec.lua', false, true)
    if type(found) == 'string' then
        if found ~= '' then
            table.insert(test_files, found)
        end
    elseif type(found) == 'table' then
        for _, f in ipairs(found) do
            table.insert(test_files, f)
        end
    end
end

if #test_files == 0 then
    print('No test files found!')
    if pattern and pattern ~= '' then
        print('Pattern used: ' .. pattern)
    end
    os.exit(1)
end

print('Running ' .. #test_files .. ' test file(s):')
for _, f in ipairs(test_files) do
    print('  - ' .. f)
end
print('')

-- Load and run tests
local has_error = false

for _, file in ipairs(test_files) do
    print('Loading: ' .. file)
    local ok, err = pcall(dofile, file)
    if not ok then
        print('Error loading ' .. file .. ': ' .. tostring(err))
        has_error = true
    end
end

local exit_code = 0
if has_error then
    print('Errors occurred while loading test files.')
    exit_code = 1
else
    -- Run luaunit
    exit_code = lu.LuaUnit.run() or 0
end

-- Flush luacov stats when running with coverage (make coverage).
-- Must happen before os.exit, otherwise the stats file is never written.
if _G.__luacov_runner then
    pcall(_G.__luacov_runner.shutdown)
end

-- Exit with appropriate code
if exit_code ~= 0 then
    os.exit(exit_code)
end

