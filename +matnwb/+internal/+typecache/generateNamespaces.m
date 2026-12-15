function generateNamespaces(namespaceInfoList, saveDir)
% generateNamespaces - Generate classes for namespaces, reusing cached classes.
%
%   matnwb.internal.typecache.generateNamespaces(namespaceInfoList, saveDir)
%   puts the classes for each parsed namespace in namespaceInfoList into
%   saveDir/+types and its specification into saveDir/namespaces.
%   namespaceInfoList is a struct array as returned by spec.generate.
%
%   Classes for a namespace are generated once and kept in the cache folder
%   (see matnwb.internal.typecache.getCacheFolder), in the subfolder
%   resources/<namespace>/<version>/<key>, where <key> is the start of the
%   cache key. Each entry holds a +types folder, and genpath skips folders
%   named "resources", so adding a folder that contains the cache with
%   addpath(genpath(...)) does not put the cached classes on the path.
%
%   Several entries can exist for one namespace version: the same version
%   can be generated from different specifications (the copy bundled with
%   matnwb and the copy embedded in a file by another writer), against
%   different dependencies, or by different versions of the generator. At
%   most three entries are kept per namespace version; writing a fourth
%   removes the one that was used least recently. When the cached classes
%   were made from the same specification, by the same generator and
%   against the same dependencies, they are copied into saveDir instead of
%   being generated again. Otherwise the classes are generated into saveDir
%   and the cache entry is replaced.
%
%   If the classes cannot be stored in the cache folder, for example
%   because it is read-only, they are generated into saveDir without
%   caching and the warning NWB:TypeCache:CacheNotWritable is issued, once
%   per call.
%
%   Namespaces are processed in dependency order. A dependency that is not
%   in namespaceInfoList must already have a specification in
%   saveDir/namespaces.

    arguments
        namespaceInfoList (1,:) struct
        saveDir (1,1) string
    end

    % Entries kept per namespace version. Enough for a few variants in use at
    % the same time, while bounding the growth of the cache.
    maxEntriesPerVersion = 3;
    % Characters of the cache key used as the entry folder name. The record
    % in the folder holds the full key, which a hit must match.
    entryKeyLength = 12;

    namespaceInfoList = sortByDependency(namespaceInfoList);
    generatorHash = matnwb.internal.typecache.computeGeneratorHash();
    cacheFolder = matnwb.internal.typecache.getCacheFolder();

    % Cache keys of the namespaces handled so far, used for their dependents.
    cacheKeys = containers.Map();
    isCacheWritable = true;
    replacedLoadedVersions = strings(1, 0);

    for iNamespace = 1:numel(namespaceInfoList)
        namespaceInfo = namespaceInfoList(iNamespace);
        name = namespaceInfo.name;

        dependencyKeys = getDependencyKeys(namespaceInfo, cacheKeys, saveDir, generatorHash);
        specHash = matnwb.internal.typecache.computeSpecHash(namespaceInfo);
        cacheKey = composeCacheKey(specHash, generatorHash, dependencyKeys);
        cacheKeys(name) = cacheKey;

        replacedLoadedVersions(end+1) = describeLoadedVersionReplacement( ...
            name, namespaceInfo.version, saveDir); %#ok<AGROW>

        versionFolder = fullfile(cacheFolder, "resources", name, namespaceInfo.version);
        entryFolder = fullfile(versionFolder, extractBefore(cacheKey, entryKeyLength + 1));
        if readCacheKey(entryFolder) == cacheKey
            copyFromCache(entryFolder, name, saveDir)
            markAsUsed(entryFolder)
        else
            generateIntoSaveDir(namespaceInfo, saveDir)
            if isCacheWritable
                record = struct( ...
                    "Name", name, ...
                    "Version", namespaceInfo.version, ...
                    "CacheKey", cacheKey, ...
                    "SpecHash", specHash, ...
                    "GeneratorHash", generatorHash, ...
                    "Dependencies", {namespaceInfo.dependencies});
                % The classes are already in saveDir, so any failure to
                % store them in the cache is reported instead of raised.
                try
                    copyToCache(entryFolder, name, saveDir, record)
                    markAsUsed(entryFolder)
                    removeLeastRecentlyUsed(versionFolder, maxEntriesPerVersion)
                catch storeError
                    isCacheWritable = false;
                    warning("NWB:TypeCache:CacheNotWritable", ...
                        "Generated classes could not be stored in the cache folder ""%s"": %s\n" + ...
                        "The classes in ""%s"" were generated without the cache. To cache " + ...
                        "generated classes, set a folder you can write to with " + ...
                        "setpref(""matnwb"", ""GeneratedTypesCacheFolder"", folder).", ...
                        cacheFolder, storeError.message, saveDir)
                end
            end
        end
    end
    matnwb.internal.typecache.writeFunctionSignatures(saveDir)
    rehash()

    replacedLoadedVersions(replacedLoadedVersions == "") = [];
    if ~isempty(replacedLoadedVersions)
        % MATLAB redefines the loaded classes without a warning of its own.
        warning("NWB:TypeCache:LoadedClassesReplaced", ...
            "Classes that were loaded in this MATLAB session were replaced with another version:\n%s\n" + ...
            "If you hold objects created before this point, they now use the classes of the new version " + ...
            "and lose the values of properties that version does not define. To keep such objects, " + ...
            "export them before switching to another schema version.", ...
            strjoin("  " + replacedLoadedVersions, newline))
    end
end

function namespaceInfoList = sortByDependency(namespaceInfoList)
% sortByDependency - Order namespaces so that dependencies come first.
%
%   Only dependencies within namespaceInfoList affect the order.

    names = {namespaceInfoList.name};
    sortedIndices = zeros(1, 0);
    isPlaced = false(size(names));

    while ~all(isPlaced)
        placedThisRound = false;
        for iNamespace = find(~isPlaced)
            dependencies = namespaceInfoList(iNamespace).dependencies;
            unplacedNames = names(~isPlaced);
            if ~any(ismember(dependencies, unplacedNames))
                sortedIndices(end+1) = iNamespace; %#ok<AGROW>
                isPlaced(iNamespace) = true;
                placedThisRound = true;
            end
        end
        assert(placedThisRound, "NWB:TypeCache:CircularDependency", ...
            "The namespaces %s depend on each other in a cycle.", ...
            strjoin(names(~isPlaced), ", "))
    end
    namespaceInfoList = namespaceInfoList(sortedIndices);
end

function dependencyKeys = getDependencyKeys(namespaceInfo, cacheKeys, saveDir, generatorHash)
% getDependencyKeys - Get the cache key of each dependency of a namespace.
%
%   A dependency handled earlier in this call has its key in cacheKeys.
%   Otherwise its key is computed from its specification in saveDir.

    dependencyNames = string(namespaceInfo.dependencies);
    dependencyKeys = strings(size(dependencyNames));
    for iDependency = 1:numel(dependencyNames)
        dependencyName = dependencyNames(iDependency);
        if ~isKey(cacheKeys, dependencyName)
            dependencyInfo = spec.loadCache(dependencyName, "savedir", saveDir);
            assert(~isempty(dependencyInfo), "NWB:Namespace:DependencyMissing", ...
                "Namespace ""%s"" depends on ""%s"", which has not been generated. " + ...
                "Generate ""%s"" first, with generateCore or generateExtension.", ...
                namespaceInfo.name, dependencyName, dependencyName)
            dependencyKeys(iDependency) = ...
                computeSavedCacheKey(dependencyInfo, cacheKeys, saveDir, generatorHash);
        else
            dependencyKeys(iDependency) = cacheKeys(dependencyName);
        end
    end
end

function cacheKey = computeSavedCacheKey(namespaceInfo, cacheKeys, saveDir, generatorHash)
% computeSavedCacheKey - Compute the cache key of a namespace whose specification is in saveDir.

    dependencyKeys = getDependencyKeys(namespaceInfo, cacheKeys, saveDir, generatorHash);
    specHash = matnwb.internal.typecache.computeSpecHash(namespaceInfo);
    cacheKey = composeCacheKey(specHash, generatorHash, dependencyKeys);
    cacheKeys(namespaceInfo.name) = cacheKey; %#ok<NASGU> containers.Map is a handle
end

function cacheKey = composeCacheKey(specHash, generatorHash, dependencyKeys)
% composeCacheKey - Combine the hashes that determine the generated classes.
%
%   Generated classes copy information from the classes they extend, so the
%   key includes the keys of all dependencies, and through them the keys of
%   their dependencies.

    lines = ["spec:" + specHash, "generator:" + generatorHash, ...
        "dependency:" + sort(dependencyKeys(:))'];
    cacheKey = matnwb.internal.typecache.computeSha256(strjoin(lines, newline));
end

function description = describeLoadedVersionReplacement(name, newVersion, saveDir)
% describeLoadedVersionReplacement - Describe a version switch of classes that are in use.
%
%   Returns "<name> <previous version> -> <new version>" when MATLAB has
%   loaded classes of the namespace from saveDir and saveDir holds another
%   version than newVersion, and "" otherwise. Replacing the classes then
%   changes objects created earlier: they take the class definitions of the
%   new version, and lose the values of properties it does not define.

    description = "";
    previousVersion = readGeneratedVersion(name, saveDir);
    if previousVersion == "" || previousVersion == newVersion
        return
    end

    [~, ~, loadedClassNames] = inmem();
    classPrefix = "types." + misc.str2validName(char(name)) + ".";
    loadedClassNames = string(loadedClassNames(startsWith(loadedClassNames, classPrefix)));
    if isempty(loadedClassNames)
        return
    end

    % Classes of the same name may be loaded from another folder on the path.
    loadedClassFolder = fileparts(which(loadedClassNames(1)));
    if ~strcmp(getCanonicalPath(loadedClassFolder), getCanonicalPath(getTypesFolder(saveDir, name)))
        return
    end

    description = sprintf("%s %s -> %s", name, previousVersion, newVersion);
end

function version = readGeneratedVersion(name, saveDir)
% readGeneratedVersion - Read the version of a namespace in saveDir, or "" if there is none.
    cachePath = fullfile(saveDir, "namespaces", name + ".mat");
    if isfile(cachePath)
        cache = load(cachePath, "version");
        version = string(cache.version);
    else
        version = "";
    end
end

function canonicalPath = getCanonicalPath(folderPath)
    canonicalPath = string(java.io.File(folderPath).getCanonicalPath());
end

function cacheKey = readCacheKey(entryFolder)
% readCacheKey - Read the cache key of a cache entry, or "" if there is none.
%
%   The record file is written last, so an entry without one is incomplete.

    recordPath = fullfile(entryFolder, "record.json");
    if isfile(recordPath)
        record = jsondecode(fileread(recordPath));
        cacheKey = string(record.CacheKey);
    else
        cacheKey = "";
    end
end

function generateIntoSaveDir(namespaceInfo, saveDir)
% generateIntoSaveDir - Generate classes for a namespace into saveDir.

    % Remove classes of the version generated earlier, which the new version
    % may not define.
    removeFolderIfPresent(getTypesFolder(saveDir, namespaceInfo.name))

    spec.saveCache(namespaceInfo, saveDir);
    file.writeNamespace(namespaceInfo.name, saveDir);
end

function copyFromCache(entryFolder, name, saveDir)
% copyFromCache - Copy the classes and specification of a cache entry into saveDir.

    targetTypesFolder = getTypesFolder(saveDir, name);
    removeFolderIfPresent(targetTypesFolder)
    copyfile(getTypesFolder(entryFolder, name), targetTypesFolder)
    makeWritableForUser(targetTypesFolder)

    namespacesFolder = fullfile(saveDir, "namespaces");
    if ~isfolder(namespacesFolder)
        mkdir(namespacesFolder)
    end
    targetSpecPath = fullfile(namespacesFolder, name + ".mat");
    copyfile(fullfile(entryFolder, "namespace.mat"), targetSpecPath)
    makeWritableForUser(targetSpecPath)
end

function makeWritableForUser(fileOrFolder)
% makeWritableForUser - Give the current user write access to a file, or a folder and its contents.
%
%   copyfile keeps the permissions of the source, so classes copied from a
%   read-only cache are read-only, and generating another version into
%   saveDir could not replace them.

    if ispc
        % fileattrib takes a subset of users on UNIX only.
        users = "";
    else
        users = "u";
    end
    fileattrib(fileOrFolder, "+w", users, "s")
end

function copyToCache(entryFolder, name, saveDir, record)
% copyToCache - Store the classes just generated in saveDir as a cache entry.
%
%   An existing folder for the entry is incomplete (readCacheKey found no
%   matching record), so it is replaced.

    removeFolderIfPresent(entryFolder)
    mkdir(entryFolder)
    copyfile(getTypesFolder(saveDir, name), getTypesFolder(entryFolder, name))
    copyfile(fullfile(saveDir, "namespaces", name + ".mat"), fullfile(entryFolder, "namespace.mat"))

    % Write the record last: its presence marks the entry as complete.
    recordPath = fullfile(entryFolder, "record.json");
    [fileId, openMessage] = fopen(recordPath, "w");
    if fileId == -1
        error("NWB:TypeCache:RecordNotWritten", "Could not write ""%s"": %s", recordPath, openMessage)
    end
    fileCleanup = onCleanup(@() fclose(fileId));
    fwrite(fileId, jsonencode(record, "PrettyPrint", true), "char");
end

function markAsUsed(entryFolder)
% markAsUsed - Record the time an entry was last written or copied from.
%
%   The time is stored as text, because file modification times can have
%   a resolution of a second, which cannot order entries used in quick
%   succession.
%
%   In a cache folder that cannot be written, the time is not recorded.
%   Entries can still be copied from such a folder, and the time is only
%   used to choose which entries to remove, which needs write access too.
    fileId = fopen(fullfile(entryFolder, "last-used.txt"), "w");
    if fileId == -1
        return
    end
    fileCleanup = onCleanup(@() fclose(fileId));
    fprintf(fileId, "%.6f", posixtime(datetime("now")));
end

function removeLeastRecentlyUsed(versionFolder, maxEntryCount)
% removeLeastRecentlyUsed - Keep only the most recently used entries of a namespace version.
%
%   An entry without a time of last use, such as an incomplete one, counts
%   as the least recently used.
    listing = dir(versionFolder);
    listing = listing([listing.isdir] & ~ismember({listing.name}, {'.', '..'}));
    if numel(listing) <= maxEntryCount
        return
    end

    entryFolders = string(fullfile(versionFolder, {listing.name}));
    lastUsedTimes = zeros(size(entryFolders));
    for iEntry = 1:numel(entryFolders)
        lastUsedPath = fullfile(entryFolders(iEntry), "last-used.txt");
        if isfile(lastUsedPath)
            lastUsedTimes(iEntry) = str2double(fileread(lastUsedPath));
        end
    end
    [~, newestFirst] = sort(lastUsedTimes, "descend");
    for iEntry = newestFirst(maxEntryCount+1:end)
        rmdir(entryFolders(iEntry), "s")
    end
end

function typesFolder = getTypesFolder(rootFolder, namespaceName)
    typesFolder = fullfile(rootFolder, "+types", "+" + misc.str2validName(char(namespaceName)));
end

function removeFolderIfPresent(folderPath)
    if isfolder(folderPath)
        rmdir(folderPath, "s")
    end
end
