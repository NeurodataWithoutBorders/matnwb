classdef SimultaneousRecordingsTable < types.hdmf_common.DynamicTable & types.untyped.GroupClass
% SIMULTANEOUSRECORDINGSTABLE - A table for grouping different intracellular recordings from the IntracellularRecordingsTable table together that were recorded simultaneously from different electrodes.
%
% Required Properties:
%  colnames, description, id, recordings, recordings_index


% REQUIRED PROPERTIES
properties
    recordings; % REQUIRED (DynamicTableRegion) A reference to one or more rows in the IntracellularRecordingsTable table.
    recordings_index; % REQUIRED (VectorIndex) Index dataset for the recordings column.
end
properties (Constant, Access = private)
    DeclaredSchemaColumns = ["recordings", "recordings_index"];
end
properties (Constant, Access = private)
    DeclaredSchemaColumnTypes = struct('recordings', 'types.hdmf_common.DynamicTableRegion');
end

methods
    function obj = SimultaneousRecordingsTable(varargin)
        % SIMULTANEOUSRECORDINGSTABLE - Constructor for SimultaneousRecordingsTable
        %
        % Syntax:
        %  simultaneousRecordingsTable = types.core.SIMULTANEOUSRECORDINGSTABLE() creates a SimultaneousRecordingsTable object with unset property values.
        %
        %  simultaneousRecordingsTable = types.core.SIMULTANEOUSRECORDINGSTABLE(Name, Value) creates a SimultaneousRecordingsTable object where one or more property values are specified using name-value pairs.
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
        %  - recordings (DynamicTableRegion) - A reference to one or more rows in the IntracellularRecordingsTable table.
        %
        %  - recordings_index (VectorIndex) - Index dataset for the recordings column.
        %
        %  - vectordata (VectorData) - Vector columns, including index columns, of this dynamic table.
        %
        % Output Arguments:
        %  - simultaneousRecordingsTable (types.core.SimultaneousRecordingsTable) - A SimultaneousRecordingsTable object
        
        varargin = types.util.dynamictable.expandTableColumns(varargin);
        obj = obj@types.hdmf_common.DynamicTable(varargin{:});
        
        
        p = inputParser;
        p.KeepUnmatched = true;
        p.PartialMatching = false;
        p.StructExpand = false;
        addParameter(p, 'recordings',[]);
        addParameter(p, 'recordings_index',[]);
        misc.parseSkipInvalidName(p, varargin);
        obj.recordings = p.Results.recordings;
        obj.recordings_index = p.Results.recordings_index;
        
        % Only execute validation/setup code when called directly in this class's
        % constructor, not when invoked through superclass constructor chain
        if strcmp(class(obj), 'types.core.SimultaneousRecordingsTable') %#ok<STISA>
            cellStringArguments = convertContainedStringsToChars(varargin(1:2:end));
            types.util.checkUnset(obj, unique(cellStringArguments));
            obj.setupHasUnnamedGroupsMixin();
            obj.ensureDynamicTableConsistency();
        end
    end
    %% SETTERS
    function set.recordings(obj, val)
        obj.recordings = obj.validate_recordings(val);
        obj.postset_recordings()
    end
    function postset_recordings(obj)
        types.util.dynamictable.syncNamedColumn(obj, 'recordings');
    end
    function set.recordings_index(obj, val)
        obj.recordings_index = obj.validate_recordings_index(val);
    end
    %% VALIDATORS
    
    function val = validate_recordings(obj, val)
        types.util.checkType('recordings', 'types.hdmf_common.DynamicTableRegion', val);
        if ~isempty(val)
            types.util.validateReferenceType('recordings.table', val.table, 'types.core.IntracellularRecordingsTable', 'types.untyped.ObjectView');
            types.util.validateShape('recordings.table', {[1]}, val.table)
        end
    end
    function val = validate_recordings_index(obj, val)
        types.util.checkType('recordings_index', 'types.hdmf_common.VectorIndex', val);
    end
    %% EXPORT
    function refs = export(obj, writer, fullpath, refs)
        refs = export@types.hdmf_common.DynamicTable(obj, writer, fullpath, refs);
        if any(strcmp(refs, fullpath))
            return;
        end
        refs = obj.recordings.export(writer, [fullpath '/recordings'], refs);
        refs = obj.recordings_index.export(writer, [fullpath '/recordings_index'], refs);
    end
end

end