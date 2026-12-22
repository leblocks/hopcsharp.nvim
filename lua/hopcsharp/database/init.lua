local sqlite = require('sqlite.db')
local config = require('hopcsharp.config')
local db_utils = require('hopcsharp.database.utils')
local wrapper = require('hopcsharp.database.wrapper')

local M = {}

local _db = nil

local function get_database_uri()
    local folder_path = config.__get_config().database.folder_path
    return vim.fs.joinpath(folder_path, db_utils.__get_db_file_name(vim.fn.getcwd()))
end

---@return sqlite_db @Main sqlite.lua object.
M.__init_db = function()
    return sqlite({
        uri = get_database_uri(),
        parse_history = {
            id = true,
            commit_hash = 'text',
        },
        files = {
            id = true,
            path = { type = 'text', unique = true },
        },
        usings = {
            id = true,
            path_id = { type = 'integer', reference = 'files.id' },
            namespace = 'text',
        },
        namespaces = {
            id = true,
            path_id = { type = 'integer', reference = 'files.id' },
            name = { type = 'text', unqiue = true },
        },
        definitions = {
            path_id = { type = 'integer', reference = 'files.id' },
            namespace_id = { type = 'integer', reference = 'namespaces.id' },
            type = 'integer',
            name = 'text',
            row = 'integer',
            column = 'integer',
        },
        inheritance = {
            path_id = { type = 'integer', reference = 'files.id' },
            namespace_id = { type = 'integer', reference = 'namespaces.id' },
            name = 'text',
            base = 'text',
        },
        reference = {
            path_id = { type = 'integer', reference = 'files.id' },
            namespace_id = { type = 'integer', reference = 'namespaces.id' },
            type = 'integer',
            name = 'text',
            row = 'integer',
            column = 'integer',
        },
        opts = {
            keep_open = true,
        },
    })
end

---@return sqlite_db @Main sqlite.lua object.
M.__get_unwrapped_db = function()
    if _db ~= nil then
        return _db
    end

    _db = M.__init_db()

    -- add empty namespace
    _db:insert('namespaces', { name = 'n\\a' })

    -- dumb performance optimizations
    _db:execute('PRAGMA cache_size = -131072') -- 128MB cache
    _db:execute('PRAGMA journal_mode = OFF')
    _db:execute('PRAGMA synchronous = OFF')
    _db:execute('PRAGMA page_size = 8192')
    _db:execute('PRAGMA mmap_size = 1073741824') -- 1GB mmap
    _db:execute('PRAGMA temp_store = MEMORY')
    _db:execute('PRAGMA optimize')

    return _db
end

---@return HopcsharpDatabaseWrapper object
M.__get_db = function()
    return wrapper.__get_wrapper(M.__get_unwrapped_db())
end

M.__create_indexes = function()
    local db = M.__get_db()
    db:eval('CREATE INDEX IF NOT EXISTS idx_definitions_name_type ON definitions(name, type);')
    db:eval('CREATE INDEX IF NOT EXISTS idx_inheritance_name ON inheritance(name);')
    db:eval('CREATE INDEX IF NOT EXISTS idx_inheritance_base ON inheritance(base);')
    db:eval('CREATE INDEX IF NOT EXISTS idx_reference_name_type ON reference(name, type);')
    db:eval('CREATE INDEX IF NOT EXISTS idx_usings_path_id ON usings(path_id);')
end

M.__drop_db = function()
    local db = M.__get_db()
    db:eval('DROP INDEX IF EXISTS idx_definitions_name_type;')
    db:eval('DROP INDEX IF EXISTS idx_inheritance_name;')
    db:eval('DROP INDEX IF EXISTS idx_inheritance_base;')
    db:eval('DROP INDEX IF EXISTS idx_reference_name_type;')
    db:eval('DROP INDEX IF EXISTS idx_usings_path_id;')
    db:eval('delete from definitions')
    db:eval('delete from inheritance')
    db:eval('delete from reference')
    db:eval('delete from namespaces')
    db:eval('delete from usings')
    db:eval('delete from files')
    db:eval('vacuum')
end

M.__drop_by_path = function(path)
    if path == nil or #path == 0 then
        return
    end

    local db = M.__get_db()
    local files = db:select('files', { where = { path = path } })

    if type(files) ~= 'table' then
        return
    end

    if #files == 0 then
        return
    end

    local ids = {}
    for _, file in ipairs(files) do
        table.insert(ids, file.id)
    end

    db:delete('files', { where = { id = ids } })
    db:delete('namespaces', { where = { path_id = ids } })
    db:delete('usings', { where = { path_id = ids } })
    db:delete('reference', { where = { path_id = ids } })
    db:delete('inheritance', { where = { path_id = ids } })
    db:delete('definitions', { where = { path_id = ids } })
    db:eval('vacuum')
end

return M
