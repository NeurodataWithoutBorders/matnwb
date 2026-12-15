function generateCore(version, options)
% GENERATECORE - Generate Matlab classes from NWB core schema files
%
% Syntax:
%  GENERATECORE() Generate classes (Matlab m-files) from the
%  NWB core namespace file. By default, generates off of the most recent 
%  nwb-schema release.
%
%  GENERATECORE(version)  Generate classes for the
%  core namespace of the listed version.
%
%  GENERATECORE(__, Name, Value)  Generate classes based on optional 
%  name-value pairs controlling the output .
%
%  A cache of schema data is generated in the ``namespaces`` subdirectory in
%  the matnwb root directory.  This is for allowing cross-referencing
%  classes between multiple namespaces.
%
%  Output files are placed in a ``+types`` subdirectory in the
%  matnwb root directory directory.
%
%  Generated classes are also kept in a cache folder, one entry per
%  namespace version. When classes for the same specification were
%  generated before, by the same version of the generator, they are copied
%  from the cache instead of being generated again. The cache folder is
%  ``generated-types-cache`` in the matnwb root directory, or the folder set
%  with the ``GeneratedTypesCacheFolder`` preference::
%
%     setpref("matnwb", "GeneratedTypesCacheFolder", cacheFolder)
%
%  If the cache folder cannot be written, classes are generated without
%  the cache and the warning ``NWB:TypeCache:CacheNotWritable`` is shown.
%  The cache folder can be deleted at any time: classes are then generated
%  again when they are next needed. ``nwbClearGenerated`` does not
%  delete it.
%
% Usage:
%  Example 1 - Generate core schemas for the latest version of NWB::
%
%    generateCore();
%
%  Example 2 - Generate core schemas for an older version of NWB::
%
%     generateCore('2.2.3');
%
%  Example 3 - Generate and save classes in a custom location::
%
%     %  Generates the core class files in the specified directory.
%     generateCore('savedir', saveDirectory)
%
% See also:
%   generateExtension

    arguments
        version (1,1) string {matnwb.common.mustBeValidSchemaVersion} = "latest"
        options.savedir (1,1) string = misc.getMatnwbDir()
    end

    if version == "latest"
        version = matnwb.common.findLatestSchemaVersion();
    end

    schemaPath = fullfile(misc.getMatnwbDir(), "nwb-schema", version);
    corePath = fullfile(schemaPath, "core", "nwb.namespace.yaml");
    commonPath = fullfile(schemaPath, ...
        "hdmf-common-schema", ...
        "common", ...
        "namespace.yaml");
    assert(isfile(corePath), ...
        'NWB:GenerateCore:MissingCoreSchema', ...
        'Cannot find suitable core namespace for schema version `%s`', ...
        version);

    namespaceFiles = corePath;
    if isfile(commonPath)
        namespaceFiles = [commonPath, namespaceFiles];
    end

    namespaceInfoList = cell(1, numel(namespaceFiles));
    for iFile = 1:numel(namespaceFiles)
        namespaceText = fileread(namespaceFiles(iFile));
        namespaceInfoList{iFile} = spec.generate(namespaceText, fileparts(namespaceFiles(iFile)));
    end
    matnwb.internal.typecache.generateNamespaces([namespaceInfoList{:}], options.savedir)
end
