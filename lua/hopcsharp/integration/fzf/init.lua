local ok, _ = pcall(require, 'fzf-lua')
if not ok then
    error("treetags.pickers.fzf was required but 'fzf-lua' plugin was not found")
end

local db_utils = require('hopcsharp.database.utils')
local utils = require('hopcsharp.integration.utils')
local FzfLuaPickerBuilder = require('hopcsharp.integration.fzf.builder')

local function parse_entry(entry, items)
    local id = nil

    -- lookup id of the item in items
    for part in string.gmatch(entry, '%[(%d+)%]') do
        id = tonumber(part)
    end

    local item = items[id]

    return item.path, item.row + 1, item.column + 1, item.type, item.namespace
end

local format_definition_entry = function(i, entry)
    local type_name = db_utils.get_type_name(entry.type)
    return string.format('%-50s %-20s %-30s [%s]', entry.name, type_name, entry.namespace, i)
end

local format_reference_entry = function(i, entry)
    local type_name = db_utils.get_reference_type_name(entry.type)
    return string.format('%-50s %-20s %-30s [%s]', entry.name, type_name, entry.namespace, i)
end

local function format_file_entry(_, entry)
    return entry.path
end

local function parse_file_entry(entry)
    return entry, 1, 1, '', entry
end

-- TODO
return {
    hopcsharp_all_definitions      = function() end,
    hopcsharp_all_definitions_live = function() end,

    hopcsharp_all_files            = FzfLuaPickerBuilder:new()
        :with_items_provider(utils.__get_all_indexed_files)
        :with_entry_parser(parse_file_entry)
        :with_formatter(format_file_entry)
        :with_prompt('Files > ')
        :build(),

    hopcsharp_all_files_live       = FzfLuaPickerBuilder:new()
        :with_items_provider(utils.__get_indexed_files_by_name_glob)
        :with_entry_parser(parse_file_entry)
        :with_formatter(format_file_entry)
        :with_prompt('Treefiles live > ')
        :build_toggleable_live(),

    hopcsharp_goto_reference       = function()
        local cword = vim.fn.expand('<cword>')
        local references = utils.__get_hoppable_references()
        local picker = FzfLuaPickerBuilder:new()
            :with_items_provider(function() return references end)
            :with_entry_parser(parse_entry)
            :with_formatter(format_reference_entry)
            :with_prompt(string.format('References (%s) > ', cword))
            :build()
        picker()
    end,

    hopcsharp_goto_definition      = function()
        local cword = vim.fn.expand('<cword>')
        local definitions = utils.__get_hoppable_definitions()
        local picker = FzfLuaPickerBuilder:new()
            :with_items_provider(function() return definitions end)
            :with_entry_parser(parse_entry)
            :with_formatter(format_definition_entry)
            :with_prompt(string.format('Definitions (%s) > ', cword))
            :build()
        picker()
    end,

    hopcsharp_goto_implementation  = function()
        local cword = vim.fn.expand('<cword>')
        local implementations = utils.__get_hoppable_implementations()
        local picker = FzfLuaPickerBuilder:new()
            :with_items_provider(function() return implementations end)
            :with_entry_parser(parse_entry)
            :with_formatter(format_definition_entry)
            :with_prompt(string.format('Implementations (%s) > ', cword))
            :build()
        picker()
    end,
}
