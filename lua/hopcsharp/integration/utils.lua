local hopcsharp = require('hopcsharp')
local database = require('hopcsharp.database')
local query = require('hopcsharp.database.query')

local M = {}

local get = function(hop_callback)
    local items = {}
    hop_callback({
        callback = function(i)
            items = i
        end
    })
    return items
end

M.__get_hoppable_implementations = function()
    return get(hopcsharp.hop_to_implementation)
end

M.__get_hoppable_definitions = function()
    return get(hopcsharp.hop_to_definition)
end

M.__get_hoppable_references = function()
    return get(hopcsharp.hop_to_reference)
end

M.__get_all_indexed_files = function()
    local items = database.__get_db():eval([[ SELECT id, path FROM files ]])

    if type(items) ~= 'table' then
        items = {}
    end

    return items
end

M.__get_indexed_files_by_name_glob = function(name)
    local items = database.__get_db():eval(query.get_indexed_files_by_name_glob(name))

    if type(items) ~= 'table' then
        items = {}
    end

    return items
end

return M
