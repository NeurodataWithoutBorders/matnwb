classdef ValidateReferenceTypeTest < matlab.unittest.TestCase
% ValidateReferenceTypeTest - Unit tests for types.util.validateReferenceType.

    properties (TestParameter)
        RawData = struct( ...
            'numericScalar', 1, ...
            'numericColumn', [1; 2; 3], ...
            'text', '/general/extracellular_ephys/group')
    end

    methods (Test)
        function testRawDataErrorsInEditContext(testCase, RawData)
            testCase.verifyError( ...
                @() testCase.validateElectrodeGroup(RawData), ...
                'NWB:CheckType:InvalidNeurodataType')
        end

        function testRawDataIsKeptInReadContext(testCase, RawData)
            [~, cleanup] = matnwb.common.validation.internal.context("read"); %#ok<ASGLU>

            value = testCase.verifyWarning( ...
                @() testCase.validateElectrodeGroup(RawData), ...
                'NWB:CheckType:InvalidNeurodataType');
            testCase.verifyEqual(value, RawData)
        end

        function testObjectOfTargetTypeIsWrapped(testCase)
            electrodeGroup = types.core.ElectrodeGroup();

            value = testCase.validateElectrodeGroup(electrodeGroup);

            testCase.verifyClass(value, 'types.untyped.ObjectView')
            testCase.verifySameHandle(value.target, electrodeGroup)
        end

        function testReferenceIsReturnedUnchanged(testCase)
            reference = types.untyped.ObjectView('/general/extracellular_ephys/group');

            value = testCase.validateElectrodeGroup(reference);

            testCase.verifySameHandle(value, reference)
        end
    end

    methods (Static, Access = private)
        function value = validateElectrodeGroup(value)
            value = types.util.validateReferenceType( ...
                'electrode_group', value, 'types.core.ElectrodeGroup', 'types.untyped.ObjectView');
        end
    end
end
