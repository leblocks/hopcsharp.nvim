# hopcsharp.nvim


Cached treesitter navigation on a big projects, an attempt to make navigation in large c# projects better

## Description

_hopcsharp_ is a lightweight code navigation tool inspired by [ctags](https://github.com/universal-ctags/ctags), built
for large C# projects. It uses [tree-sitter](https://tree-sitter.github.io/tree-sitter/) to quickly parse code and
store marks in a SQLite database for fast access, after that you can navigate freely in
code base using built in methods or writing queries on your own against sqlite database. Important to understand that this is
not an _LSP server_ this tool is intended for code navigation and read. It won't be as precise as full blown _LSP server_ but
it won't require you to compile code as well :) so basically any c# codebase can be opened and parsed with this plugin.

I hope that there will be people's interest and
contributions as well. I'll try to improve it little by little.

[![bvT1Q.gif](https://s12.gifyu.com/images/bvT1Q.gif)](https://gifyu.com/image/bvT1Q)

## How does it work?

_hopcsharp_ parses code base with help of tree-sitter and stores data on type locations \ definitions
in local sqlite database. This database provides data for navigation in code. __It won't be as precise as LSP__
but it provides a fast way with pretty good precision for navigation in a codebase.

## Requirements

* [sqlite.lua](https://github.com/kkharji/sqlite.lua)
    * _windows_ may require you to download sqlite dll and additional configuration, take a look at [installation](https://github.com/kkharji/sqlite.lua?tab=readme-ov-file#-installation)
    instructions.

* [fd](https://github.com/sharkdp/fd) to be on _PATH_
* _c_sharp_ tree-sitter grammer installed

## Installation

Using [packer.nvim](https://github.com/wbthomason/packer.nvim):

```lua
use({ 'leblocks/hopcsharp.nvim', requires = { { 'kkharji/sqlite.lua' } } })
```

## Quick Start

Optional configuration (all values shown are defaults):

```lua
require('hopcsharp').setup({
    hop = {
        jump_on_quickfix = false,
        filter_entry_under_cursor = true,
    },
    database = {
        folder_path = vim.fn.stdpath('state'),
        buffer_size = 10000,
        parse_timeout_ms = 600000,
        drop_by_path_group_size = 100,
        drop_by_path_timeout_ms = 10000,
    },
})
```

Example keybinding configuration:

```lua
local hopcsharp = require('hopcsharp')

-- database
vim.keymap.set('n', '<leader>hD', hopcsharp.init_database, { desc = 'hopcsharp: init database' })

-- navigation
vim.keymap.set('n', '<leader>hd', hopcsharp.hop_to_definition, { desc = 'hopcsharp: go to definition' })
vim.keymap.set('n', '<leader>hi', hopcsharp.hop_to_implementation, { desc = 'hopcsharp: go to implementation' })
vim.keymap.set('n', '<leader>hr', hopcsharp.hop_to_reference, { desc = 'hopcsharp: go to reference' })
vim.keymap.set('n', '<leader>ht', hopcsharp.get_type_hierarchy, { desc = 'hopcsharp: type hierarchy' })

-- fzf pickers (requires fzf-lua)
local pickers = require('hopcsharp.pickers.fzf')
vim.keymap.set('n', '<leader>hf', pickers.source_files, { desc = 'hopcsharp: find source files' })
vim.keymap.set('n', '<leader>ha', pickers.all_definitions, { desc = 'hopcsharp: all definitions' })
vim.keymap.set('n', '<leader>hc', pickers.class_definitions, { desc = 'hopcsharp: class definitions' })
vim.keymap.set('n', '<leader>hn', pickers.interface_definitions, { desc = 'hopcsharp: interface definitions' })
vim.keymap.set('n', '<leader>he', pickers.enum_definitions, { desc = 'hopcsharp: enum definitions' })
```

## API
This plugin exposes only a small set of functions, allowing you to build various interfaces and workflows on top of them.

### setup

```lua
require('hopcsharp').setup(opts)
```

Configures the plugin with the provided options. All fields are optional; only provided values will override the
defaults. See `:h hopcsharp.setup` for more details.

| Option | Type | Default | Description |
|---|---|---|---|
| `hop.jump_on_quickfix` | boolean | `false` | Immediately jump to first quickfix entry when multiple results are found |
| `hop.filter_entry_under_cursor` | boolean | `true` | Exclude an entry at the current cursor position from results |
| `database.folder_path` | string | `vim.fn.stdpath('state')` | Directory path where the SQLite database file is stored |
| `database.buffer_size` | number | `10000` | Number of entries to buffer before flushing to the database during init |
| `database.parse_timeout_ms` | number | `600000` | Timeout in milliseconds for parsing files during `init_database` |
| `database.drop_by_path_group_size` | number | `100` | Number of changed file paths dropped per batch during incremental parsing |
| `database.drop_by_path_timeout_ms` | number | `10000` | Timeout in milliseconds for dropping changed entries by path during incremental parsing |

### init_database

```lua
require('hopcsharp').init_database(incremental_parsing)
```

Initializes or updates the SQLite database in the current Neovim instance. While running, it sets
`vim.g.hopcsharp_processing` to `true` (blocking other `hopcsharp` calls) and processes files in scheduled batches
using `vim.wait` with the configured timeouts (`database.parse_timeout_ms`, and for incremental updates
`database.drop_by_path_group_size` and `database.drop_by_path_timeout_ms`). After parsing finishes, it creates
indexes, records the current git commit hash in `parse_history`, and resets `vim.g.hopcsharp_processing` to `false`.

Progress is logged every 100 files.

`incremental_parsing` is optional:

- `false` or omitted: drops existing database tables and indexes, then rebuilds the database from scratch using all
  `.cs` files found by `fd`
- `true`: drops database entries for files changed since the last parsed git commit, reindexes changed non-deleted
  files, and falls back to a full scan when no parse history exists yet

Example:

```lua
require('hopcsharp').init_database()
require('hopcsharp').init_database(true)
```

#### Running in headless mode

Because `init_database` runs in the calling Neovim instance and blocks until completion (or timeout), run it in a
separate headless Neovim process when doing an initial index of a large codebase, automating indexing from scripts/CI,
or when you want to keep your interactive editor session responsive:

```sh
# Full rebuild
nvim --headless -c "lua require('hopcsharp').init_database()" -c "qa"

# Incremental update
nvim --headless -c "lua require('hopcsharp').init_database(true)" -c "qa"
```

Run from the root of the C# project so `hopcsharp` resolves the matching database name for `getcwd()`. If you use
custom `setup()` options (such as a non-default `database.folder_path` or `database.parse_timeout_ms`), include your
`setup(...)` call before `init_database(...)` (or ensure your Neovim config loads it during headless startup). For
quick incremental updates on a small set of changed files, calling `require('hopcsharp').init_database(true)` directly
inside Neovim is usually fine.

### hop_to_definition

```lua
require('hopcsharp').hop_to_definition(config)
```

Opens new buffer or switches to existing one on a line and column where definition is defined. If it finds more than
one definition it will add those to quickfix list and will open it. See `:h hopcsharp.hop_to_definition` for more details.

### hop_to_implementation

```lua
require('hopcsharp').hop_to_implementation(config)
```

Opens new buffer or switches to existing one on a line and column where implementation is defined. If it finds more than
one implementation it will add those to quickfix list and will open it. See `:h hopcsharp.hop_to_definition` for more details.

### hop_to_reference

```lua
require('hopcsharp').hop_to_reference(config)
```

Opens new buffer or switches to existing one on a line and column where reference is defined. If it finds more than
one reference it will add those to quickfix list and will open it. See `:h hopcsharp.hop_to_reference` for more details.

### get_type_hierarchy

```lua
require('hopcsharp').get_type_hierarchy()
```

Opens read-only buffer with type hierarchy.

### get_db

```lua
require('hopcsharp').get_db()
```

Returns opened _[sqlite_db](https://github.com/kkharji/sqlite.lua/blob/50092d60feb242602d7578398c6eb53b4a8ffe7b/doc/sqlite.txt#L76)_ object, you can create custom flows querying it with SQL queries from lua. See `:h hopcsharp.get_db` for more details.

AGENT TODO mention that hopcsharp.pickers module will be depricated
AGENT TODO provide documentation for get_pickers method and supported telescope and fzf pickers
## FZF Pickers

hopcsharp ships with built-in [fzf-lua](https://github.com/ibhagwan/fzf-lua) pickers for browsing definitions and source files. Requires the `fzf-lua` plugin to be installed.

All pickers are available via `require('hopcsharp.pickers.fzf')`:

| Picker | Description |
|---|---|
| `source_files` | Browse all `.cs` source files in the database |
| `all_definitions` | Browse all definitions |
| `class_definitions` | Browse class definitions |
| `interface_definitions` | Browse interface definitions |
| `method_definitions` | Browse method definitions |
| `struct_definitions` | Browse struct definitions |
| `enum_definitions` | Browse enum definitions |
| `record_definitions` | Browse record definitions |
| `attribute_definitions` | Browse attribute definitions |

See `:h hopcsharp-fzf-pickers` for more details.
