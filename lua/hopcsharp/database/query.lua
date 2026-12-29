local M = {}

M.get_definition_by_name = function(name)
    local query = [[
        SELECT
            d.name,
            f.path,
            d.row,
            d.column,
            d.type,
            n.name AS namespace
        FROM definitions d
        JOIN files f on f.id = d.path_id
        JOIN namespaces n on n.id = d.namespace_id
        WHERE d.name = '%s' OR d.name GLOB '%s'
        ORDER BY
            n.name ASC,
            f.path ASC
    ]]

    -- using GLOB to make use of indexes
    return string.format(query, name, name .. '<*>')
end

M.get_definition_by_name_and_type = function(name, type)
    local query = [[
        SELECT
            d.name,
            f.path,
            d.row,
            d.column,
            d.type,
            n.name AS namespace
        FROM definitions d
        JOIN files f on f.id = d.path_id
        JOIN namespaces n on n.id = d.namespace_id
        WHERE (d.name = '%s' OR d.name GLOB '%s'  OR d.name GLOB '%s')
            AND d.type = %s
        ORDER BY
            d.name ASC,
            n.name ASC,
            f.path ASC
    ]]

    -- using GLOB to make use of indexes
    return string.format(query, name, name .. 'Attribute', name .. '<*>', type)
end

M.get_all_definitions = [[
    SELECT
        d.name,
        f.path,
        d.row,
        d.column,
        d.type,
        n.name AS namespace
    FROM definitions d
    JOIN files f on f.id = d.path_id
    JOIN namespaces n on n.id = d.namespace_id
    ORDER BY
        d.name ASC,
        n.name ASC,
        f.path ASC
]]

M.get_definition_by_type = [[
    SELECT
        d.name,
        f.path,
        d.row,
        d.column,
        d.type,
        n.name AS namespace
    FROM definitions d
    JOIN files f on f.id = d.path_id
    JOIN namespaces n on n.id = d.namespace_id
    WHERE d.type = :type
    ORDER BY
        d.name ASC,
        n.name ASC,
        f.path ASC
]]

M.get_definition_by_name_and_usings = function(name, usings)
    local query = [[
        SELECT
            d.name,
            f.path,
            d.row,
            d.column,
            d.type,
            n.name AS namespace
        FROM definitions d
        JOIN files f on f.id = d.path_id
        JOIN namespaces n on n.id = d.namespace_id
        WHERE (d.name = '%s' OR d.name GLOB '%s') AND n.name IN (%s)
        ORDER BY
            n.name ASC,
            f.path ASC
    ]]

    for i, using in ipairs(usings) do
        usings[i] = '"' .. using .. '"'
    end

    return string.format(query, name, name .. '<*>', table.concat(usings, ','))
end

M.get_definition_by_name_type_and_namespace = function(name, type, namespaces)
    local query = [[
        SELECT
            d.name,
            f.path,
            d.row,
            d.column,
            d.type,
            n.name AS namespace
        FROM definitions d
        JOIN files f on f.id = d.path_id
        JOIN namespaces n on n.id = d.namespace_id
        WHERE (d.name = '%s' OR d.name GLOB '%s') AND n.name IN (%s)
            %s -- this one is optional
        ORDER BY
            n.name ASC,
            f.path ASC
    ]]

    for i, namespace in ipairs(namespaces) do
        namespaces[i] = '"' .. namespace .. '"'
    end

    if type then
        type = 'AND d.type = ' .. type
    else
        type = ' '
    end

    return string.format(query, name, name .. '<*>', table.concat(namespaces, ','), type)
end

M.get_attributes = [[
    SELECT
        d.name,
        f.path,
        d.row,
        d.column,
        d.type,
        n.name AS namespace
    FROM definitions d
    JOIN files f on f.id = d.path_id
    JOIN namespaces n on n.id = d.namespace_id
    WHERE d.type = 1 AND d.name like '%Attribute'
    ORDER BY
        d.name ASC,
        n.name ASC,
        f.path ASC
]]

-- have to add distinct here to avoid listing
-- classes that has the same name as :name but are not
-- implementing anything
M.get_implementations_by_name = function(name)
    local query = [[
        SELECT DISTINCT
            d.name,
            f.path,
            d.row,
            d.column,
            d.type,
            n.name AS namespace
        FROM inheritance i
        JOIN definitions d on d.name = i.name
        JOIN files f on f.id = d.path_id
        JOIN namespaces n on n.id = d.namespace_id
        WHERE (i.base = '%s' OR i.base GLOB '%s')
            AND d.type <> 7 -- filter constructors
            AND d.type <> 6 -- filter methods
        ORDER BY
            d.name ASC,
            n.name ASC,
            f.path ASC
    ]]

    return string.format(query, name, name .. '<*>')
end

-- this is kind of a hack here
-- we get implementaiton defentions from definitions table
-- and after that self join on itself by file id to get
-- method definitions in those types, assumption here is that
-- method with the same name as defined in a base class
-- most certainly will be in the same file as class implementations
-- I hope it is somewhat clear
M.get_method_implementation_by_parent_name_and_method_name = [[
    SELECT DISTINCT
        md.name,
        f.path,
        md.row,
        md.column,
        md.type,
        n.name AS namespace
    FROM inheritance i
    JOIN definitions d on d.name = i.name
    JOIN files f on f.id = d.path_id
    JOIN definitions md on md.path_id = d.path_id
    JOIN namespaces n on n.id = d.namespace_id
    WHERE md.name = :method_name
        AND i.base = :parent_type_name
        AND d.type <> 7 -- filter constructors
        AND md.type = 6 -- keep only methods
    ORDER BY
        md.name ASC,
        n.name ASC,
        f.path ASC
]]

M.get_all_parent_types = [[
    WITH RECURSIVE parents(name, base) AS (
        SELECT i.name, i.base FROM inheritance i WHERE i.name = :type
        UNION
        SELECT i.name, i.base FROM parents p
        JOIN inheritance i ON p.base = i.name
        LIMIT 1000 -- limit stuff in case something goes wrong
    )
    SELECT DISTINCT name, base FROM parents WHERE base <> name;
]]

M.get_all_child_types = [[
    WITH RECURSIVE children(name, base) AS (
        SELECT i.name, i.base FROM inheritance i WHERE i.base = :type
        UNION
        SELECT i.name, i.base FROM children c
        JOIN inheritance i ON c.name = i.base
        LIMIT 1000 -- limit stuff in case something goes wrong
    )
    SELECT DISTINCT name, base FROM children WHERE base <> name;
]]

M.get_reference_by_name = function(name)
    local query = [[
        SELECT
            r.name,
            f.path,
            r.row,
            r.column,
            r.type,
            n.name AS namespace
        FROM reference r
        JOIN files f on f.id = r.path_id
        JOIN namespaces n on n.id = r.namespace_id
        WHERE (r.name = '%s' OR r.name GLOB '%s' OR r.name || 'Attribute' = '%s')
        ORDER BY
            r.name ASC,
            n.name ASC,
            f.path ASC
    ]]
    return string.format(query, name, name .. '<*>', name)
end

M.get_reference_by_name_and_current_namespace = function(name, namespaces)
    local query = [[
        SELECT DISTINCT
            r.name,
            f.path,
            r.row,
            r.column,
            r.type,
            n.name AS namespace
        FROM reference r
        JOIN files f on f.id = r.path_id
        JOIN namespaces n on n.id = r.namespace_id
        LEFT JOIN usings u on f.id = u.path_id -- fix for file with no usings
        WHERE (r.name = '%s' OR r.name GLOB '%s' OR r.name || 'Attribute' = '%s')
            -- or we have using with that namespace
            -- or we are in the same namespace
            -- or there are references in a nested namespaces
            AND ((u.namespace IN (%s)) OR (n.name IN (%s)) OR (n.name GLOB %s))
        ORDER BY
            r.name ASC,
            n.name ASC,
            f.path ASC
    ]]

    -- namespace 'starts with' GLOB to check nested namespaces
    local nested_namespaces_glob = "'" .. namespaces[1] .. ".*'"

    for i, namespace in ipairs(namespaces) do
        namespaces[i] = '"' .. namespace .. '"'
    end

    local namespace_string = table.concat(namespaces, ',')

    return string.format(query, name, name .. '<*>', name, namespace_string, namespace_string, nested_namespaces_glob)
end

M.get_reference_by_name_and_type = function(name, type)
    local query = [[
        SELECT
            r.name,
            f.path,
            r.row,
            r.column,
            r.type,
            n.name AS namespace
        FROM reference r
        JOIN files f on f.id = r.path_id
        JOIN namespaces n on n.id = r.namespace_id
        WHERE (r.name = '%s' OR r.name GLOB '%s') AND r.type = %s
        ORDER BY
            r.name ASC,
            n.name ASC,
            f.path ASC
    ]]

    return string.format(query, name, name .. '<*>', type)
end

M.get_indexed_files_by_name_glob = function(name)
    local query = [[
        SELECT f.id, f.path
        FROM files f
        WHERE f.path GLOB '*%s*'
        ORDER BY f.path ASC
    ]]

    return string.format(query, name)
end

return M
