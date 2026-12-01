function generateRstForTutorials(options)
% generateRstForTutorials - Generate rst files for tutorial pages.

    arguments
        options.FileNames (1,:) string = string.empty
    end

    docsSourceRootDir = fullfile(misc.getMatnwbDir, 'docs', 'source');
    tempMarkdownExportDir = fullfile(docsSourceRootDir, '_static', 'markdown');

    tutorialConfigFilePath = fullfile(docsSourceRootDir, '_config', 'tutorial_config.json');
    tutorialConfig = jsondecode(fileread(tutorialConfigFilePath));

    tutorialNames = string(fieldnames(tutorialConfig.titles));
    tutorialNames = sort(tutorialNames);

    if ~isempty(options.FileNames)
        tutorialNames = intersect(tutorialNames, options.FileNames, 'stable');
    end

    for i = 1:numel(tutorialNames)
        tutorialName = tutorialNames(i);
        sourceFilePath = fullfile(misc.getMatnwbDir, 'tutorials', tutorialName + ".mlx");
        if ~isfile(sourceFilePath)
            warning('Could not find the live script of tutorial "%s"', tutorialName)
            continue
        end

        generateRstForTutorial(sourceFilePath);
    end

    indexTemplate = fileread(getRstTemplateFile('index_tutorials'));
    data.file_list = strjoin("   " + tutorialNames, newline);

    thisRst = fillTemplate(indexTemplate, data); %#ok<NASGU>
    rstFilePath = fullfile(docsSourceRootDir, 'pages', 'tutorials', ['index', '.rst']); %#ok<NASGU>

    % Commented out because currently this index file is edited manually.
    %filewrite(rstFilePath, thisRst);

    safeRemoveDir(tempMarkdownExportDir)
end

function safeRemoveDir(folderPath)
    if isfolder(folderPath)
        rmdir(folderPath, 's');
    end
end
