function matnwb_exportTutorials(options)
% matnwb_exportTutorials - Export mlx tutorial files to the specified output format
%
% Note: This function will ignore the following live scripts:
%  - convertTrials.mlx : needs the CRCNS ALM-3 dataset, located through the
%    CRCNS_ALM3_ROOT_PATH environment variable
%  - basicUsage.mlx : depends on output from convertTrials.mlx
%  - read_demo.mlx : depends on external data, potentially slow
%  - remote_read.mlx : Uses nwbRead on s3 url, potentially very slow]
%
%   To export all livescripts (assuming you have made sure the above-mentioned 
%   files will run) call the function with IgnoreFiles set to empty, i.e:
%       matnwb_exportTutorials(..., "IgnoreFiles", string.empty)
%
% WARNING: 
%   This function invokes evalin('base','clearvars')
%   which removes **all** variables from the MATLAB base workspace.
%
% Live Scripts store the variables they create in the base workspace, and
% their associated class definitions remain in memory. If this function then
% runs another Live Script that introduces a *different* version of the same
% classes, MATLAB can raise errors due to schema-version conflicts.
%
% Clearing the base workspace before each run prevents these conflicts by
% unloading the existing class definitions, so the new versions can load
% cleanly.

    arguments
        options.ExportFormat (1,:) string {mustStartWithDot} = [".m", ".html", ".rst"]
        options.Expression (1,1) string = "*" % Filter by expression
        options.FileNames (1,:) string = string.empty % Filter by file names
        options.FilePaths (1,:) string = string.empty % Export specified files
        options.IgnoreFiles (1,:) string = ["convertTrials", "basicUsage", "read_demo", "remote_read"];
        options.RunLivescript (1,1) logical = true
    end

    EXPORT_FOLDERS = dictionary(...
        '.m', fullfile(misc.getMatnwbDir, "tutorials", "private", "mcode"), ...
        '.html', fullfile(misc.getMatnwbDir, "docs", "source", "_static", "html", "tutorials"), ...
        '.rst', fullfile(misc.getMatnwbDir, "docs", "source", "pages", "tutorials"));
    
    [exportFormat, targetFolderNames] = deal(options.ExportFormat);

    targetFolderNames = extractAfter(targetFolderNames, ".");
    nwbTutorialDir = fullfile(misc.getMatnwbDir, "tutorials");
    targetFolderPaths = fullfile(nwbTutorialDir, targetFolderNames);
    
    for i = 1:numel(exportFormat)
        if isKey(EXPORT_FOLDERS, exportFormat(i))
            targetFolderPaths(i) = EXPORT_FOLDERS(exportFormat(i));
        end
        if ~isfolder(targetFolderPaths(i)); mkdir(targetFolderPaths(i)); end
    end
    
    if isempty(options.FilePaths)
        if endsWith(options.Expression, "*")
            expression = options.Expression + ".mlx";
        else
            expression = options.Expression + "*.mlx";
        end
    
        L = dir(fullfile(nwbTutorialDir, expression));
        filePaths = string( fullfile({L.folder}, {L.name}) );
    else
        filePaths = options.FilePaths;
    end

    [~, fileNames] = fileparts(filePaths);
    if ~isempty(options.FileNames)
        [fileNames, iA] = intersect(fileNames, options.FileNames, 'stable');
        filePaths = filePaths(iA);
    end
        
    if ~isempty(options.IgnoreFiles)
        [~, fileNames] = fileparts(filePaths);
        [fileNames, iA] = setdiff(fileNames, options.IgnoreFiles, 'stable');
        filePaths = filePaths(iA);
    end

    % Go to a temporary directory, so that tutorials are exported in a
    % temporary folder which is cleaned up afterwards
    currentDir = pwd();
    cleanupWorkdir = onCleanup(@(fp) cd(currentDir));
    % With the recycle state on, delete moves a file to the recycle folder.
    % convertTrials deletes its previous output file of about 9 GB, so
    % deleted files are removed permanently while the live scripts run.
    recycleState = recycle('off');
    recycleCleanupObj = onCleanup(@() recycle(recycleState));

    % Each call gets a folder of its own. A call removes its folder when it
    % finishes, and a folder shared with a call in another MATLAB session
    % would still be the current folder of that call.
    tempDir = tempname();
    mkdir(tempDir)
    disp('Changing into temporary directory:')
    cd(tempDir)

    cleanupDeleteTempFiles = onCleanup(@(fp) rmdir(tempDir, 's'));
    disp(tempDir)

    % A live script can call a function file that sits next to it in the
    % tutorials folder. The current folder is the temporary directory, so
    % the tutorials folder goes on the search path while the live scripts
    % run.
    if ~ismember(nwbTutorialDir, string(strsplit(path, pathsep)))
        addpath(nwbTutorialDir)
        cleanupSearchPath = onCleanup(@() rmpath(nwbTutorialDir));
    end

    evalin('base','clearvars')

    for i = 1:numel(filePaths)
        % Ensure we are using the latest version of the schemas
        nwbClearGenerated(); generateCore();

        sourcePath = char( fullfile(filePaths(i)) );
        if options.RunLivescript
            fprintf('Running livescript "%s"\n', fileNames(i))
            matlab.internal.liveeditor.executeAndSave(sourcePath);
            % Livescripts are run in the base workspace, and will drop created 
            % NWB types there. We need to clear those because some
            % livescripts will generate types using different schema
            % versions, and this can lead to errors in livescript runs due
            % to schema version conflicts.
            evalin('base','clearvars')
            assertLiveScriptRanWithoutError(sourcePath)
        end
        
        for j = 1:numel(exportFormat)
            targetFilePath = fullfile(targetFolderPaths(j), fileNames(i) + exportFormat(j));
            fprintf('Exporting livescript "%s" to "%s"\n', fileNames(i), exportFormat(j))
            if strcmp(exportFormat(j), '.rst') % Custom export/conversion needed
                generateRstForTutorial(string(sourcePath))
            else
                export(sourcePath, targetFilePath);
            end
            if strcmp(exportFormat(j), '.html')
                postProcessLivescriptHtml(targetFilePath)
            end
        end
    end
end

function assertLiveScriptRanWithoutError(liveScriptPath)
% assertLiveScriptRanWithoutError - Raise an error if the last run of a live script failed.
%
% A live script that fails does not raise an error where it is run. It saves
% the error as one of its outputs. A live script file is a zip archive, and
% its part matlab/output.xml holds the outputs and the status of the last
% run: "error" if the run stopped with an error, "ready" otherwise.

    unzipFolder = tempname();
    cleanupUnzipFolder = onCleanup(@() rmdir(unzipFolder, 's'));
    unzip(liveScriptPath, unzipFolder);
    runOutputs = fileread(fullfile(unzipFolder, 'matlab', 'output.xml'));

    if contains(runOutputs, '<outputStatus>error</outputStatus>')
        errorText = extractBetween(runOutputs, ...
            '<type>error</type><outputData><text>', '</text>');
        % The text is XML, in which these five characters are written as
        % entities.
        errorText = replace(errorText, ...
            {'&lt;', '&gt;', '&quot;', '&apos;', '&amp;'}, {'<', '>', '"', '''', '&'});
        error('NWB:ExportTutorials:LiveScriptError', ...
            ['The live script "%s" stopped with an error when it was run:\n%s\n', ...
            'The file is saved with the outputs of that run, and it was not exported.'], ...
            liveScriptPath, strjoin(errorText, newline))
    end
end

function mustStartWithDot(value)
    for i = 1:numel(value)
        assert(startsWith(value(i), '.'), ...
            'Value must be a file extension starting with a period, e.g ".html"')
    end
end
