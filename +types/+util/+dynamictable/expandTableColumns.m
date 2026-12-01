function nameValuePairs = expandTableColumns(nameValuePairs)
% expandTableColumns - Replace each ExpandableTableColumn argument with the objects the column is stored as.
%
% Syntax:
%  nameValuePairs = types.util.dynamictable.expandTableColumns(nameValuePairs)
%  replaces every pair {columnName, column}, where column is a
%  types.untyped.abstract.ExpandableTableColumn, with the pairs that
%  column.toNameValuePairs(columnName) returns. For a
%  types.untyped.RaggedArrayColumn these are
%  {columnName, data, '<columnName>_index', index, ...}, and for a
%  types.untyped.EnumColumn {columnName, enumData, '<columnName>_elements',
%  elements}. Other pairs are returned unchanged and in order.
%
% Generated DynamicTable constructors and DynamicTableBase.addColumn call
% this before they parse their arguments, so each receives the objects it
% validates.

    arguments
        nameValuePairs (1,:) cell
    end

    % A malformed argument list is left for the caller's argument parsing to
    % report.
    if mod(numel(nameValuePairs), 2) ~= 0
        return
    end

    isExpandable = cellfun(@(value) isa(value, 'types.untyped.abstract.ExpandableTableColumn'), ...
        nameValuePairs(2:2:end));
    if ~any(isExpandable)
        return
    end

    numPairs = numel(isExpandable);
    expandedPairs = cell(1, numPairs);
    createdNames = cell(1, numPairs);
    creatorNames = cell(1, numPairs);
    for iPair = 1:numPairs
        name = nameValuePairs{2*iPair-1};
        value = nameValuePairs{2*iPair};
        if isExpandable(iPair)
            expandedPairs{iPair} = value.toNameValuePairs(name);
            createdNames{iPair} = string(expandedPairs{iPair}(1:2:end));
            creatorNames{iPair} = repmat(string(name), size(createdNames{iPair}));
        else
            expandedPairs{iPair} = {name, value};
        end
    end
    nameValuePairs = [expandedPairs{:}];

    % The column of an ExpandableTableColumn, or an object that the column
    % creates, that also appears among the other arguments would set the
    % same property twice. Names are compared ignoring case because
    % generated constructors match property names with a case-insensitive
    % inputParser that keeps the last value.
    argumentNames = lower(string(nameValuePairs(1:2:end)));
    createdNames = [string.empty(1, 0), createdNames{:}];
    creatorNames = [string.empty(1, 0), creatorNames{:}];
    isGivenTwice = arrayfun(@(name) nnz(argumentNames == lower(name)) > 1, createdNames);
    if any(isGivenTwice)
        duplicates = createdNames(isGivenTwice);
        creators = creatorNames(isGivenTwice);
        isStoredWithColumn = duplicates ~= creators;
        duplicates(isStoredWithColumn) = duplicates(isStoredWithColumn) ...
            + " (created by " + creators(isStoredWithColumn) + ")";
        duplicates = unique(duplicates, 'stable');
        error('NWB:DynamicTable:ExpandableTableColumn:DuplicateArgument', ...
            ['A column given as an ExpandableTableColumn, such as a RaggedArrayColumn, ' ...
            'creates the column and the objects it is stored with, so they cannot ' ...
            'also be given as arguments. Remove the duplicate argument(s): %s.'], ...
            strjoin(duplicates, ', '))
    end
end
