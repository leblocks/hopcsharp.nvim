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

M.__init_database = function(incremental_parsing)
    vim.g.hopcsharp_processing = true
    local start = os.time()
    local buffer_size = config.__get_config().database.buffer_size
    local writer = BufferedWriter:new(database.__get_db(), buffer_size)
    local parse_timeout_ms = config.__get_config().database.parse_timeout_ms
    local drop_by_path_group_size = config.__get_config().database.drop_by_path_group_size
    local drop_by_path_timeout_ms = config.__get_config().database.drop_by_path_timeout_ms

    local files

    local last_commit = history.__get_last_parsed_commit()

    if incremental_parsing and last_commit ~= '' then
        local changed_files = parse.__get_changed_source_files()
        local groups = utils.__group(changed_files, drop_by_path_group_size)

        utils.__scheduled_iteration_with_wait(groups, function(_, group, _)
            debug.__log_debug('dropping batch of ' .. #group)
            database.__drop_by_path(group)
        end, drop_by_path_timeout_ms)

        -- 'd' filter out files that were deleted
        -- so we won't try to reparse those
        files = parse.__get_changed_source_files('d')
        debug.__log_debug('incremental parsing found ' .. #files .. ' files to process')
    else
        files = parse.__get_source_files()
        debug.__log_debug('full parsing found ' .. #files .. ' files to process')
        database.__drop_db()
    end

    vim.g._ts_force_sync_parsing = true
    utils.__scheduled_iteration_with_wait(files, function(counter, file, _)
        parse.__parse_file(file, writer)

        if counter % 100 == 0 then
            utils.__log(string.format('processed %s/%s of files', counter, #files))
        end

        if counter == #files then
            vim.g._ts_force_sync_parsing = false
            writer:flush()
            utils.__log('creating indexes')
            utils.__log(string.format('found %d definitions/references', writer.total_written))
            database.__create_indexes()
            -- store new entry in parsing history
            local current_commit = parse_utils.__get_commit_hash()
            history.__add_parse_history_entry(current_commit)

            vim.g.hopcsharp_processing = false

            local elapsed = os.difftime(os.time(), start)
            utils.__log('finished processing files ' .. elapsed .. 's elapsed')
        end
    end, parse_timeout_ms)
end

return M
