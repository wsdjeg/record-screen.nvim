# record-screen.nvim

record-screen.nvim is a Neovim screen recording plugin that uses [ffmpeg](https://www.ffmpeg.org/) command for screen recording, and [wslop](https://github.com/wsdjeg/wslop) (Windows) / [slop](https://github.com/naelstrof/slop) (Linux) for screen region selection.

[![Run Tests](https://github.com/wsdjeg/record-screen.nvim/actions/workflows/test.yml/badge.svg)](https://github.com/wsdjeg/record-screen.nvim/actions/workflows/test.yml)
[![GitHub License](https://img.shields.io/github/license/wsdjeg/record-screen.nvim)](LICENSE)
[![GitHub Issues or Pull Requests](https://img.shields.io/github/issues/wsdjeg/record-screen.nvim)](https://github.com/wsdjeg/record-screen.nvim/issues)
[![GitHub commit activity](https://img.shields.io/github/commit-activity/m/wsdjeg/record-screen.nvim)](https://github.com/wsdjeg/record-screen.nvim/commits/master/)
[![GitHub Release](https://img.shields.io/github/v/release/wsdjeg/record-screen.nvim)](https://github.com/wsdjeg/record-screen.nvim/releases)
[![luarocks](https://img.shields.io/luarocks/v/wsdjeg/record-screen.nvim)](https://luarocks.org/modules/wsdjeg/record-screen.nvim)

<!-- vim-markdown-toc GFM -->

- [Installation](#installation)
- [Setup](#setup)
- [Usage](#usage)
- [Region Selection](#region-selection)
- [Recording Example](#recording-example)
- [Debug](#debug)
- [Self-Promotion](#self-promotion)

<!-- vim-markdown-toc -->

## Installation

Using [nvim-plug](https://github.com/wsdjeg/nvim-plug)

```lua
require('plug').add({
    {
        'wsdjeg/record-screen.nvim',
        depends = {
            { 'wsdjeg/job.nvim' },
            { 'wsdjeg/notify.nvim' },
        },
        config = function()
            vim.keymap.set(
                'n',
                '<F8>',
                '<cmd>lua require("record-screen").start()<cr>',
                { silent = true }
            )
            vim.keymap.set(
                'n',
                '<F9>',
                '<cmd>lua require("record-screen").stop()<cr>',
                { silent = true }
            )
            vim.keymap.set(
                'n',
                '<F10>',
                '<cmd>lua require("record-screen").select_region()<cr>',
                { silent = true }
            )
        end,
    },
})
```

Using [luarocks](https://luarocks.org/)

```
luarocks install record-screen.nvim
```

## Setup

```lua
require('record-screen').setup({
    command = 'ffmpeg',
    argvs = { '-f', 'gdigrab', '-i', 'desktop', '-f', 'mp4' },
    -- defaul target_dir = vim.fn.stdpath('cache') .. '/record-screen.nvim'
    target_dir = 'D:/outputs',
    -- default is true
    auto_create_target_dir = true,
    -- default is nil
    env = {
        YOUR_CUSTOM_ENV = 'hello',
    },
    -- default is 'wslop.exe' on Windows, 'slop' on other platforms
    slop = 'wslop.exe',
    -- default is '{"x":%x,"y":%y,"w":%w,"h":%h}'
    slop_format = '{"x":%x,"y":%y,"w":%w,"h":%h}',
})
```

## Usage

| Function | Description |
| --- | --- |
| `require('record-screen').start()` | Start recording. Records the whole screen, or the selected region when one is set. |
| `require('record-screen').stop()` | Stop the current recording. |
| `require('record-screen').select_region()` | Select a screen region with `wslop` / `slop`. The selection is kept for the next recording. |
| `require('record-screen').start_region()` | Select a region and start recording it immediately. |
| `require('record-screen').clear_region()` | Forget the selected region, so `start()` records the whole screen again. |
| `require('record-screen').get_region()` | Return the selected region as `{ x = ..., y = ..., w = ..., h = ... }`, or `nil`. |

## Region Selection

On Windows the region selector is [wslop](https://github.com/wsdjeg/wslop).
Download `wslop.exe` from its releases page and make sure it is executable (for
example put it on your `PATH`, or set `slop = 'C:/path/to/wslop.exe'` in setup).
On Linux/macOS the selector is [slop](https://github.com/naelstrof/slop).

`wslop` prints the selection geometry as JSON:

```
wslop.exe -f '{"x":%x,"y":%y,"w":%w,"h":%h}'
{"x":100,"y":200,"w":800,"h":600}
```

The coordinates are physical pixels of the Windows virtual desktop. The plugin
passes them to `ffmpeg` as `gdigrab` options:

```
ffmpeg -f gdigrab -offset_x 100 -offset_y 200 -video_size 800x600 -i desktop \
    -pix_fmt yuv420p -f mp4 D:/outputs/2025-4-8-1-15-45.mp4
```

The selected width and height are rounded down to even numbers, because
`yuv420p` (and most other pixel formats) require even dimensions. Press `ESC`
(or right click) while selecting to cancel. The selected region is remembered
until `clear_region()` is called, so you can record the same area several times:

```lua
local rs = require('record-screen')

-- choose the region once
rs.select_region()
-- then record / stop the same region any number of times
rs.start()
rs.stop()
```

## Recording Example

https://github.com/user-attachments/assets/9fc2c7c2-e59b-4759-8cfe-991126bd95d3

## Debug

You can enable logger and install logger.nvim to debug this plugin:

```lua
require('plug').add({
    {
        'wsdjeg/record-screen.nvim',
        depends = {
            { 'wsdjeg/job.nvim' },
            { 'wsdjeg/notify.nvim' },
            {
                'wsdjeg/logger.nvim',
                config = function()
                    vim.keymap.set(
                        'n',
                        '<leader>hL',
                        '<cmd>lua require("logger").viewRuntimeLog()<cr>',
                        { silent = true }
                    )
                end,
            },
        },
        config = function()
            vim.keymap.set(
                'n',
                '<F8>',
                '<cmd>lua require("record-screen").start()<cr>',
                { silent = true }
            )
            vim.keymap.set(
                'n',
                '<F9>',
                '<cmd>lua require("record-screen").stop()<cr>',
                { silent = true }
            )
        end,
    },
})
```

and the runtime log is:

```
[ record-screen.nvim ] [01:15:45:587] [ Info  ] cmd is: { "ffmpeg", "-f", "gdigrab", "-i", "desktop", "-f", "mp4", "C:/Users/wsdjeg/Desktop/2025-4-8-1-15-45.mp4" }
[ record-screen.nvim ] [01:15:47:794] [ Info  ] job exit with: code 0 single 0
```



## Self-Promotion

Like this plugin? Star the repository on
GitHub.

Love this plugin? Follow [me](https://wsdjeg.net/) on
[GitHub](https://github.com/wsdjeg).

