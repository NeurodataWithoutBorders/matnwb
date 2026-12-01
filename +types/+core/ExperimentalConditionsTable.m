classdef ExperimentalConditionsTable < types.hdmf_common.DynamicTable & types.untyped.GroupClass
% EXPERIMENTALCONDITIONSTABLE - A table for grouping different intracellular recording repetitions together that belong to the same experimental condition.
%
% Required Properties:
%  colnames, description, id, repetitions, repetitions_index


% REQUIRED PROPERTIES
properties
    repetitions; % REQUIRED (DynamicTableRegion) A reference to one or more rows in the RepetitionsTable table.
    repetitions_index; % REQUIRED (VectorIndex) Index dataset for the repetitions column.
end
properties (Constant, Access = private)
    DeclaredSchemaColumns = ["repetitions", "repetitions_index"];
end
properties (Constant, Access = private)
    DeclaredSchemaColumnTypes = struct('repetitions', 'types.hdmf_common.DynamicTableRegion');
end

methods
    function obj = ExperimentalConditionsTable(varargin)
        % EXPERIMENTALCONDITIONSTABLE - Constructor for ExperimentalConditionsTable
        %
        % Syntax:
        %  experimentalConditionsTable = types.core.EXPERIMENTALCONDITIONSTABLE() creates an ExperimentalConditionsTable object with unset property values.
        %
        %  experimentalConditionsTable = types.core.EXPERIMENTALCONDITIONSTABLE(Name, Value) creates an ExperimentalConditionsTable object where one or more property values are specified using name-value pairs.
        %
        % Input Arguments (Name-Value Arguments):
        %  - colnames (char) - The names of the columns in this table. This should be used to specify an order to the columns.
        %
        %  - description (char) - Description of what is in this dynamic table.
        %
        %  - id (ElementIdentifiers) - Array of unique identifiers for the rows of this dynamic table.
        %
        %  - meanings_tables (MeaningsTable) - MeaningsTable objects that provide meanings for values in VectorData columns within this DynamicTable. Tables should be named according to the column they provide meanings for with a "_meanings" suffix. e.g., if a VectorData column is named "stimulus_type", the corresponding MeaningsTable should be named "stimulus_type_meanings".
        %
        %  - repetitions (DynamicTableRegion) - A reference to one or more rows in the RepetitionsTable table.
        %
        %  - repetitions_index (VectorIndex) - Index dataset for the repetitions column.
        %
        %  - vectordata (VectorData) - Vector columns, including index columns, of this dynamic table.
        %
        % Output Arguments:
        %  - experimentalConditionsTable (types.core.ExperimentalConditionsTable) - An ExperimentalConditionsTable object
        
        varargin = types.util.dynamictable.expandTableColumns(varargin);
        obj = obj@types.hdmf_common.DynamicTable(varargin{:});
        
        
        p = inputParser;
        p.KeepUnmatched = true;
        p.PartialMatching = false;
        p.StructExpand = false;
        addParameter(p, 'repetitions',[]);
        addParameter(p, 'repetitions_index',[]);
        misc.parseSkipInvalidName(p, varargin);
        obj.repetitions = p.Results.repetitions;
        obj.repetitions_index = p.Results.repetitions_index;
        
        % Only execute validation/setup code when called directly in this class's
        % constructor, not when invoked through superclass constructor chain
        if strcmp(class(obj), 'types.core.ExperimentalConditionsTable') %#ok<STISA>
            cellStringArguments = convertContainedStringsToChars(varargin(1:2:end));
            types.util.checkUnset(obj, unique(cellStringArguments));
            obj.setupHasUnnamedGroupsMixin();
            obj.ensureDynamicTableConsistency();
        end
    end
    %% SETTERS
    function set.repetitions(obj, val)
        obj.repetitions = obj.validate_repetitions(val);
        obj.postset_repetitions()
    end
    function postset_repetitions(obj)
        types.util.dynamictable.syncNamedColumn(obj, 'repetitions');
    end
    function set.repetitions_index(obj, val)
        obj.repetitions_index = obj.validate_repetitions_index(val);
    end
    %% VALIDATORS
    
    function val = validate_repetitions(obj, val)
        types.util.checkType('repetitions', 'types.hdmf_common.DynamicTableRegion', val);
        if ~isempty(val)
            types.util.validateReferenceType('repetitions.table', val.table, 'types.core.RepetitionsTable', 'types.untyped.ObjectView');
            types.util.validateShape('repetitions.table', {[1]}, val.table)
        end
    end
    function val = validate_repetitions_index(obj, val)
        types.util.checkType('repetitions_index', 'types.hdmf_common.VectorIndex', val);
    end
    %% EXPORT
    function refs = export(obj, writer, fullpath, refs)
        refs = export@types.hdmf_common.DynamicTable(obj, writer, fullpath, refs);
        if any(strcmp(refs, fullpath))
            return;
        end
        refs = obj.repetitions.export(writer, [fullpath '/repetitions'], refs);
        refs = obj.repetitions_index.export(writer, [fullpath '/repetitions_index'], refs);
    end
end

end