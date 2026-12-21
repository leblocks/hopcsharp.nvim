-- parse repo and populate database

local utils = require('hopcsharp.utils')
local debug = require('hopcsharp.debug')
local parse = require('hopcsharp.parse')
local parse_utils = require('hopcsharp.parse.utils')
local config = require('hopcsharp.config')
local database = require('hopcsharp.database')
local history = require('hopcsharp.parse.history')
local BufferedWriter = require('hopcsharp.database.buffer')

local M = {}

-- TODO update tests and finish implementation
M.__init_database_async = function(incremental_parsing)
    vim.g.hopcsharp_processing = true

    local do_incremental = 'false'

    if incremental_parsing then
        do_incremental = 'true'
    end

    local command = {
        'nvim',
        '--headless',
        '-c',
        'lua require("hopcsharp.parse.database").__init_database_sync(' .. do_incremental .. ')',
        '-c',
        'qa',
    }

    local line_buffer = {}
    -- using table here, for quirks of different OS's
    -- to add different line separators
    local line_separators = { '\r\r', '\r' }

    local function flush_line_buffer()
        if #line_buffer > 0 then
            utils.__log(table.concat(line_buffer, ''))
            line_buffer = {}
        end
    end

    local on_stdout = function(_, data)
        for _, entry in ipairs(data) do
            if utils.__contains(line_separators, entry) then
                flush_line_buffer()
            else
                table.insert(line_buffer, entry)
            end
        end
    end

    local on_exit = function(_)
        flush_line_buffer()
        vim.g.hopcsharp_processing = false
    end

    -- spawn actual parsing in a separate instance of neovim
    vim.fn.jobstart(command, {
        cwd = vim.fn.getcwd(),
        on_stdout = on_stdout,
        on_exit = on_exit,
        pty = true,
        stdin = nil,
    })
end

M.__init_database_sync = function(incremental_parsing)
    local is_headless = #vim.api.nvim_list_uis() == 0
    if not is_headless then
        utils.__log('__init_database_sync must be executed in a headless mode')
        return
    end

    local start = os.time()
    -- TODO move to config
    local DROP_BY_PATH_GROUP_SIZE = 100
    vim.g._ts_force_sync_parsing = true

    local buffer_size = config.__get_config().database.buffer_size
    local writer = BufferedWriter:new(database.__get_db(), buffer_size)

    local files

    local last_commit = history.__get_last_parsed_commit()

    if incremental_parsing and last_commit ~= '' then
        local changed_files = parse.__get_changed_source_files()
        local grouped = utils.__group(changed_files, DROP_BY_PATH_GROUP_SIZE)

        for _, paths in ipairs(grouped) do
            debug.__log_debug('dropping batch of ' .. #paths)
            database.__drop_by_path(paths)
        end

        -- 'd' filter out files that were deleted
        -- so we won't try to reparse those
        files = parse.__get_changed_source_files('d')
        debug.__log_debug('incremental parsing found ' .. #files .. ' files to process')
    else
        files = parse.__get_source_files()
        debug.__log_debug('full parsing found ' .. #files .. ' files to process')
        -- drop existing schema
        database.__drop_db()
    end

    local counter = 0
    for _, file in ipairs(files) do
        parse.__parse_file(file, writer)
        counter = counter + 1

        if counter % 100 == 0 then
            utils.__log(string.format('processed %s/%s of files', counter, #files))
        end

        if counter == #files then
            writer:flush()
            utils.__log('creating indexes')
            utils.__log(string.format('found %d definitions/references', writer.total_written))
            database.__create_indexes()
            -- store new entry in parsing history
            local current_commit = parse_utils.__get_commit_hash()
            history.__add_parse_history_entry(current_commit)

            local elapsed = os.difftime(os.time(), start)
            utils.__log('finished processing files ' .. elapsed .. 's elapsed')
        end
    end
end

return M
