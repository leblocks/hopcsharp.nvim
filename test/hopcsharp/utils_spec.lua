local utils = require('hopcsharp.utils')

describe('hopcsharp.utils', function()
    it('__contains - happy path', function()
        local dummy = { 'banana', 'apple' }
        assert(utils.__contains(dummy, 'apple'))
        assert(not utils.__contains(dummy, 'meow'))
    end)

    it('__contains - nill entries', function()
        assert(not utils.__contains(nil, 'apple'))
    end)

    it('__find_first - no element', function()
        local dummy = {
            { name = 'test1' },
            { name = 'test2' },
            { name = 'test3' },
        }

        assert(utils.__find_first(dummy, 'name', 'test4') == nil)
    end)

    it('__find_first - happy path', function()
        local dummy = {
            { name = 'test1' },
            { name = 'test2' },
            { name = 'test3' },
        }

        local result = utils.__find_first(dummy, 'name', 'test3')
        assert(result ~= nil)
        assert(result.name == 'test3')
    end)

    it('__find_first - nil table', function()
        local result = utils.__find_first(nil, 'name', 'test3')
        assert(result == nil)
    end)

    it('__find_table - nil table', function()
        local result = utils.__find_table(nil, 'name', 'test')
        assert(result ~= nil)
        assert(#result == 0)
    end)

    it('__find_table - empty result', function()
        local dummy = {
            { name = 'test1' },
            { name = 'test2' },
            { name = 'test3' },
        }

        local result = utils.__find_table(dummy, 'name', 'test6')
        assert(result ~= nil)
        assert(#result == 0)
    end)

    it('__find_table - multiple matches', function()
        local dummy = {
            { name = 'test1' },
            { name = 'test2' },
            { name = 'test1' },
        }

        local result = utils.__find_table(dummy, 'name', 'test1')
        assert(result ~= nil)
        assert(#result == 2)
        assert(result[1].name == 'test1')
        assert(result[2].name == 'test1')
    end)

    it('__trim_spaces', function()
        assert('test1' == utils.__trim_spaces('test 1'))
        assert('test1' == utils.__trim_spaces('t est    1'))
        assert('test1' == utils.__trim_spaces('t est    1     '))
        assert('test1' == utils.__trim_spaces(' t est    1     '))
        assert('test1' == utils.__trim_spaces(' t e s t  1     '))
    end)

    it('__block_on_processing - stops on processing', function()
        vim.g.hopcsharp_processing = true

        local called = false
        utils.__block_on_processing(function()
            called = true
        end)

        assert(not called)

        -- restore global value
        vim.g.hopcsharp_processing = false
    end)

    it('__block_on_processing - returns result', function()
        vim.g.hopcsharp_processing = false
        local called = false
        local result = utils.__block_on_processing(function()
            called = true
            return 42
        end)

        assert(called)
        assert(result == 42)
    end)

    it('__scheduled_iteration - empty table', function()
        local called = false
        utils.__scheduled_iteration({}, function(_, _, _)
            called = true
        end)
        assert(not called)
    end)

    it('__scheduled_iteration - nil', function()
        local called = false
        utils.__scheduled_iteration(nil, function(_, _, _)
            called = true
        end)
        assert(not called)
    end)

    it('__scheduled_iteration - happy path', function()
        local entries = {
            'test',
            'test1',
            'test2',
            'test3',
        }

        local call_count = 0

        utils.__scheduled_iteration(entries, function(i, item, items)
            assert(items[i] == item)
            assert(entries[i] == item)
            assert(#items == #entries)
            call_count = call_count + 1
        end)

        vim.wait(1000, function()
            return call_count == #entries
        end)

        assert(call_count == #entries)
    end)

    it('__escape_ansi - escapes correctly', function()
        local tests = {
            {
                expected_output = 'processed 100/10188 of files',
                input = '^[[?9001h^[[?1004h^[[?25l^[[2J^[[m^[[H^[[?25hprocessed 100/10188 of files',
            },
            {
                expected_output = 'processed 100/448 of files',
                input = '^[[?9001h^[[?1004h^[[?25l^[[2J^[[m^[[H^[[?25hprocessed 100/448 of files',
            },
            {
                expected_output = 'processed 400/448 of files',
                input = 'processed 400/448 of files^[[?9001l^[[?1004l',
            },
            {
                expected_output = 'hopcsharp: "processed 100/10188 of files processed 100/10188 of files',
                input = 'hopcsharp: \27[?9001h\27[?1004h\27[?25l\27[2J\27[m\27[H\27['
                    .. '?25h"processed 100/10188 of files processed 100/10188 of files',
            },
        }

        for _, test in ipairs(tests) do
            assert(test.expected_output, utils.__escape_ansi(test.input))
        end
    end)

    it('__escape_ansi - does not escapes regular string', function()
        assert('test' == utils.__escape_ansi('test'))
    end)

    it('__group - empty or null entries', function()
        assert(#utils.__group({}, 0) == 0)
        assert(#utils.__group(nil, 0) == 0)
    end)

    it('__group - negative length', function()
        local entries = { 1, 2, 3, 4, 5 }
        local groups = utils.__group(entries, -1)
        assert(#groups == 1)
        assert(#groups[1] == #entries)
    end)

    it('__group - length is larger than entries size', function()
        local entries = { 1, 2, 3, 4, 5 }
        local groups = utils.__group(entries, 10000000000)
        assert(#groups == 1)
        assert(#groups[1] == #entries)
    end)

    it('__group - length is equal to entries size', function()
        local entries = { 1, 2, 3, 4, 5 }
        local groups = utils.__group(entries, #entries)
        assert(#groups == 1)
        assert(#groups[1] == #entries)
    end)

    it('__group - happy flow', function()
        local entries = { 1, 2, 3, 4, 5 }
        local groups = utils.__group(entries, 2)
        assert(#groups[1] == 2)
        assert(groups[1][1] == 1)
        assert(groups[1][2] == 2)
        assert(#groups[2] == 2)
        assert(groups[2][1] == 3)
        assert(groups[2][2] == 4)
        assert(#groups[3] == 1)
        assert(groups[3][1] == 5)
    end)

    it('__group - happy flow - length 1', function()
        local entries = { 1, 2, 3, 4, 5 }
        local groups = utils.__group(entries, 1)
        assert(#groups == #entries)
        assert(#groups[1] == 1)
        assert(groups[1][1] == 1)
        assert(#groups[2] == 1)
        assert(groups[2][1] == 2)
        assert(#groups[3] == 1)
        assert(groups[3][1] == 3)
        assert(#groups[4] == 1)
        assert(groups[4][1] == 4)
        assert(#groups[5] == 1)
        assert(groups[5][1] == 5)
    end)

    it('__scheduled_iteration_with_wait - happy', function()
        local entries = { 1, 2, 3, 4, 5 }
        local counter_for_assertion = 1
        utils.__scheduled_iteration_with_wait(entries, function(counter, item, items)
            assert(entries[counter] == item)

            for i = 1, #entries do
                assert(entries[i] == items[i])
            end

            assert(counter == counter_for_assertion)
            counter_for_assertion = counter_for_assertion + 1
        end, 100000)
    end)

    it('__scheduled_iteration_with_wait - empty', function()
        local entries = {}
        local visited = false
        utils.__scheduled_iteration_with_wait(entries, function(counter, item, items)
            visited = true
        end, 100000)
        assert(not visited)
    end)

    it('__scheduled_iteration_with_wait - null', function()
        local visited = false
        utils.__scheduled_iteration_with_wait(nil, function(counter, item, items)
            visited = true
        end, 100000)
        assert(not visited)
    end)
end)
