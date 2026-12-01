function parsed = parseGroup(filename, info, exclusions, reader)
% NOTE, group name is in path format so we need to parse that out.
% parsed is either a containers.Map containing properties mapped to values OR a
% typed value
if nargin < 3
    exclusions = io.internal.defaultParseExclusions();
end
if nargin < 4
    reader = io.backend.BackendFactory.createReader(filename);
end

links = containers.Map;
refs = containers.Map;
[~, root] = io.pathParts(info.Name);
[attributeProperties, Type] =...
    io.parseAttributes(filename, info.Attributes, info.Name, exclusions, reader);

%parse datasets
datasetProperties = containers.Map;
for i=1:length(info.Datasets)
    datasetInfo = info.Datasets(i);
    fullPath = [info.Name '/' datasetInfo.Name];
    datasetProperties = [datasetProperties; ...
        io.parseDataset(filename, datasetInfo, fullPath, exclusions, reader)]; %#ok<AGROW>
end

%parse subgroups
groupProperties = containers.Map;
for i=1:length(info.Groups)
    group = info.Groups(i);
    if any(strcmp(group.Name, exclusions.groups))
        continue;
    end
    [~, gname] = io.pathParts(group.Name);
    subg = io.parseGroup(filename, group, exclusions, reader);
    groupProperties(gname) = subg;
end

%create link stub
linkProperties = containers.Map;
for i=1:length(info.Links)
    link = info.Links(i);
    fullPath = [info.Name '/' link.Name];
    assert( io.internal.h5.isValidLinkType(link.Type), ...
        'NWB:ParseGroup:UnsupportedLinkType', ...
        ['An unsupported link type ("%s") is present at the location: %s. ', ...
        'Please report!'], link.Type, fullPath)
    switch link.Type
        case {'soft link', 'hard link'}
            S = reader.readNodeInfo(string(link.Value{1}));
            % Suggested improvement: Use info structure if Link is located in the group (or
            % subgroup) which is currently being parsed.

            typeInfo = io.getNeurodataTypeInfo(S.Attributes);
            fullTargetTypeName = typeInfo.typename;

            lnk = types.untyped.SoftLink(link.Value{1}, fullTargetTypeName);
        case 'external link'
            % A relative target filename resolves against a backend-specific
            % base (see io.backend.base.Reader.getExternalLinkBase), captured
            % here so the link stays valid if the working directory changes.
            lnk = types.untyped.ExternalLink(link.Value{:}, ...
                reader.getExternalLinkBase());
    end
    linkProperties(link.Name) = lnk;
end

if isempty(Type.typename)
    parsed = types.untyped.Set(...
        [attributeProperties; datasetProperties; groupProperties; linkProperties]);
else
    % Translate on-disk names that are reserved MATLAB keywords (e.g. "events")
    % to the valid property identifiers used by the generated class. Done before
    % elide so the names match the class property list during matching.
    groupProperties = io.internal.remapReservedPropertyNames(Type.typename, groupProperties);
    if groupProperties.Count > 0
        %elide group properties
        elided_gprops = elide(groupProperties, properties(Type.typename));
        groupProperties = [groupProperties; elided_gprops];
    end

    typeProperties = [attributeProperties; datasetProperties; groupProperties; linkProperties];
    typeProperties = io.internal.eagerLoadProperties(Type.typename, typeProperties);
    % Translate any remaining reserved-keyword schema names (attributes,
    % datasets, links) to valid property identifiers before constructing.
    typeProperties = io.internal.remapReservedPropertyNames(Type.typename, typeProperties);

    %construct as kwargs and instantiate object
    kwargs = io.map2kwargs(typeProperties);
    if isempty(root)
        %we are root
        if strcmp(Type.name, 'NWBFile')
            % NwbFile is not created with io.createParsedType, which sets the
            % read context for every other type, so set it here.
            [~, contextCleanup] = matnwb.common.validation.internal.context("read"); %#ok<ASGLU>
            [~, targetCleanup] = matnwb.common.validation.internal.validationTarget( ...
                "TypeName", Type.typename, "Path", info.Name); %#ok<ASGLU>
            parsed = NwbFile(kwargs{:});
        else
            file.cloneNwbFileClass(Type.name, Type.typename);
            parsed = io.createParsedType(info.Name, Type.typename, kwargs{:});
        end
        
        return;
    end
    parsed = io.createParsedType(info.Name, Type.typename, kwargs{:});
end
end

%NOTE: SIDE EFFECTS ALTER THE SET
function elided = elide(set, prop, prefix)
%given raw data representation, match to closest property.
% return a typemap of matching typeprops and their prop values to turn into kwargs
% depth first search through the set to construct a possible type prop
if nargin < 3
    prefix = '';
end
elided = containers.Map;
elidekeys = keys(set);
elidevals = values(set);
drop = false(size(elidekeys));
if ~isempty(prefix)
    potentials = strcat(prefix, '_', elidekeys);
else
    potentials = elidekeys;
end
for i=1:length(potentials)
    pvar = potentials{i};
    pvalue = elidevals{i};
    if isa(pvalue, 'containers.Map') || isa(pvalue, 'types.untyped.Set')
        if pvalue.Count == 0
            drop(i) = true;
            continue; %delete
        end
        leads = startsWith(prop, pvar);
        if any(leads)
            %since set has been edited, we bubble up deletion of the old keys.
            subset = elide(pvalue, prop(leads), pvar);
            elided = [elided; subset]; %#ok<AGROW>
            if pvalue.Count == 0
                drop(i) = true;
            elseif any(strcmp(pvar, prop))
                elided(pvar) = pvalue;
                drop(i) = true;
            else
                warning('NWB:Parse:UnmatchedProperty', 'Unable to match property `%s` under prefix `%s`',...
                    pvar, prefix);
            end
        end
    elseif any(strcmp(pvar, prop))
        elided(pvar) = pvalue;
        drop(i) = true;
    end
end
remove(set, elidekeys(drop)); %delete all leftovers that were yielded
end
