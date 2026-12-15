function value = validateReferenceType(propertyName, value, targetType, referenceType)
% validateReferenceType - Validates a value against a target type and wraps it in 
% the reference type if it is not already wrapped. 
% 
% Behavior:
% 1) If the value is a ObjectView or RegionView, validates its 'target' property.
% 2) Otherwise, validates the value against the expected target type.
%    If validation passes, the value is wrapped in a ObjectView/RegionView.
% 3) Data that is neither an object nor a reference, such as numbers, violates
%    the schema. While a file is read, the violation is a warning and the value
%    is returned unchanged; otherwise it is an error.
% Note: 
%   For arrays, applies validation element-wise.

    arguments
        propertyName (1,1) string
        value
        targetType (1,1) string
        referenceType (1,1) string {mustBeMember(referenceType, ...
            ["types.untyped.ObjectView", "types.untyped.RegionView"])}
    end

    if isempty(value)
        % Skip validation if value is empty, but ensure value is empty
        % double (i.e a "null" value).
        value = [];
    elseif isRawData(value)
        % Checked as a whole, so that an array gives one warning.
        types.util.checkType(propertyName, targetType, value);
    elseif iscell(value)
        value = cellfun(@validateScalar, value, 'UniformOutput', false);
    elseif numel(value) > 1
        value = arrayfun(@validateScalar, value);
    else
        value = validateScalar(value);
    end

    function result = validateScalar(v)
        if isa(v, referenceType)
            if ~isempty(v.target)
                types.util.checkType(propertyName, targetType, v.target);
            end
            result = v;
        else
            types.util.checkType(propertyName, targetType, v);
            result = feval(referenceType, v);
        end
    end
end

function tf = isRawData(value)
% isRawData - True for data from a file or workspace that is not an object or a reference.
    tf = isa(value, 'types.untyped.DataStub') || ~(isobject(value) || iscell(value));
end
