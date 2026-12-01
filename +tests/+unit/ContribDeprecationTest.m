classdef ContribDeprecationTest < matlab.unittest.TestCase
% ContribDeprecationTest - Tests that every +contrib function issues NWB:Contrib:Deprecated.

    properties (Constant)
        WarningId = "NWB:Contrib:Deprecated"
    end

    properties (TestParameter)
        contribFunctionName = struct( ...
            "AddNEVFile", "contrib.blackrock.AddNEVFile", ...
            "AddNSFile", "contrib.blackrock.AddNSFile", ...
            "get_channel_info", "contrib.blackrock.get_channel_info", ...
            "AddEyePos", "contrib.mworks.AddEyePos", ...
            "TDT2NWB", "contrib.tdt.TDT2NWB", ...
            "TDTbin2mat", "contrib.tdt.TDTbin2mat", ...
            "addECoG", "contrib.tdt.addECoG", ...
            "addElectrodeTable", "contrib.tdt.addElectrodeTable")
    end

    methods (TestMethodSetup)
        function suppressDeprecationWarning(testCase)
            % lastwarn records a warning even while it is turned off, so the
            % tests read it from lastwarn and keep it out of the test log.
            testCase.applyFixture( ...
                matlab.unittest.fixtures.SuppressedWarningsFixture(testCase.WarningId));
            lastwarn("");
        end
    end

    methods (Test)
        function testFunctionWarnsBeforeUsingInputs(testCase, contribFunctionName)
            % Every +contrib function needs input arguments, so a call
            % without them errors. The warning comes before that error.
            testCase.verifyError(@() feval(contribFunctionName), ?MException)

            [~, warningId] = lastwarn();
            testCase.verifyEqual(string(warningId), testCase.WarningId)
        end

        function testWarningPointsToArchive(testCase)
            contrib.warnDeprecated("contrib.tdt.TDT2NWB");

            warningMessage = string(lastwarn());
            testCase.verifySubstring(warningMessage, "contrib.tdt.TDT2NWB is deprecated")
            testCase.verifySubstring(warningMessage, ...
                "https://github.com/NeurodataWithoutBorders/matnwb-contrib")
        end

        function testTdtReaderWarningPointsToTdtSdk(testCase)
            % The archive leaves out TDTbin2mat, which is TDT software.
            contrib.warnDeprecated("contrib.tdt.TDTbin2mat");

            warningMessage = string(lastwarn());
            testCase.verifySubstring(warningMessage, ...
                "https://github.com/tdtneuro/TDTMatlabSDK")
            testCase.verifyThat(warningMessage, ~matlab.unittest.constraints.ContainsSubstring( ...
                "matnwb-contrib"))
        end
    end
end
