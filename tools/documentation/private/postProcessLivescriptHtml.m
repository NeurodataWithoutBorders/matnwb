function postProcessLivescriptHtml(htmlFile)
    %POSTPROCESSLIVESCRIPHTML Postprocess livescript HTMLs for improved online functionality
    % 
    % This function performs the following actions:
    %   - Fix online livescript crosslinks when using iframes
    %   - Ensures all http and https links will open in top frame and not embedded iframe
    %   - Point links to the MatNWB docs at the docs version the page is served from
    %   - Improve reactivity of embedded images
    %   - Add a copy button to all code blocks
    %   - Remove or renumber the identifiers that differ from export to export
    %
    % Syntax:
    %   postProcessLivescriptHtml(htmlFile)
    %
    % Input:
    %   htmlFile - (1,1) string: Path to the HTML file to process.
    %
    % Example:
    %   postProcessLivescriptHtml("example.html");
    %
    % This will ensure that links in "example.html" with href="https:" 
    % open in the top frame when clicked.

    arguments
        htmlFile (1,1) string {mustBeFile}
    end

    % Read the content of the HTML file
    htmlContent = fileread(htmlFile);

    htmlStaticDir = fileparts(htmlFile);

    % Add custom css for livescripts
    assert(isfile(fullfile(htmlStaticDir, 'css', 'livescript.css')))
    cssLinkElement = '<link rel="stylesheet" href="css/livescript.css">';
    htmlContent = insertAfter(htmlContent, '</title>', [cssLinkElement newline]);

    % Add a javascript function that replaces the
    % "https://matnwb.readthedocs.io/en/latest/" prefix of links to the MatNWB
    % docs with the root of the docs build the page is served from, so that a
    % reader of a versioned build stays in that version. This applies to every
    % page served over http or https, embedded in an iframe or not.
    %
    % For tutorial/livescript htmls which are embedded in an iframe, the
    % function also updates all <a> tags that have a href attribute starting
    % with "http:" or "https:", or ending with ".html", by setting the target
    % attribute to "_top", so that links open in the top frame and not in the
    % iframe.
    %
    % Additionally, in an iframe it will update relative tutorial links to
    % point to the main tutorial pages in the online documentation, instead of
    % pointing to the static htmls (which are embedded as iframes in the main
    % tutorial pages).
    assert(isfile(fullfile(htmlStaticDir, 'js', 'iframe-link-handler.js')))
    htmlContent = appendJavascriptElement(htmlContent, 'js/iframe-link-handler.js');

    % Add JavaScript that creates and handles copy buttons for each code block
    assert(isfile(fullfile(htmlStaticDir, 'js', 'copy-buttons.js')))
    htmlContent = appendJavascriptElement(htmlContent, 'js/copy-buttons.js');

    % MATLAB writes identifiers into the HTML that differ from export to
    % export. Without them, exporting an unchanged live script gives an
    % identical file.
    htmlContent = removeOutputUids(htmlContent);
    htmlContent = renumberVariableEditorIds(htmlContent);

    % Write the modified content back to the HTML file
    try
        fid = fopen(htmlFile, 'wt');
        if fid == -1
            error('Could not open the file for writing: %s', htmlFile);
        end
        fwrite(fid, htmlContent, 'char');
        fclose(fid);
    catch
        error('Could not write to the file: %s', htmlFile);
    end
end

function htmlContent = appendJavascriptElement(htmlContent, jsFilename)
    jsElement = [newline, sprintf('<script src="%s"></script>', jsFilename)];
    htmlContent = insertBefore(htmlContent, '</body></html>', jsElement);
end

function htmlContent = removeOutputUids(htmlContent)
% removeOutputUids - Remove the uid attribute of the elements that wrap displayed outputs
%
% Each output wrapper has a uid attribute with a random value, for example
% uid="FEB9F4BA". Nothing else in the exported HTML refers to the value.

    uidPattern = '(<div[^>]*class\s*=\s*"[^"]*eoOutputWrapper[^"]*")\s+uid="[^"]*"';
    htmlContent = regexprep(htmlContent, uidPattern, '$1');
end

function htmlContent = renumberVariableEditorIds(htmlContent)
% renumberVariableEditorIds - Number the ids of displayed tables in order of appearance
%
% A displayed table has elements with ids such as
% "variableeditor_TableViewModel_27", and the number differs from export to
% export. The numbers are replaced by 1, 2, 3 and so on in the order in
% which they first appear. Ids with equal numbers get equal new numbers.

    idPattern = '(variableeditor_(?:client_Document|views_SummaryBar|TableViewModel)_)(\d+)';
    [idParts, textBetweenIds] = regexp(htmlContent, idPattern, 'tokens', 'split');
    if isempty(idParts)
        return
    end

    idParts = vertcat(idParts{:}); % One row per id: {prefix, number}
    [~, ~, newNumbers] = unique(idParts(:, 2), 'stable');
    newIds = compose("%s%d", string(idParts(:, 1)), newNumbers);

    % Interleave the text between the ids with the renumbered ids.
    textParts = [textBetweenIds; [cellstr(newIds)', {''}]];
    htmlContent = [textParts{:}];
end
