classdef EnumColumnTest < tests.abstract.NwbTestCase
% EnumColumnTest - Tests for types.untyped.EnumColumn and
% DynamicTableBase.addEnumColumn.

    properties (Constant)
        CellTypes = ["pyramidal", "interneuron", "pyramidal"]
        CellTypeDescription = "cell type of each unit"
    end

    methods (Test)
        function testConstructorStoresEnumDataAndElements(testCase)
            cellType = types.untyped.EnumColumn(testCase.CellTypes, ...
                Description=testCase.CellTypeDescription);
            units = types.core.Units('colnames', {'cell_type'}, ...
                'description', 'units', 'cell_type', cellType);

            testCase.verifyEqual(units.colnames, {'cell_type'});
            testCase.verifyEqual(units.id.data, int64([0; 1; 2]));
            enumData = units.vectordata.get('cell_type');
            elements = units.vectordata.get('cell_type_elements');
            testCase.verifyClass(enumData, 'types.hdmf_experimental.EnumData');
            testCase.verifyEqual(enumData.data, uint8([1; 0; 1]));
            testCase.verifyEqual(enumData.description, char(testCase.CellTypeDescription));
            testCase.verifyEqual(elements.data, {'interneuron'; 'pyramidal'});
            testCase.verifyEqual(elements.description, ...
                'fixed set of elements referenced by cell_type');
            testCase.verifyTrue(enumData.elements.target == elements);
        end

        function testAddColumnStoresSameObjectsAsMethod(testCase)
            cellType = types.untyped.EnumColumn(testCase.CellTypes, ...
                Description=testCase.CellTypeDescription);
            fromAddColumn = types.core.Units('colnames', {}, 'description', 'units');
            fromAddColumn.addColumn('cell_type', cellType);

            fromMethod = types.core.Units('colnames', {}, 'description', 'units');
            fromMethod.addEnumColumn('cell_type', testCase.CellTypes, ...
                Description=testCase.CellTypeDescription);

            testCase.verifyEqual(fromAddColumn.colnames, {'cell_type'});
            testCase.verifyEqual(fromMethod.colnames, {'cell_type'});
            for table = {fromAddColumn, fromMethod}
                enumData = table{1}.vectordata.get('cell_type');
                testCase.verifyEqual(enumData.data, uint8([1; 0; 1]));
                testCase.verifyEqual(enumData.description, char(testCase.CellTypeDescription));
                testCase.verifyEqual(table{1}.vectordata.get('cell_type_elements').data, ...
                    {'interneuron'; 'pyramidal'});
                testCase.verifyEqual(table{1}.id.data, int64([0; 1; 2]));
            end
        end

        function testAddColumnTakesEnumAndPlainColumnsInOneCall(testCase)
            cellType = types.untyped.EnumColumn(testCase.CellTypes);
            quality = types.hdmf_common.VectorData('description', 'unit quality', ...
                'data', [0.9; 0.4; 0.7]);
            dynamicTable = types.hdmf_common.DynamicTable('description', 'units');
            dynamicTable.addColumn('quality', quality, 'cell_type', cellType);

            testCase.verifyEqual(sort(dynamicTable.colnames), {'cell_type', 'quality'});
            testCase.verifyTrue(dynamicTable.vectordata.isKey('cell_type_elements'));
            testCase.verifyEqual(dynamicTable.id.data, int64([0; 1; 2]));
        end

        function testAddEnumColumnChecksTableHeight(testCase)
            dynamicTable = types.hdmf_common.DynamicTable('description', 'units');
            dynamicTable.addColumn('quality', types.hdmf_common.VectorData( ...
                'description', 'unit quality', 'data', [0.9; 0.4]));

            testCase.verifyError(@() dynamicTable.addEnumColumn('cell_type', testCase.CellTypes), ...
                'NWB:DynamicTable:AddColumn:MissingRows')
        end

        function testCategoricalKeepsItsCategoryOrder(testCase)
            % Unused categories are elements too.
            values = categorical(["b", "a", "b"], ["c", "b", "a"]);
            column = types.untyped.EnumColumn(values);

            testCase.verifyEqual(column.Elements, ["c"; "b"; "a"]);
            testCase.verifyEqual(column.Indices, uint8([1; 2; 1]));
        end

        function testCategoricalWithElementsUsesElementOrder(testCase)
            values = categorical(["b", "a", "b"]);
            column = types.untyped.EnumColumn(values, Elements=["b", "a", "c"]);

            testCase.verifyEqual(column.Elements, ["b"; "a"; "c"]);
            testCase.verifyEqual(column.Indices, uint8([0; 1; 0]));
        end

        function testTextWithElementsUsesElementOrder(testCase)
            column = types.untyped.EnumColumn({'b', 'a', 'b'}, Elements={'b', 'a'});

            testCase.verifyEqual(column.Elements, ["b"; "a"]);
            testCase.verifyEqual(column.Indices, uint8([0; 1; 0]));
        end

        function testIndicesWithElements(testCase)
            column = types.untyped.EnumColumn([1 0 1], Elements=["interneuron", "pyramidal"]);

            testCase.verifyEqual(column.Elements, ["interneuron"; "pyramidal"]);
            testCase.verifyEqual(column.Indices, uint8([1; 0; 1]));
        end

        function testAcceptsMaxNumElements(testCase)
            elements = "element" + (1:256);
            column = types.untyped.EnumColumn(elements);

            testCase.verifyNumElements(column.Elements, 256);
            testCase.verifyEqual(max(column.Indices), uint8(255));
        end

        function testRejectsMoreThanMaxNumElements(testCase)
            elements = "element" + (1:257);

            testCase.verifyError(@() types.untyped.EnumColumn(elements), ...
                'NWB:EnumColumn:TooManyElements')
            testCase.verifyError(@() types.untyped.EnumColumn(0, Elements=elements), ...
                'NWB:EnumColumn:TooManyElements')
        end

        function testRejectsUndefinedCategorical(testCase)
            values = categorical(["a", "b", "c"], ["a", "b"]);

            testCase.verifyError(@() types.untyped.EnumColumn(values), ...
                'NWB:EnumColumn:UndefinedValue')
        end

        function testRejectsMissingAndEmptyText(testCase)
            testCase.verifyError(@() types.untyped.EnumColumn(["a", missing]), ...
                'NWB:EnumColumn:UndefinedValue')
            testCase.verifyError(@() types.untyped.EnumColumn({'a', ''}), ...
                'NWB:EnumColumn:UndefinedValue')
            testCase.verifyError(@() types.untyped.EnumColumn(["a", missing], Elements="a"), ...
                'NWB:EnumColumn:UndefinedValue')
        end

        function testRejectsValueNotInElements(testCase)
            testCase.verifyError(@() types.untyped.EnumColumn(["a", "c"], Elements=["a", "b"]), ...
                'NWB:EnumColumn:ValueNotInElements')
            testCase.verifyError(@() types.untyped.EnumColumn(categorical(["a", "c"]), ...
                Elements=["a", "b"]), 'NWB:EnumColumn:ValueNotInElements')
        end

        function testRejectsIndicesWithoutElements(testCase)
            testCase.verifyError(@() types.untyped.EnumColumn([0 1]), ...
                'NWB:EnumColumn:MissingElements')
        end

        function testRejectsInvalidIndices(testCase)
            elements = ["a", "b"];
            testCase.verifyError(@() types.untyped.EnumColumn([0 2], Elements=elements), ...
                'NWB:EnumColumn:IndexOutOfRange')
            testCase.verifyError(@() types.untyped.EnumColumn([0 -1], Elements=elements), ...
                'NWB:EnumColumn:IndexOutOfRange')
            testCase.verifyError(@() types.untyped.EnumColumn([0 0.5], Elements=elements), ...
                'NWB:EnumColumn:IndexOutOfRange')
        end

        function testRejectsDuplicateElements(testCase)
            testCase.verifyError(@() types.untyped.EnumColumn("a", Elements=["a", "a"]), ...
                'NWB:EnumColumn:DuplicateElements')
        end

        function testRejectsInvalidValues(testCase)
            testCase.verifyError(@() types.untyped.EnumColumn([true false]), ...
                'NWB:EnumColumn:InvalidValues')
            testCase.verifyError(@() types.untyped.EnumColumn(["a", "b"; "b", "a"]), ...
                'NWB:EnumColumn:InvalidValues')
        end

        function testConstructorRejectsElementsGivenTwice(testCase)
            cellType = types.untyped.EnumColumn(testCase.CellTypes);
            elements = types.hdmf_common.VectorData('description', 'elements', ...
                'data', {'interneuron'; 'pyramidal'});

            testCase.verifyError(@() types.core.Units('colnames', {'cell_type'}, ...
                'description', 'units', 'cell_type', cellType, 'cell_type_elements', elements), ...
                'NWB:DynamicTable:ExpandableTableColumn:DuplicateArgument')
        end

        function testExportStoresEnumColumn(testCase)
            dynamicTable = types.hdmf_common.DynamicTable('description', 'units');
            dynamicTable.addEnumColumn('cell_type', testCase.CellTypes);

            fileName = testCase.getRandomFilename();
            nwb = tests.factory.NWBFile();
            nwb.acquisition.set('DynamicTable', dynamicTable);
            nwbExport(nwb, fileName);

            nwbIn = testCase.verifyWarningFree(@() nwbRead(fileName, 'ignorecache'));
            readTable = nwbIn.acquisition.get('DynamicTable');
            enumData = readTable.vectordata.get('cell_type');
            elements = readTable.vectordata.get('cell_type_elements');
            testCase.verifyEqual(readTable.colnames, {'cell_type'});
            testCase.verifyEqual(enumData.data.load(), uint8([1; 0; 1]));
            testCase.verifyEqual(enumData.elements.path, ...
                '/acquisition/DynamicTable/cell_type_elements');
            testCase.verifyEqual(elements.data.load(), {'interneuron'; 'pyramidal'});
        end
    end
end
