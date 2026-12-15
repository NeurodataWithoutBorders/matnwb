function warnDeprecated(functionName)
% warnDeprecated - Issue the deprecation warning of a +contrib function.
%
% Syntax:
%   contrib.warnDeprecated(functionName) issues the warning
%   NWB:Contrib:Deprecated, which says that functionName will be removed
%   in MatNWB 3.0.0 and points to NeuroConv and to the archive of +contrib.
%
% Input Arguments:
%   functionName (1,1) string - Full name of the calling function, for
%     example "contrib.tdt.TDT2NWB".
%
% The archive NeurodataWithoutBorders/matnwb-contrib leaves out
% contrib.tdt.TDTbin2mat, which is software by Tucker-Davis Technologies.
% For that function the warning points to TDTMatlabSDK instead.

    arguments
        functionName (1,1) string
    end

    if functionName == "contrib.tdt.TDTbin2mat"
        sourceSentence = "TDT publishes TDTbin2mat in TDTMatlabSDK: " + ...
            "https://github.com/tdtneuro/TDTMatlabSDK.";
    else
        sourceSentence = "The +contrib code is archived at " + ...
            "https://github.com/NeurodataWithoutBorders/matnwb-contrib.";
    end

    warning("NWB:Contrib:Deprecated", ...
        "%s is deprecated and will be removed in MatNWB 3.0.0. The functions in +contrib " + ...
        "are not maintained and have no tests. To convert Blackrock, TDT and other " + ...
        "recordings to NWB, use NeuroConv: https://neuroconv.readthedocs.io/en/main/. " + ...
        "%s To turn off this warning, run warning(""off"", ""NWB:Contrib:Deprecated"").", ...
        functionName, sourceSentence)
end
