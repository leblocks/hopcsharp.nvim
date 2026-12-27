local hopcsharp = require('hopcsharp')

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

return M
