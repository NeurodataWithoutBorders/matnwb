function cacheFolder = getCacheFolder()
% getCacheFolder - Get the folder that stores generated types for reuse.
%
%   cacheFolder = matnwb.internal.typecache.getCacheFolder() returns the
%   folder where generated classes are kept, one subfolder per namespace
%   version. The folder is set by the "GeneratedTypesCacheFolder"
%   preference in the "matnwb" group. Without the preference, the folder
%   is "generated-types-cache" in the matnwb root directory. The entries
%   are in its "resources" subfolder (see generateNamespaces).
%
%   Example - Keep the cache outside the matnwb installation:
%
%       setpref("matnwb", "GeneratedTypesCacheFolder", fullfile(userpath, "matnwb-types"))

    % getpref with a default value saves the default as a preference, and
    % every other matnwb folder of this MATLAB release would then use the
    % cache of this one.
    if ispref("matnwb", "GeneratedTypesCacheFolder")
        cacheFolder = string(getpref("matnwb", "GeneratedTypesCacheFolder"));
    else
        cacheFolder = string(fullfile(misc.getMatnwbDir(), "generated-types-cache"));
    end
end
