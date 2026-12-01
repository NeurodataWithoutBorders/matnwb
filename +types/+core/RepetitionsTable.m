classdef RepetitionsTable < types.hdmf_common.DynamicTable & types.untyped.GroupClass
% REPETITIONSTABLE - A table for grouping different sequential intracellular recordings together. With each SequentialRecording typically representing a particular type of stimulus, the RepetitionsTable table is typically used to group sets of stimuli applied in sequence.
%
% Required Properties:
%  colnames, description, id, sequential_recordings, sequential_recordings_index


% REQUIRED PROPERTIES
properties
    sequential_recordings; % REQUIRED (DynamicTableRegion) A reference to one or more rows in the SequentialRecordingsTable table.
    sequential_recordings_index; % REQUIRED (VectorIndex) Index dataset for the sequential_recordings column.
end
properties (Constant, Access = private)
    DeclaredSchemaColumns = ["sequential_recordings", "sequential_recordings_index"];
end
properties (Constant, Access = private)
    DeclaredSchemaColumnTypes = struct('sequential_recordings', 'types.hdmf_common.DynamicTableRegion');
end

methods
    function obj = RepetitionsTable(varargin)
        % REPETITIONSTABLE - Constructor for RepetitionsTable
        %
        % Syntax:
        %  repetitionsTable = types.core.REPETITIONSTABLE() creates a RepetitionsTable object with unset property values.
        %
        %  repetitionsTable = types.core.REPETITIONSTABLE(Name, Value) creates a RepetitionsTable object where one or more property values are specified using name-value pairs.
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
        %  - sequential_recordings (DynamicTableRegion) - A reference to one or more rows in the SequentialRecordingsTable table.
        %
        %  - sequential_recordings_index (VectorIndex) - Index dataset for the sequential_recordings column.
        %
        %  - vectordata (VectorData) - Vector columns, including index columns, of this dynamic table.
        %
        % Output Arguments:
        %  - repetitionsTable (types.core.RepetitionsTable) - A RepetitionsTable object
        
        varargin = types.util.dynamictable.expandTableColumns(varargin);
        obj = obj@types.hdmf_common.DynamicTable(varargin{:});
        
        
        p = inputParser;
        p.KeepUnmatched = true;
        p.PartialMatching = false;
        p.StructExpand = false;
        addParameter(p, 'sequential_recordings',[]);
        addParameter(p, 'sequential_recordings_index',[]);
        misc.parseSkipInvalidName(p, varargin);
        obj.sequential_recordings = p.Results.sequential_recordings;
        obj.sequential_recordings_index = p.Results.sequential_recordings_index;
        
        % Only execute validation/setup code when called directly in this class's
        % constructor, not when invoked through superclass constructor chain
        if strcmp(class(obj), 'types.core.RepetitionsTable') %#ok<STISA>
            cellStringArguments = convertContainedStringsToChars(varargin(1:2:end));
            types.util.checkUnset(obj, unique(cellStringArguments));
            obj.setupHasUnnamedGroupsMixin();
            obj.ensureDynamicTableConsistency();
        end
    end
    %% SETTERS
    function set.sequential_recordings(obj, val)
        obj.sequential_recordings = obj.validate_sequential_recordings(val);
        obj.postset_sequential_recordings()
    end
    function postset_sequential_recordings(obj)
        types.util.dynamictable.syncNamedColumn(obj, 'sequential_recordings');
    end
    function set.sequential_recordings_index(obj, val)
        obj.sequential_recordings_index = obj.validate_sequential_recordings_index(val);
    end
    %% VALIDATORS
    
    function val = validate_sequential_recordings(obj, val)
        types.util.checkType('sequential_recordings', 'types.hdmf_common.DynamicTableRegion', val);
        if ~isempty(val)
            types.util.validateReferenceType('sequential_recordings.table', val.table, 'types.core.SequentialRecordingsTable', 'types.untyped.ObjectView');
            types.util.validateShape('sequential_recordings.table', {[1]}, val.table)
        end
    end
    function val = validate_sequential_recordings_index(obj, val)
        types.util.checkType('sequential_recordings_index', 'types.hdmf_common.VectorIndex', val);
    end
    %% EXPORT
    function refs = export(obj, writer, fullpath, refs)
        refs = export@types.hdmf_common.DynamicTable(obj, writer, fullpath, refs);
        if any(strcmp(refs, fullpath))
            return;
        end
        refs = obj.sequential_recordings.export(writer, [fullpath '/sequential_recordings'], refs);
        refs = obj.sequential_recordings_index.export(writer, [fullpath '/sequential_recordings_index'], refs);
    end
end

end