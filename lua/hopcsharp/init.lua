local utils = require('hopcsharp.utils')
local config = require('hopcsharp.config')
local hop = require('hopcsharp.hop')
local hierarchy = require('hopcsharp.hierarchy')
local database = require('hopcsharp.database')
local parse = require('hopcsharp.parse.database')

local M = {}

vim.g.hopcsharp_processing = false

---@param opts HopcsharpConfiguration Configuration object
M.setup = function(opts)
    config.__set_config(opts)
end

M.init_database = function(incremental_parsing)
    utils.__block_on_processing(function()
        parse.__init_database(incremental_parsing)
    end)
end

M.hop_to_definition = function(config_override)
    utils.__block_on_processing(function()
        hop.__hop_to_definition(config_override)
    end)
end

M.hop_to_implementation = function(config_override)
    utils.__block_on_processing(function()
        hop.__hop_to_implementation(config_override)
    end)
end

M.hop_to_reference = function(config_override)
    utils.__block_on_processing(function()
        hop.__hop_to_reference(config_override)
    end)
end

M.get_type_hierarchy = function()
    utils.__block_on_processing(function()
        hierarchy.__get_type_hierarchy()
    end)
end

---@return sqlite_db
M.get_db = function()
    return utils.__block_on_processing(function()
        return database.__get_db()
    end)
end

--- AGENT TODO docs
---Picker functions backed by the treetags index.
---@class HopcsharpPickers
---@field hopcsharp_all_definitions fun(): nil AGENT TODO
---@field hopcsharp_all_definitions_live fun(): nil AGENT TODO
---@field hopcsharp_all_files fun(): nil AGENT TODO
---@field hopcsharp_all_files_live fun(): nil AGENT TODO
---@field hopcsharp_goto_reference fun(): nil AGENT TODO
---@field hopcsharp_goto_definition fun(): nil AGENT TODO
---@field hopcsharp_goto_implementation fun(): nil AGENT TODO

--- AGENT TODO documentation
---Return the requested optional picker integration.
---@param picker_type '"fzf"'|'"telescope"'
---@return HopcsharpPickers
M.get_pickers = function(picker_type)
    if picker_type == 'fzf' then
        return require('hopcsharp.integration.fzf')
    elseif picker_type == 'telescope' then
        return require('hopcsharp.integration.telescope')
    else
        error(string.format("unknown hopcsharp picker '%s'; expected 'fzf' or 'telescope'", tostring(picker_type)))
    end
end

return M
