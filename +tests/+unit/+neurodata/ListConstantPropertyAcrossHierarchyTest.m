classdef ListConstantPropertyAcrossHierarchyTest < matlab.unittest.TestCase
% ListConstantPropertyAcrossHierarchyTest - Unit tests for
% matnwb.neurodata.internal.listConstantPropertyAcrossHierarchy, which lists the
% values of a constant property in a class and in each of its superclasses
% that declare it.

    properties (Constant, Access = private)
        PropertyName = "DeclaredSchemaColumnTypes"
    end

    methods (Test)
        function testReturnsValueOfDeclaringClass(testCase)
            values = testCase.listConstantProperty("TableStubWithColumnTypes");

            testCase.verifyEqual(values, {struct( ...
                'parentColumn', 'parent.ColumnClass', ...
                'sharedColumn', 'parent.SharedColumnClass')})
        end

        function testOrdersValuesFromClassToSuperclass(testCase)
            values = testCase.listConstantProperty("TableStubWithInheritedColumnTypes");

            testCase.verifySize(values, [1, 2])
            testCase.verifyEqual(values{1}.sharedColumn, 'child.SharedColumnClass')
            testCase.verifyEqual(values{2}.sharedColumn, 'parent.SharedColumnClass')
        end

        function testSkipsClassWithoutOwnDeclaration(testCase)
            values = testCase.listConstantProperty("TableStubWithoutOwnColumnTypes");

            testCase.verifyEqual(values, ...
                testCase.listConstantProperty("TableStubWithColumnTypes"))
        end

        function testListsInheritedProtectedPropertyOnce(testCase)
            values = testCase.listConstantProperty("TableStubInheritingProtectedColumnTypes");

            testCase.verifyEqual(values, ...
                {struct('protectedColumn', 'parent.ColumnClass')})
        end

        function testReturnsEmptyCellWhenNoClassDeclaresProperty(testCase)
            values = matnwb.neurodata.internal.listConstantPropertyAcrossHierarchy( ...
                "containers.Map", testCase.PropertyName);

            testCase.verifyClass(values, 'cell')
            testCase.verifyEmpty(values)
        end
    end

    methods (Access = private)
        function values = listConstantProperty(testCase, stubName)
            values = matnwb.neurodata.internal.listConstantPropertyAcrossHierarchy( ...
                "tests.unit.types.doubles." + stubName, testCase.PropertyName);
        end
    end
end
