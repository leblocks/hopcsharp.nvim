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
        parse.__init_database_async(incremental_parsing)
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

return M
