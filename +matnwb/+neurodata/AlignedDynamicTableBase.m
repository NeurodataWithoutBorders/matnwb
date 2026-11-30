classdef (Abstract) AlignedDynamicTableBase < matnwb.neurodata.DynamicTableBase
% AlignedDynamicTableBase - Non-generated base class for AlignedDynamicTable.
%
% This class owns custom behavior that the generated schema class
% cannot express: category table registration and lookup, category name
% validation, and row-height consistency between the parent table and all
% category tables.

    properties (Abstract)
        categories
        dynamictable
    end

    methods
        function addCategory(obj, categoryName, categoryTable)
        % addCategory - Add one or more category tables.
        %
        % Syntax:
        %   alignedDynamicTable.addCategory(categoryName, categoryTable)
        %   alignedDynamicTable.addCategory(categoryNameA, categoryTableA, ...)
        %
        % This method assigns each category table, registers the category
        % name, and ensures the category table height matches the parent
        % AlignedDynamicTable height.
        %
        % Input Arguments:
        %  - categoryName (string) -
        %    A name for the category.
        %
        %  - categoryTable (types.hdmf_common.DynamicTable) -
        %    A dynamic table to add as a category table. Note: Nested
        %    AlignedDynamicTables are not supported.

            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
            end
            arguments (Repeating)
                categoryName (1,1) string
                categoryTable (1,1) {matnwb.common.validation.mustBeDynamicTable, mustNotBeAlignedDynamicTable}
            end

            categoryNames = [categoryName{:}];

            assert(~isempty(categoryName), ...
                'NWB:AlignedDynamicTable:AddCategory:NoData', ...
                'Provide at least one category name and DynamicTable pair.')
            obj.assertUniqueCategoryNames(categoryNames)

            [parentHeight, parentHasHeight] = types.util.dynamictable.internal.getTableHeight(obj);

            for iCategory = 1:numel(categoryNames)
                currentName = categoryNames(iCategory);
                currentTable = categoryTable{iCategory};

                [parentHeight, parentHasHeight, categoryHeight] = ...
                    obj.establishAlignedTableHeight( ...
                    currentTable, parentHeight, parentHasHeight);

                obj.assertCategoryHeightMatchesParent(currentName, categoryHeight, parentHeight)
                obj.assignCategoryTable(currentName, currentTable)
                obj.registerCategoryName(currentName)
            end
        end

        function categoryTable = getCategory(obj, categoryName)
        % getCategory - Return a schema-defined or custom category table.
        %
        % Syntax:
        %   categoryTable = alignedDynamicTable.getCategory(categoryName)
        %
        % This method resolves schema-defined categories stored as object
        % properties and custom categories stored in the constrained
        % dynamictable group.
        %
        % Input Arguments:
        %  - categoryName (string) -
        %    A name for the category.

            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
                categoryName (1,1) string
            end

            categoryTable = obj.getCategoryTable(categoryName);
        end

        function addRow(obj, name, value, options)
        % addRow - Add a single row to the AlignedDynamicTable.
        %
        % Syntax:
        %  alignedDynamicTable.addRow(columnName, columnValue, ..., categoryName, categoryRow, ...)
        %  appends one row to the table and one row to each of its category
        %  tables, so that all tables keep the same height.
        %
        %  alignedDynamicTable.addRow(columnName, columnValue, ...) appends one
        %  row to the table only. The category tables are not changed, and a
        %  row must be added to each of them separately before the table is
        %  exported.
        %
        %  alignedDynamicTable.addRow(__, 'id', id) sets the id of the row
        %  that is added to the table.
        %
        % Input Arguments (Repeating):
        %  - name (string) -
        %    Name of a column of the table, or name of a category.
        %
        %  - value (any | struct) -
        %    For a column, the value of the row in that column. For a
        %    category, a scalar struct with one field per column of the
        %    category table, holding the value of the row in that column.
        %    struct() creates a struct array from a cell array value, so a
        %    value that is a cell array is wrapped in another cell array:
        %    struct('tags', {{'go', 'rewarded'}}).
        %
        % Name-Value Arguments:
        %  - id (int) -
        %    A custom value for the id of the row in the table. The row ids of
        %    the category tables are assigned automatically.
        %
        % When a row is given for at least one category, a value is required
        % for every column of the table and of every category table. A
        % category table without columns needs no struct. If a column name is
        % unknown or a column has no value, no table is changed.
        %
        % Usage:
        %  Example 1 - Add a recording to an IntracellularRecordingsTable::
        %
        %    % electrode is an IntracellularElectrode, and stimulus and
        %    % response are PatchClampSeries with 100 samples each.
        %    stimulusRow = struct('stimulus', struct( ...
        %        'idx_start', 0, 'count', 100, ...
        %        'timeseries', types.untyped.ObjectView(stimulus)));
        %    responseRow = struct('response', struct( ...
        %        'idx_start', 0, 'count', 100, ...
        %        'timeseries', types.untyped.ObjectView(response)));
        %    electrodeRow = struct('electrode', types.untyped.ObjectView(electrode));
        %    recordings.addRow( ...
        %        'electrodes', electrodeRow, ...
        %        'stimuli', stimulusRow, ...
        %        'responses', responseRow);
        %
        % See also:
        %   addCategory, getRow

            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
            end
            arguments (Repeating)
                name (1,1) string
                value
            end
            arguments
                options.id
            end

            names = string(name);
            categoryNames = string(obj.getMaterializedCategoryNames());
            isCategoryRow = ismember(names, categoryNames);
            optionalArgs = namedargs2cell(options);

            if ~any(isCategoryRow)
                % A call without row values cannot add a row. The error names
                % the categories, because the row values of a table without
                % columns of its own are all given as category rows.
                if isempty(names) && ~isempty(categoryNames)
                    error('NWB:DynamicTable:AddRow:NoData', ...
                        ['No row values were given. Give a value for each column ', ...
                        'of the table, and a struct with one field per column for ', ...
                        'each of these categories: %s.'], strjoin(categoryNames, ', '))
                end

                columnValuePairs = [name; value];
                addRow@matnwb.neurodata.DynamicTableBase( ...
                    obj, columnValuePairs{:}, optionalArgs{:});
                return
            end

            obj.ensureAlignedTableConsistency()

            % Every check that can fail runs on all tables before the first
            % row is appended, so that a rejected row leaves all tables at
            % the same height.
            obj.assertIsEditable('NWB:DynamicTable:AddRow:Uneditable')
            assertRowMatchesColumns(obj, names(~isCategoryRow), "the table")

            numCategories = numel(categoryNames);
            categoryTables = cell(1, numCategories);
            categoryRows = cell(1, numCategories);
            for iCategory = 1:numCategories
                categoryName = categoryNames(iCategory);
                categoryTable = obj.getCategoryTable(categoryName);
                % A category table without columns takes a row that holds
                % an id only.
                categoryRow = struct();
                isRowOfCategory = names == categoryName;
                if any(isRowOfCategory)
                    categoryRow = value{find(isRowOfCategory, 1, 'last')};
                end

                assert(isstruct(categoryRow) && isscalar(categoryRow), ...
                    'NWB:AlignedDynamicTable:AddRow:InvalidCategoryRow', ...
                    ['The row of category `%s` must be a scalar struct with one ', ...
                    'field per column of the category table. struct() creates a ', ...
                    'struct array from a cell array value, so wrap a cell array ', ...
                    'value in another cell array: struct(''column'', {{''a'', ''b''}}).'], ...
                    categoryName)
                categoryTable.assertIsEditable('NWB:DynamicTable:AddRow:Uneditable')
                assertRowMatchesColumns(categoryTable, string(fieldnames(categoryRow))', ...
                    "category `" + categoryName + "`")

                categoryTables{iCategory} = categoryTable;
                categoryRows{iCategory} = categoryRow;
            end

            columnValuePairs = [name(~isCategoryRow); value(~isCategoryRow)];
            types.util.dynamictable.addVarargRow(obj, columnValuePairs{:}, optionalArgs{:});
            for iCategory = 1:numCategories
                columnValuePairs = namedargs2cell(categoryRows{iCategory});
                types.util.dynamictable.addVarargRow(categoryTables{iCategory}, columnValuePairs{:});
            end
        end

        function clear(obj)
        % clear - Remove all rows and column data from the AlignedDynamicTable.
        %
        % Syntax:
        %  alignedDynamicTable.clear() removes all column objects and the
        %  row ids of the table and of each of its category tables.
        %
        % The table itself is cleared like a DynamicTable: its columns and
        % row ids are removed and its `colnames` property is preserved.
        %
        % Every category table is cleared in the same way, so the table and
        % its categories all have zero rows afterwards. The category tables
        % remain part of the table and the `categories` property is
        % preserved. Each category table keeps its own `colnames` and
        % `description`.
        %
        % Note:
        %  A category table is a handle object. Clearing the
        %  AlignedDynamicTable also clears the category table for any
        %  other variable that refers to it.

            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
            end

            clear@matnwb.neurodata.DynamicTableBase(obj)

            categoryNames = obj.getMaterializedCategoryNames();
            for iCategory = 1:numel(categoryNames)
                categoryTable = obj.getCategoryTable(categoryNames{iCategory});
                categoryTable.clear()
            end
        end
    
        function row = getRow(obj, rowIndices, options)
        % getRow - Return one or more AlignedDynamicTable rows.
        %
        % Syntax:
        %  alignedDynamicTable.getRow(rowIndices) return one or more rows of the
        %  table given a scalar row index or a list of row indices.
        %
        %  alignedDynamicTable.getRow(rowIndices, Name, Value) get rows providing 
        %  optional name-value pairs for customization (see Input Arguments).
        %
        % Input Arguments:
        %  - rowIndices (double) -
        %    A scalar index or a vector of row indices for rows to extract.
        %    Must be positive integers, respecting the row count of the table.
        %
        %  - options (name-value pairs) -
        %    Optional name-value pairs. Available options:
        %
        %    - columns (string) -
        %      A list of names of columns to retrieve. Allows for only 
        %      grabbing certain columns instead of returning all columns.
        %
        %    - categories (string) -
        %      A list of category table names to include as nested tables.
        %
        %    - useId (logical) -
        %      If true, rowIndices refer to the table's id column instead
        %      of the MATLAB-based row indices.
        %
        % Output Arguments:
        %  - row (table) -
        %    A table of specified rows, with columns ordered according to
        %    the DynamicTable's colnames property, or the values given for 
        %    the "columns" option if provided.

            arguments
                obj (1,1) {matnwb.common.validation.mustBeDynamicTable}
                rowIndices (1,:) double {mustBeInteger}
                options.columns (1,:)
                options.categories
                options.useId (1,1) logical
            end

            nvPairs = namedargs2cell(options);
            row = types.util.dynamictable.getRow(obj, rowIndices, nvPairs{:});
        end
    end

    % Hidden because this method is normally called by generated
    % validation/export flow, but remains callable for explicit consistency
    % checks.
    methods (Hidden)
        function ensureAlignedTableConsistency(obj)
        % ensureAlignedTableConsistency - Ensure category and height consistency.
        %
        % This method delegates ordinary DynamicTable validation to
        % types.util.dynamictable.checkConfig, then validates category
        % registration and category table heights. It may also initialize
        % missing id datasets when the table height can be inferred from the
        % parent table or a category table. Category registry mismatches are
        % warnings while reading existing files, but errors during normal
        % validation/export.

            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
            end

            types.util.dynamictable.checkConfig(obj);

            categoryTableNames = obj.getMaterializedCategoryNames();

            obj.assertNoNestedAlignedDynamicTable(categoryTableNames);

            categoryNames = obj.validateCategoryNames(obj.categories);
            missingCategoryNames = setdiff(categoryTableNames, categoryNames, 'stable');
            if ~isempty(missingCategoryNames)
                obj.handleCategoryNamesMismatch( ...
                    ['All materialized AlignedDynamicTable category tables must be listed ', ...
                    'in `categories`.\nMissing from `categories`: %s'], ...
                    strjoin(missingCategoryNames, ', '));
            end

            if isempty(categoryNames); return; end

            [parentHeight, parentHasHeight] = types.util.dynamictable.internal.getTableHeight(obj);
            materializedRegisteredNames = intersect(categoryNames, categoryTableNames, 'stable');
            categoryHeights = zeros(size(materializedRegisteredNames));

            for iCategory = 1:numel(materializedRegisteredNames)
                categoryName = materializedRegisteredNames{iCategory};
                categoryTable = obj.getCategoryTable(categoryName);
                types.util.dynamictable.checkConfig(categoryTable);

                [parentHeight, parentHasHeight, categoryHeight, categoryHasHeight] = ...
                    obj.establishAlignedTableHeight( ...
                    categoryTable, parentHeight, parentHasHeight);

                if categoryHasHeight
                    categoryHeights(iCategory) = categoryHeight;
                end
            end

            unmaterializedCategoryNames = setdiff(categoryNames, categoryTableNames, 'stable');
            if ~isempty(unmaterializedCategoryNames) && parentHasHeight && parentHeight > 0
                classShortName = obj.getTypeShortName();
                obj.handleCategoryNamesMismatch( ...
                    ['The `categories` property lists category table(s) that have not ', ...
                    'been added to the %s: %s.\n', ...
                    'Add the missing table(s) with the addCategory method.'], ...
                    classShortName, strjoin(unmaterializedCategoryNames, ', '));
            end

            assert(isempty(categoryHeights) || all(categoryHeights == parentHeight), ...
                'NWB:AlignedDynamicTable:ValidateAlignedTableConsistency:InvalidCategoryShape', ...
                ['Invalid AlignedDynamicTable: all category tables must have the ', ...
                'same height as the parent table.'])
        end
    end

    methods (Access = {?matnwb.mixin.HasUnnamedGroups, ?matnwb.neurodata.AlignedDynamicTableBase})
        function wasHandled = handleUnnamedGroupAdd(obj, groupName, name, value)
        % handleUnnamedGroupAdd - Route unnamed category additions through addCategory.

            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
                groupName (1,1) string
                name (1,1) string
                value
            end
            
            wasHandled = handleUnnamedGroupAdd@matnwb.neurodata.DynamicTableBase(obj, groupName, name, value);
            if wasHandled
                return
            end

            if groupName ~= "dynamictable"
                return
            end

            if ~isa(value, 'types.hdmf_common.DynamicTable') && ...
                    ~isa(value, 'types.core.DynamicTable')
                return
            end

            obj.addCategory(name, value)
            wasHandled = true;
        end

        function tip = getCustomUnnamedGroupAddTip(obj, groupName)
        % getCustomUnnamedGroupAddTip - Display the preferred category add method.

            arguments
                obj
                groupName (1,1) string
            end

            if groupName == "dynamictable"
                tip = "Tip: Use the 'addCategory' method to add category tables.";
            else
                tip = getCustomUnnamedGroupAddTip@matnwb.neurodata.DynamicTableBase(obj, groupName);
            end
        end
    end

    methods (Access = protected, Hidden)
        function categoryNames = getSchemaDefinedCategories(obj)
        % getSchemaDefinedCategories - Return schema-defined category names.
        %
        % The class generation pipeline declares local schema category names
        % as private constant properties on each generated aligned table
        % class. This method aggregates those declarations across the class
        % hierarchy.

            import matnwb.neurodata.internal.collectConstantPropertiesAcrossHierarchy
            
            className = class(obj);
            categoryNames = collectConstantPropertiesAcrossHierarchy(...
                className, 'DeclaredSchemaCategories');
        end

        function ensureCategoryNameRegistered(obj, categoryName)
        % ensureCategoryNameRegistered - Register a populated schema category.
        %
        % This method is added as a generated property post-set hook for any
        % schema-defined category property by the class generation pipeline.
        %
        % Generated property setters call this after assigning schema-defined
        % category table properties, for example:
        %   intracellularRecordingsTable.electrodes = electrodesTable;
        %
        % This ensures "electrodes" is added to the categories property if
        % it was not assigned during table construction.
        %
        % During file read, this method does not mutate categories.

            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
                categoryName (1,:) char
            end

            if isempty(obj.(categoryName))
                return
            end

            if matnwb.common.validation.isReadContext()
                return % No mutation on read
            end

            obj.registerCategoryName(categoryName)
        end
    
        function categoryNames = validateCategoryNames(~, categoryNames)
        % validateCategoryNames - Normalize category names and reject duplicates.

            categoryNames = types.util.dynamictable.normalizeColnames(categoryNames);
            validateUniqueCategoryNames(categoryNames)
        end
    end

    methods (Access = private)
        function tf = isSchemaDefinedCategory(obj, categoryName)
            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
                categoryName (1,1) string
            end

            schemaCategoryNames = obj.getSchemaDefinedCategories();
            tf = any(schemaCategoryNames == categoryName);
        end

        function tf = categoryExists(obj, categoryName)
            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
                categoryName (1,1) string
            end

            if obj.isSchemaDefinedCategory(categoryName)
                tf = ~isempty(obj.(categoryName));
            else
                tf = obj.dynamictable.Count ~= 0 && obj.dynamictable.isKey(categoryName);
            end
        end

        function categoryTable = getCategoryTable(obj, categoryName)
            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
                categoryName (1,1) string
            end

            if obj.isSchemaDefinedCategory(categoryName)
                if isempty(obj.(categoryName))
                    error('NWB:AlignedDynamicTable:CategoryNotFound', ...
                        'Category `%s` has not been added to the table.', categoryName)
                end
                categoryTable = obj.(categoryName);
            elseif obj.dynamictable.Count == 0 || ~obj.dynamictable.isKey(categoryName)
                error('NWB:AlignedDynamicTable:CategoryNotFound', ...
                    'Category `%s` has not been added to the table.', categoryName)
            else
                categoryTable = obj.dynamictable.get(categoryName);
            end
        end

        function categoryNames = getMaterializedCategoryNames(obj)
            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
            end

            categoryNames = string.empty(1, 0);
            schemaCategoryNames = obj.getSchemaDefinedCategories();

            for iCategory = 1:numel(schemaCategoryNames)
                categoryName = schemaCategoryNames(iCategory);
                if isprop(obj, categoryName) && ~isempty(obj.(categoryName))
                    categoryNames(end+1) = categoryName; %#ok<AGROW>
                end
            end

            if obj.dynamictable.Count ~= 0
                customCategoryNames = string(obj.dynamictable.keys());
                categoryNames = [categoryNames, customCategoryNames];
            end

            categoryNames = cellstr(unique(categoryNames, 'stable'));
        end

        function [parentHeight, parentHasHeight, categoryHeight, categoryHasHeight] = ...
                establishAlignedTableHeight(obj, categoryTable, parentHeight, parentHasHeight)
        % establishAlignedTableHeight - Establish compatible parent/category heights.
        %
        % If exactly one table has an established height, this method
        % initializes ids for the other table to that height. If neither
        % table has a height, it initializes both as empty tables so later
        % checks can treat height as established.

            [categoryHeight, categoryHasHeight] = types.util.dynamictable.internal.getTableHeight(categoryTable);

            if parentHasHeight && ~categoryHasHeight
                types.util.dynamictable.internal.initDynamicTableId(categoryTable, parentHeight);
                categoryHeight = parentHeight;
                categoryHasHeight = true;
            elseif ~parentHasHeight && categoryHasHeight
                types.util.dynamictable.internal.initDynamicTableId(obj, categoryHeight);
                parentHeight = categoryHeight;
                parentHasHeight = true;
            elseif ~parentHasHeight && ~categoryHasHeight
                types.util.dynamictable.internal.initDynamicTableId(categoryTable, 0);
                types.util.dynamictable.internal.initDynamicTableId(obj, 0);
                [categoryHeight, parentHeight] = deal(0);
                [categoryHasHeight, parentHasHeight] = deal(true);
            end
        end

        function assertNoNestedAlignedDynamicTable(obj, categoryNames)
            for iCategory = 1:numel(categoryNames)
                categoryTable = obj.getCategoryTable(string(categoryNames{iCategory}));
                mustNotBeAlignedDynamicTable(categoryTable)
            end
        end

        function assignCategoryTable(obj, categoryName, categoryTable)
            arguments
                obj (1,1) matnwb.neurodata.AlignedDynamicTableBase
                categoryName (1,1) string
                categoryTable (1,1) {matnwb.common.validation.mustBeDynamicTable}
            end

            if obj.categoryExists(categoryName)
                error('NWB:AlignedDynamicTable:AddCategory:CategoryExists', ...
                    'Category `%s` already exists in the table.', categoryName)
            end

            if obj.isSchemaDefinedCategory(categoryName)
                obj.(categoryName) = categoryTable;
            else
                obj.dynamictable.set( ...
                    categoryName, categoryTable, ...
                    FailIfKeyExists=true, ...
                    FailOnInvalidType=true);
            end
        end

        function registerCategoryName(obj, categoryName)
            categoryNames = obj.validateCategoryNames(obj.categories);
            if isempty(categoryNames)
                obj.categories = {char(categoryName)};
                return
            end

            if ~any(strcmp(categoryNames, categoryName))
                categoryNames{end+1} = char(categoryName);
                obj.categories = categoryNames;
            end
        end
    end

    methods (Static, Access = private)
        function assertUniqueCategoryNames(categoryNames)
            uniqueNames = unique(categoryNames, 'stable');
            hasDuplicateNames = numel(uniqueNames) ~= numel(categoryNames);

            assert(~hasDuplicateNames, ...
                'NWB:AlignedDynamicTable:AddCategory:DuplicateInputNames', ...
                'Each category name can only be specified once.')
        end

        function assertCategoryHeightMatchesParent(categoryName, categoryHeight, parentHeight)
            if categoryHeight ~= parentHeight
                error('NWB:AlignedDynamicTable:AddCategory:MissingRows', ...
                    'Category `%s` has detected height %d, but the parent table height is %d.', ...
                    categoryName, categoryHeight, parentHeight)
            end
        end

        function handleCategoryNamesMismatch(message, varargin)
            matnwb.common.validation.reportSchemaViolation(...
                'NWB:AlignedDynamicTable:ValidateAlignedTableConsistency:CategoryNamesMismatch', ...
                sprintf(message, varargin{:}), ...
                "WarnInsteadOfError", true)
        end
    end
end

function validateUniqueCategoryNames(categories)
    uniqueNames = unique(categories, 'stable');
    hasDuplicateNames = numel(uniqueNames) ~= numel(categories);
    if ~hasDuplicateNames
        return
    end

    isDuplicateName = cellfun(@(name) sum(strcmp(categories, name)) > 1, uniqueNames);
    duplicateNames = uniqueNames(isDuplicateName);
    duplicateNameLabels = strcat('`', duplicateNames, '`');
    duplicateNamesText = strjoin(duplicateNameLabels, ', ');

    if isscalar(duplicateNames)
        categoryLabel = 'name';
    else
        categoryLabel = 'names';
    end

    message = sprintf( ...
        'Category names in `categories` must be unique. Duplicate category %s: %s.', ...
        categoryLabel, duplicateNamesText);

    matnwb.common.validation.reportSchemaViolation(...
        'NWB:AlignedDynamicTable:DuplicateCategoryNames', message)
end

function columnNames = listColumnNames(dynamicTable)
    % An unset `colnames` can be an empty char, which string() converts to
    % one name without characters.
    if isempty(dynamicTable.colnames)
        columnNames = string.empty(1, 0);
    else
        columnNames = string(types.util.dynamictable.normalizeColnames(dynamicTable.colnames));
        columnNames = reshape(columnNames, 1, []);
    end
end

function assertRowMatchesColumns(dynamicTable, givenNames, tableLabel)
% assertRowMatchesColumns - Assert that a row has one value per column of a table.

    columnNames = listColumnNames(dynamicTable);

    unknownNames = setdiff(givenNames, columnNames, 'stable');
    assert(isempty(unknownNames), ...
        'NWB:DynamicTable:AddRow:InvalidColumns', ...
        'Invalid column name(s) { %s } for %s.', strjoin(unknownNames, ', '), tableLabel)

    missingNames = setdiff(columnNames, givenNames, 'stable');
    assert(isempty(missingNames), ...
        'NWB:DynamicTable:AddRow:MissingColumns', ...
        'Missing columns { %s } of %s.', strjoin(missingNames, ', '), tableLabel)
end

function mustNotBeAlignedDynamicTable(value)
    assert(~isa(value, 'matnwb.neurodata.AlignedDynamicTableBase'), ...
        'NWB:AlignedDynamicTable:NestedAlignedTable', ...
        ['Category tables of AlignedDynamicTable cannot themselves be ', ...
        'AlignedDynamicTable instances.'])
end
