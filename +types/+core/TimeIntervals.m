classdef TimeIntervals < types.hdmf_common.DynamicTable & types.untyped.GroupClass
% TIMEINTERVALS - A column-based table to store information about time intervals, one interval per row. Use `TimeIntervals` when each row naturally has a start and stop time and represents a contiguous period of time, often encompassing an experimental condition. Rows can optionally reference `TimeSeries` data via the `timeseries` column. Examples include trials, epochs, behavioral states (e.g., "running", "resting"), and invalid recording windows.
%
% Required Properties:
%  colnames, description, id, start_time, stop_time


% REQUIRED PROPERTIES
properties
    start_time; % REQUIRED (VectorData) Start time of epoch, in seconds.
    stop_time; % REQUIRED (VectorData) Stop time of epoch, in seconds.
end
% OPTIONAL PROPERTIES
properties
    tags; %  (VectorData) User-defined tags that identify or categorize events.
    tags_index; %  (VectorIndex) Index for tags.
    timeseries; %  (TimeSeriesReferenceVectorData) An index into a TimeSeries object.
    timeseries_index; %  (VectorIndex) Index for timeseries.
end
properties (Constant, Access = private)
    DeclaredSchemaColumns = ["start_time", "stop_time", "tags", "tags_index", "timeseries", "timeseries_index"];
end
properties (Constant, Access = private)
    DeclaredSchemaColumnTypes = struct('timeseries', 'types.core.TimeSeriesReferenceVectorData');
end

methods
    function obj = TimeIntervals(varargin)
        % TIMEINTERVALS - Constructor for TimeIntervals
        %
        % Syntax:
        %  timeIntervals = types.core.TIMEINTERVALS() creates a TimeIntervals object with unset property values.
        %
        %  timeIntervals = types.core.TIMEINTERVALS(Name, Value) creates a TimeIntervals object where one or more property values are specified using name-value pairs.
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
        %  - start_time (VectorData) - Start time of epoch, in seconds.
        %
        %  - stop_time (VectorData) - Stop time of epoch, in seconds.
        %
        %  - tags (VectorData) - User-defined tags that identify or categorize events.
        %
        %  - tags_index (VectorIndex) - Index for tags.
        %
        %  - timeseries (TimeSeriesReferenceVectorData) - An index into a TimeSeries object.
        %
        %  - timeseries_index (VectorIndex) - Index for timeseries.
        %
        %  - vectordata (VectorData) - Vector columns, including index columns, of this dynamic table.
        %
        % Output Arguments:
        %  - timeIntervals (types.core.TimeIntervals) - A TimeIntervals object
        
        varargin = types.util.dynamictable.expandTableColumns(varargin);
        obj = obj@types.hdmf_common.DynamicTable(varargin{:});
        
        
        p = inputParser;
        p.KeepUnmatched = true;
        p.PartialMatching = false;
        p.StructExpand = false;
        addParameter(p, 'start_time',[]);
        addParameter(p, 'stop_time',[]);
        addParameter(p, 'tags',[]);
        addParameter(p, 'tags_index',[]);
        addParameter(p, 'timeseries',[]);
        addParameter(p, 'timeseries_index',[]);
        misc.parseSkipInvalidName(p, varargin);
        obj.start_time = p.Results.start_time;
        obj.stop_time = p.Results.stop_time;
        obj.tags = p.Results.tags;
        obj.tags_index = p.Results.tags_index;
        obj.timeseries = p.Results.timeseries;
        obj.timeseries_index = p.Results.timeseries_index;
        
        % Only execute validation/setup code when called directly in this class's
        % constructor, not when invoked through superclass constructor chain
        if strcmp(class(obj), 'types.core.TimeIntervals') %#ok<STISA>
            cellStringArguments = convertContainedStringsToChars(varargin(1:2:end));
            types.util.checkUnset(obj, unique(cellStringArguments));
            obj.setupHasUnnamedGroupsMixin();
            obj.ensureDynamicTableConsistency();
        end
    end
    %% SETTERS
    function set.start_time(obj, val)
        obj.start_time = obj.validate_start_time(val);
        obj.postset_start_time()
    end
    function postset_start_time(obj)
        types.util.dynamictable.syncNamedColumn(obj, 'start_time');
    end
    function set.stop_time(obj, val)
        obj.stop_time = obj.validate_stop_time(val);
        obj.postset_stop_time()
    end
    function postset_stop_time(obj)
        types.util.dynamictable.syncNamedColumn(obj, 'stop_time');
    end
    function set.tags(obj, val)
        obj.tags = obj.validate_tags(val);
        obj.postset_tags()
    end
    function postset_tags(obj)
        types.util.dynamictable.syncNamedColumn(obj, 'tags');
    end
    function set.tags_index(obj, val)
        obj.tags_index = obj.validate_tags_index(val);
    end
    function set.timeseries(obj, val)
        obj.timeseries = obj.validate_timeseries(val);
        obj.postset_timeseries()
    end
    function postset_timeseries(obj)
        types.util.dynamictable.syncNamedColumn(obj, 'timeseries');
    end
    function set.timeseries_index(obj, val)
        obj.timeseries_index = obj.validate_timeseries_index(val);
    end
    %% VALIDATORS
    
    function val = validate_start_time(obj, val)
        types.util.checkType('start_time', 'types.hdmf_common.VectorData', val);
        if ~isempty(val)
            [val, originalVal] = types.util.unwrapValue(val);
            val = types.util.checkDtype('start_time', 'single', val);
            val = types.util.rewrapValue(val, originalVal);
        end
    end
    function val = validate_stop_time(obj, val)
        types.util.checkType('stop_time', 'types.hdmf_common.VectorData', val);
        if ~isempty(val)
            [val, originalVal] = types.util.unwrapValue(val);
            val = types.util.checkDtype('stop_time', 'single', val);
            val = types.util.rewrapValue(val, originalVal);
        end
    end
    function val = validate_tags(obj, val)
        types.util.checkType('tags', 'types.hdmf_common.VectorData', val);
        if ~isempty(val)
            [val, originalVal] = types.util.unwrapValue(val);
            val = types.util.checkDtype('tags', 'char', val);
            val = types.util.rewrapValue(val, originalVal);
        end
    end
    function val = validate_tags_index(obj, val)
        types.util.checkType('tags_index', 'types.hdmf_common.VectorIndex', val);
    end
    function val = validate_timeseries(obj, val)
        types.util.checkType('timeseries', 'types.core.TimeSeriesReferenceVectorData', val);
    end
    function val = validate_timeseries_index(obj, val)
        types.util.checkType('timeseries_index', 'types.hdmf_common.VectorIndex', val);
    end
    %% EXPORT
    function refs = export(obj, writer, fullpath, refs)
        refs = export@types.hdmf_common.DynamicTable(obj, writer, fullpath, refs);
        if any(strcmp(refs, fullpath))
            return;
        end
        refs = obj.start_time.export(writer, [fullpath '/start_time'], refs);
        refs = obj.stop_time.export(writer, [fullpath '/stop_time'], refs);
        if ~isempty(obj.tags)
            refs = obj.tags.export(writer, [fullpath '/tags'], refs);
        end
        if ~isempty(obj.tags_index)
            refs = obj.tags_index.export(writer, [fullpath '/tags_index'], refs);
        end
        if ~isempty(obj.timeseries)
            refs = obj.timeseries.export(writer, [fullpath '/timeseries'], refs);
        end
        if ~isempty(obj.timeseries_index)
            refs = obj.timeseries_index.export(writer, [fullpath '/timeseries_index'], refs);
        end
    end
end

end