function rstText = convertTutorialMarkdownToRst(markdownFilePath, options)
% convertTutorialMarkdownToRst - Convert the Markdown export of a tutorial live script to reStructuredText
%
% Syntax:
%   rstText = convertTutorialMarkdownToRst(markdownFilePath, Name=Value)
%
% Input Arguments:
%   markdownFilePath - (1,1) string: Path of the Markdown file that MATLAB
%     exported from the live script.
%
% Name-Value Arguments:
%   MediaRelativePath - (1,1) string: Path from the tutorial page to the
%     folder that holds the images of the tutorial.
%   ImageNames - (1,:) string: File names of the images of the tutorial.
%   ImageDisplayWidths - (1,:) double: Width in pixels of each image in
%     ImageNames. NaN for an image without a known width.
%
% Output Arguments:
%   rstText - (1,1) string: The body of the tutorial page.
%
% The conversion is done by pandoc with the Lua filter
% tools/documentation/_pandoc_filters/tutorialMarkdownToRst.lua, which
% writes images, links and code blocks the way the MatNWB docs need them.
%
% Requires pandoc 3.0 or later on the system path (https://pandoc.org).

    arguments
        markdownFilePath (1,1) string {mustBeFile}
        options.MediaRelativePath (1,1) string = ""
        options.ImageNames (1,:) string = string.empty
        options.ImageDisplayWidths (1,:) double = double.empty
    end

    assertPandocIsAvailable()

    workFolder = string(tempname());
    mkdir(workFolder)
    cleanupWorkFolder = onCleanup(@() rmdir(workFolder, 's'));

    markdownText = prepareMarkdownForPandoc(string(fileread(markdownFilePath)));
    preparedMarkdownFilePath = fullfile(workFolder, "tutorial.md");
    writelines(markdownText, preparedMarkdownFilePath)

    luaFilterFilePath = fullfile(misc.getMatnwbDir, "tools", "documentation", ...
        "_pandoc_filters", "tutorialMarkdownToRst.lua");
    rstFilePath = fullfile(workFolder, "tutorial.rst");

    % --list-tables writes a table as a list-table directive, which has no
    % column borders to keep aligned with the cell contents.
    % --shift-heading-level-by=1 keeps the headings of the tutorial below
    % the page title, which the page template writes.
    command = sprintf(['pandoc --from=gfm --to=rst --wrap=none --list-tables ', ...
        '--shift-heading-level-by=1 --lua-filter="%s" ', ...
        '--metadata="media_path=%s" --metadata="image_widths=%s" ', ...
        '--output="%s" "%s"'], ...
        luaFilterFilePath, options.MediaRelativePath, ...
        formatImageWidths(options.ImageNames, options.ImageDisplayWidths), ...
        rstFilePath, preparedMarkdownFilePath);

    [status, commandOutput] = system(command);
    if status ~= 0
        error('NWB:ConvertTutorialMarkdownToRst:PandocFailed', ...
            'pandoc could not convert "%s":\n%s', markdownFilePath, commandOutput)
    end

    rstText = strip(string(fileread(rstFilePath)), newline);
end

function markdownText = prepareMarkdownForPandoc(markdownText)
% prepareMarkdownForPandoc - Remove what the Markdown export of MATLAB adds for other viewers

    % The table of contents of the live script links to anchors in the
    % Markdown file. The tutorial page has a table of contents of its own.
    markdownText = regexprep(markdownText, ...
        '<a name="beginToc"></a>.*?<a name="endToc"></a>', '');
    markdownText = regexprep(markdownText, '<a name="[^"]*"></a>', '');

    % The first heading is the title of the live script. The page template
    % writes the page title.
    markdownText = regexprep(markdownText, '^# [^\n]*\n', '', 'lineanchors', 'once');

    % MATLAB indents a list item that follows an image with non-breaking
    % spaces. Markdown reads an indented line as a code block.
    markdownText = regexprep(markdownText, '^(&nbsp;|&emsp;)+[ \t]*', '', 'lineanchors');
    markdownText = replace(markdownText, ["&nbsp;", "&emsp;"], " ");
end

function widthPairs = formatImageWidths(imageNames, imageDisplayWidths)
% formatImageWidths - Format image widths as "name=width" pairs separated by commas

    numWidths = min(numel(imageNames), numel(imageDisplayWidths));
    imageNames = imageNames(1:numWidths);
    imageDisplayWidths = imageDisplayWidths(1:numWidths);

    hasWidth = ~isnan(imageDisplayWidths);
    widthPairs = strjoin(imageNames(hasWidth) + "=" + round(imageDisplayWidths(hasWidth)), ",");
end

function assertPandocIsAvailable()
% assertPandocIsAvailable - Raise an error if pandoc 3.0 or later is not on the system path

    MINIMUM_MAJOR_VERSION = 3; % The --list-tables option was added in pandoc 3.0

    [status, commandOutput] = system('pandoc --version');
    if status ~= 0
        error('NWB:ConvertTutorialMarkdownToRst:PandocNotFound', ...
            ['Generating a tutorial page requires pandoc, and the command "pandoc" ', ...
            'was not found. Install pandoc %d.0 or later (https://pandoc.org/installing.html) ', ...
            'and make sure its folder is on the system path of MATLAB (see getenv("PATH")).'], ...
            MINIMUM_MAJOR_VERSION)
    end

    pandocVersion = regexp(commandOutput, '(?<major>\d+)\.\d+', 'names', 'once');
    if isempty(pandocVersion) || str2double(pandocVersion.major) < MINIMUM_MAJOR_VERSION
        error('NWB:ConvertTutorialMarkdownToRst:PandocTooOld', ...
            ['Generating a tutorial page requires pandoc %d.0 or later. ', ...
            'The installed version is:\n%s'], ...
            MINIMUM_MAJOR_VERSION, strtok(commandOutput, newline))
    end
end
