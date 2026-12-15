function writeFunctionSignatures(saveDir)
% writeFunctionSignatures - Write the functionSignatures.json file for generated classes.
%
%   matnwb.internal.typecache.writeFunctionSignatures(saveDir) writes
%   saveDir/resources/functionSignatures.json with an entry for the
%   constructor of every class in saveDir/+types. MATLAB reads the file to
%   suggest name-value arguments while the user types a constructor call.
%
%   MATLAB reads functionSignatures.json only from the resources folder next
%   to the outermost namespace folder, +types. When saveDir is the matnwb
%   root directory, that folder also holds the signatures of the matnwb
%   functions, so the file combines the hand-written entries in
%   resources/function_templates/functionSignatures.json with the entries
%   of the generated classes.
%
%   Each generated namespace folder has a fragment with the entries of its
%   classes, written by file.writeNamespace. The file is rebuilt from the
%   fragments, so it always matches the namespaces in saveDir/+types.
%
%   Outside the matnwb root directory, saveDir can be a folder with code of
%   the user. If its functionSignatures.json has entries for other functions
%   than generated classes, the file is left unchanged and the warning
%   NWB:FunctionSignatures:FileNotReplaced is issued.

    arguments
        saveDir (1,1) string
    end

    resourcesFolder = fullfile(saveDir, "resources");
    signaturesPath = fullfile(resourcesFolder, "functionSignatures.json");

    matnwbDir = string(misc.getMatnwbDir());
    if isSameFolder(saveDir, matnwbDir)
        templatePath = fullfile(matnwbDir, "resources", "function_templates", "functionSignatures.json");
        entryBlocks = getObjectContent(readUtf8Text(templatePath));
    elseif hasOtherEntries(signaturesPath)
        warning("NWB:FunctionSignatures:FileNotReplaced", ...
            """%s"" has entries that MatNWB did not write, so it was left unchanged. MATLAB will not " + ...
            "suggest constructor arguments for the generated classes in ""%s"". To get suggestions, " + ...
            "generate the classes in a folder of their own.", signaturesPath, saveDir)
        return
    else
        entryBlocks = """_schemaVersion"": ""1.0.0""";
    end

    fragmentList = dir(fullfile(saveDir, "+types", "+*", matnwb.common.constant.SIGNATUREFRAGMENTFILE));
    [~, sortIndex] = sort(string({fragmentList.folder}));
    fragmentList = fragmentList(sortIndex);
    for iFragment = 1:numel(fragmentList)
        fragmentPath = fullfile(fragmentList(iFragment).folder, fragmentList(iFragment).name);
        fragmentContent = getObjectContent(readUtf8Text(fragmentPath));
        if strlength(fragmentContent) > 0
            entryBlocks(end+1) = fragmentContent; %#ok<AGROW>
        end
    end

    if ~isfolder(resourcesFolder)
        mkdir(resourcesFolder)
    end
    fileText = "{" + newline + strjoin(entryBlocks, "," + newline) + newline + "}" + newline;
    fileId = fopen(signaturesPath, "w", "n", "UTF-8");
    fileCleanup = onCleanup(@() fclose(fileId));
    fprintf(fileId, "%s", fileText);
end

function tf = hasOtherEntries(signaturesPath)
% hasOtherEntries - True if a signatures file has entries for other code than generated classes.

    tf = false;
    if ~isfile(signaturesPath)
        return
    end

    try
        signatures = jsondecode(char(readUtf8Text(signaturesPath)));
    catch
        % MatNWB writes valid JSON, so this file comes from elsewhere.
        tf = true;
        return
    end
    % jsondecode turns "types.core.TimeSeries" into types_core_TimeSeries
    % and "_schemaVersion" into x_schemaVersion.
    entryNames = string(fieldnames(signatures));
    tf = any(~startsWith(entryNames, "types_") & entryNames ~= "x_schemaVersion");
end

function text = readUtf8Text(filePath)
% readUtf8Text - Read a UTF-8 encoded text file.
%
%   fopen takes the encoding in every MATLAB release that matnwb supports.

    [fileId, openMessage] = fopen(filePath, "r", "n", "UTF-8");
    if fileId == -1
        error("NWB:FunctionSignatures:FileNotRead", "Could not read ""%s"": %s", filePath, openMessage)
    end
    fileCleanup = onCleanup(@() fclose(fileId));
    text = string(fread(fileId, [1, Inf], "*char"));
end

function content = getObjectContent(jsonText)
% getObjectContent - Get the text between the outer braces of a JSON object.
%
%   The text is combined as text, not decoded, because the hand-written file
%   repeats a key to declare several signatures for one function, which
%   jsondecode does not keep.

    jsonText = string(jsonText);
    openIndex = strfind(jsonText, "{");
    closeIndex = strfind(jsonText, "}");
    content = strip(extractBetween(jsonText, openIndex(1) + 1, closeIndex(end) - 1));
end

function tf = isSameFolder(folderA, folderB)
    tf = strcmp(getCanonicalPath(folderA), getCanonicalPath(folderB));
end

function canonicalPath = getCanonicalPath(folderPath)
    canonicalPath = string(java.io.File(folderPath).getCanonicalPath());
end
