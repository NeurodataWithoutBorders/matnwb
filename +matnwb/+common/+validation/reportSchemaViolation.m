function reportSchemaViolation(errorId, message, causes, options)
% reportSchemaViolation - Raise a schema-validation issue as an error or warning.
%   By default, schema violations are errors. During read/deserialization,
%   they are warnings so existing files remain readable. Callers can request
%   warning behavior for specific backwards-compatible validators, but write
%   validation always errors.
%
%   Callers pass a fully formed, context-neutral message describing the
%   violation. Optional CAUSES (an array of MException objects) are attached
%   as causes when erroring, and their messages are appended to the text when
%   warning, because warnings cannot carry structured causes.

    arguments
        errorId (1,1) string
        message (1,1) string
        causes (1,:) MException = MException.empty(1, 0)
        options.WarnInsteadOfError (1,1) logical = false
    end

    import matnwb.common.validation.internal.ValidationContext

    validationContext = matnwb.common.validation.internal.context();
    isReadContext = validationContext == ValidationContext.READ;
    isWriteContext = validationContext == ValidationContext.WRITE;

    if ~isWriteContext && (isReadContext || options.WarnInsteadOfError)
        % Export validates in the write context, where every violation is an
        % error, so the note states that consequence instead of advising a fix.
        if isReadContext
            exportNote = "Note: The value is kept as read. Exporting this object " + ...
                "raises an error until the value is corrected.";
        else
            exportNote = "Note: Exporting this object raises an error until this is corrected.";
        end

        fullMessage = "";

        target = matnwb.common.validation.internal.validationTarget();
        if isReadContext && ~isempty(target)
            targetMessage = sprintf( ...
                'Validation failed while reading object of type "%s" at file location "%s":', ...
                target.TypeName, target.Path);
            fullMessage = string(targetMessage) + newline;
        end

        fullMessage = fullMessage + message;
        for iCause = 1:numel(causes)
            fullMessage = fullMessage + " " + string(causes(iCause).message);
        end

        fullMessage = fullMessage + " " + newline + exportNote;

        warning(errorId, '%s', fullMessage)
    else
        exception = MException(errorId, '%s', message);
        for iCause = 1:numel(causes)
            exception = exception.addCause(causes(iCause));
        end
        throw(exception)
    end
end
