local ok, _ = pcall(require, 'fzf-lua')
if not ok then
    error("treetags.pickers.fzf was required but 'fzf-lua' plugin was not found")
end

local hopcsharp = require('hopcsharp')
local db_utils = require('hopcsharp.database.utils')
local FzfLuaPickerBuilder = require('hopcsharp.integration.fzf.builder')

-- TODO move to utils
local hoppable_implementations = function()
    local items = {}
    hopcsharp.hop_to_implementation({
        callback = function(i)
            items = i
        end
    })
    return items
end

local hoppable_definitions = function()
    local items = {}
    hopcsharp.hop_to_definition({
        callback = function(i)
            items = i
        end
    })
    return items
end

local hoppable_references = function()
    local items = {}
    hopcsharp.hop_to_definition({
        callback = function(i)
            items = i
        end
    })
    return items
end

local function parse_entry(entry, items)
    local id = nil

    -- lookup id of the item in items
    for part in string.gmatch(entry, '%[(%d+)%]') do
        id = tonumber(part)
    end

    local item = items[id]

    return item.path, item.row + 1, item.column + 1, item.type, item.namespace
end

local format_entry = function(i, entry)
    local type_name = db_utils.get_type_name(entry.type)
    return string.format('%-50s %-20s %-30s [%s]', entry.name, type_name, entry.namespace, i)
end

-- TODO
return {
    hopcsharp_all_definitions      = function() end,
    hopcsharp_all_definitions_live = function() end,
    hopcsharp_all_files            = function() end,
    hopcsharp_all_files_live       = function() end,

    hopcsharp_goto_reference       = function()
        local cword = vim.fn.expand('<cword>')
        local references = hoppable_references()
        local picker = FzfLuaPickerBuilder:new()
            :with_items_provider(function() return references end)
            :with_entry_parser(parse_entry)
            :with_formatter(format_entry)
            :with_prompt(string.format('References (%s) > ', cword))
            :build()
        picker()
    end,

    hopcsharp_goto_definition      = function()
        local cword = vim.fn.expand('<cword>')
        local definitions = hoppable_definitions()
        local picker = FzfLuaPickerBuilder:new()
            :with_items_provider(function() return definitions end)
            :with_entry_parser(parse_entry)
            :with_formatter(format_entry)
            :with_prompt(string.format('Definitions (%s) > ', cword))
            :build()
        picker()
    end,

    hopcsharp_goto_implementation  = function()
        local cword = vim.fn.expand('<cword>')
        local implementations = hoppable_implementations()
        local picker = FzfLuaPickerBuilder:new()
            :with_items_provider(function() return implementations end)
            :with_entry_parser(parse_entry)
            :with_formatter(format_entry)
            :with_prompt(string.format('Implementations (%s) > ', cword))
            :build()
        picker()
    end,
}
