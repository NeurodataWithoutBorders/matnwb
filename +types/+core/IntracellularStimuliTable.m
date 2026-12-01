classdef IntracellularStimuliTable < types.hdmf_common.DynamicTable & types.untyped.GroupClass
% INTRACELLULARSTIMULITABLE - Table for storing intracellular stimulus related metadata.
%
% Required Properties:
%  colnames, id, stimulus


% REQUIRED PROPERTIES
properties
    stimulus; % REQUIRED (TimeSeriesReferenceVectorData) Column storing the reference to the recorded stimulus for the recording (rows).
end
% OPTIONAL PROPERTIES
properties
    stimulus_template; %  (TimeSeriesReferenceVectorData) Column storing the reference to the stimulus template for the recording (rows).
end
properties (Constant, Access = private)
    DeclaredSchemaColumns = ["stimulus", "stimulus_template"];
end
properties (Constant, Access = private)
    DeclaredSchemaColumnTypes = struct('stimulus', 'types.core.TimeSeriesReferenceVectorData', 'stimulus_template', 'types.core.TimeSeriesReferenceVectorData');
end

methods
    function obj = IntracellularStimuliTable(varargin)
        % INTRACELLULARSTIMULITABLE - Constructor for IntracellularStimuliTable
        %
        % Syntax:
        %  intracellularStimuliTable = types.core.INTRACELLULARSTIMULITABLE() creates an IntracellularStimuliTable object with unset property values.
        %
        %  intracellularStimuliTable = types.core.INTRACELLULARSTIMULITABLE(Name, Value) creates an IntracellularStimuliTable object where one or more property values are specified using name-value pairs.
        %
        % Input Arguments (Name-Value Arguments):
        %  - colnames (char) - The names of the columns in this table. This should be used to specify an order to the columns.
        %
        %  - id (ElementIdentifiers) - Array of unique identifiers for the rows of this dynamic table.
        %
        %  - meanings_tables (MeaningsTable) - MeaningsTable objects that provide meanings for values in VectorData columns within this DynamicTable. Tables should be named according to the column they provide meanings for with a "_meanings" suffix. e.g., if a VectorData column is named "stimulus_type", the corresponding MeaningsTable should be named "stimulus_type_meanings".
        %
        %  - stimulus (TimeSeriesReferenceVectorData) - Column storing the reference to the recorded stimulus for the recording (rows).
        %
        %  - stimulus_template (TimeSeriesReferenceVectorData) - Column storing the reference to the stimulus template for the recording (rows).
        %
        %  - vectordata (VectorData) - Vector columns, including index columns, of this dynamic table.
        %
        % Output Arguments:
        %  - intracellularStimuliTable (types.core.IntracellularStimuliTable) - An IntracellularStimuliTable object
        
        varargin = types.util.dynamictable.expandTableColumns(varargin);
        varargin = [{'description' 'Table for storing intracellular stimulus related metadata.'} varargin];
        obj = obj@types.hdmf_common.DynamicTable(varargin{:});
        
        
        p = inputParser;
        p.KeepUnmatched = true;
        p.PartialMatching = false;
        p.StructExpand = false;
        addParameter(p, 'stimulus',[]);
        addParameter(p, 'stimulus_template',[]);
        misc.parseSkipInvalidName(p, varargin);
        obj.stimulus = p.Results.stimulus;
        obj.stimulus_template = p.Results.stimulus_template;
        
        % Only execute validation/setup code when called directly in this class's
        % constructor, not when invoked through superclass constructor chain
        if strcmp(class(obj), 'types.core.IntracellularStimuliTable') %#ok<STISA>
            cellStringArguments = convertContainedStringsToChars(varargin(1:2:end));
            types.util.checkUnset(obj, unique(cellStringArguments));
            obj.setupHasUnnamedGroupsMixin();
            obj.ensureDynamicTableConsistency();
        end
    end
    %% SETTERS
    function set.stimulus(obj, val)
        obj.stimulus = obj.validate_stimulus(val);
        obj.postset_stimulus()
    end
    function postset_stimulus(obj)
        types.util.dynamictable.syncNamedColumn(obj, 'stimulus');
    end
    function set.stimulus_template(obj, val)
        obj.stimulus_template = obj.validate_stimulus_template(val);
        obj.postset_stimulus_template()
    end
    function postset_stimulus_template(obj)
        types.util.dynamictable.syncNamedColumn(obj, 'stimulus_template');
    end
    %% VALIDATORS
    
    function val = validate_description(obj, val)
        constantValue = 'Table for storing intracellular stimulus related metadata.';
        val = types.util.checkConstant('description', constantValue, val, 'types.core.IntracellularStimuliTable');
    end
    function val = validate_stimulus(obj, val)
        types.util.checkType('stimulus', 'types.core.TimeSeriesReferenceVectorData', val);
    end
    function val = validate_stimulus_template(obj, val)
        types.util.checkType('stimulus_template', 'types.core.TimeSeriesReferenceVectorData', val);
    end
    %% EXPORT
    function refs = export(obj, writer, fullpath, refs)
        refs = export@types.hdmf_common.DynamicTable(obj, writer, fullpath, refs);
        if any(strcmp(refs, fullpath))
            return;
        end
        refs = obj.stimulus.export(writer, [fullpath '/stimulus'], refs);
        if ~isempty(obj.stimulus_template)
            refs = obj.stimulus_template.export(writer, [fullpath '/stimulus_template'], refs);
        end
    end
end

end