function result = collectConstantPropertiesAcrossHierarchy(className, propertyName)
% collectConstantPropertiesAcrossHierarchy - Collect constant property values
% across a generated neurodata class hierarchy.
%
% Syntax:
%   result = collectConstantPropertiesAcrossHierarchy(className, propertyName)
%   This function retrieves private constant string-list metadata declared on
%   a generated neurodata type and its generated parent types.
%
% Input Arguments:
%   className (1,1) string - The full class name of a generated neurodata type.
%   propertyName (1,1) string - The constant property to collect.
%
% Output Arguments:
%   result - A string array containing the aggregated property values. Each
%   value is listed once, and the values of the given class come before the
%   values of its parent types.
%
% See also matnwb.neurodata.internal.listConstantPropertyAcrossHierarchy

    arguments
        className (1,1) string
        propertyName (1,1) string
    end

    valuesPerClass = matnwb.neurodata.internal.listConstantPropertyAcrossHierarchy( ...
        className, propertyName);
    stringLists = cellfun(@string, valuesPerClass, 'UniformOutput', false);

    result = unique([string.empty(1, 0), stringLists{:}], 'stable');
end
