local database = require('hopcsharp.database')
local query = require('hopcsharp.database.query')

describe('query', function()
    it('can invoke get_definition_by_name query', function()
        local db = database.__get_db()
        assert(db:eval(query.get_definition_by_name('test')))
    end)

    it('can invoke get_definition_by_name_and_type query', function()
        local db = database.__get_db()
        assert(db:eval(query.get_definition_by_name_and_type('name', 2)))
    end)

    it('can invoke get_definition_by_type query', function()
        local db = database.__get_db()
        assert(db:eval(query.get_definition_by_type, { type = 23 }))
    end)

    it('can invoke get_implementations_by_name query', function()
        local db = database.__get_db()
        assert(db:eval(query.get_implementations_by_name('test')))
    end)

    it('can invoke get_attributes query', function()
        local db = database.__get_db()
        assert(db:eval(query.get_attributes))
    end)

    it('can invoke get_method_implementation_by_parent_name_and_method_name', function()
        local db = database.__get_db()
        assert(
            db:eval(
                query.get_method_implementation_by_parent_name_and_method_name,
                { parent_type_name = 'Bar', method_name = 'Foo' }
            )
        )
    end)

    it('can invoke get_all_parent_types query', function()
        local db = database.__get_db()
        assert(db:eval(query.get_all_parent_types, { type = 'test' }))
    end)

    it('can invoke get_all_child_types query', function()
        local db = database.__get_db()
        assert(db:eval(query.get_all_child_types, { type = 'test' }))
    end)

    it('can invoke get_reference_by_name', function()
        local db = database.__get_db()
        assert(db:eval(query.get_reference_by_name('test')))
    end)

    it('can invoke get_reference_by_name_and_type', function()
        local db = database.__get_db()
        assert(db:eval(query.get_reference_by_name_and_type('test', 23)))
    end)

    it('can invoke get_reference_by_name_and_current_namespace', function()
        local db = database.__get_db()
        assert(db:eval(query.get_reference_by_name_and_current_namespace('test', { 'System' })))
    end)

    it('can invoke get_definition_by_name_and_usings', function()
        local db = database.__get_db()
        assert(db:eval(query.get_definition_by_name_and_usings('test', { 'Test.One', 'Test.Two' })))
    end)

    it('can invoke get_definition_by_name_type_and_namespace', function()
        local db = database.__get_db()
        assert(db:eval(query.get_definition_by_name_type_and_namespace('test', 2, { 'Test.One', 'Test.Two' })))
    end)

    it('can invoke get_indexed_files_by_name_glob', function()
        local db = database.__get_db()
        assert(db:eval(query.get_indexed_files_by_name_glob('test')))
    end)
end)
