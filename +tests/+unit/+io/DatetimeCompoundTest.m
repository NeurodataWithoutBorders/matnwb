classdef DatetimeCompoundTest < tests.abstract.NwbTestCase
% DatetimeCompoundTest - Test that a compound dataset with a date member is exported and imported
%
% HDF5 has no date type, so a compound member with dtype isodatetime is stored
% as a variable length string holding an ISO 8601 timestamp.

    methods (TestClassSetup)
        function generateTestSchemas(testCase)
            % Generate the rrs and cs test extensions for use in all tests
            % of this test suite, using fixture for proper cleanup
            testCase.applyTestSchemaFixture('rrs');
            testCase.applyTestSchemaFixture('cs');
        end
    end

    methods (TestMethodSetup)
        function setupMethod(testCase)
            % Use a fixture to create a temporary working directory
            testCase.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);
        end
    end

    methods (Test)
        function testCompoundWithDatetimeMemberIO(testCase)
            timestamps = {'2024-01-01T12:00:00+00:00'; '2024-01-02T12:00:00+00:00'};
            sourceFileName = 'source.h5';
            tests.unit.io.DatetimeCompoundTest.writeSourceDataset( ...
                sourceFileName, '/data', ...
                struct('index', uint32([1; 2]), 'timestamp', {timestamps}));

            % The typed object validates the source dataset from its recorded
            % member types, and export copies the dataset into the file as is.
            nwb = tests.factory.NWBFile();
            sourceStub = types.untyped.DataStub(sourceFileName, '/data');
            nwb.analysis.set('compound', ...
                types.cs.DatetimeCompoundData('data', sourceStub));

            fileName = testCase.getRandomFilename();
            nwbExport(nwb, fileName);

            nwbIn = nwbRead(fileName, 'ignorecache');
            stub = nwbIn.analysis.get('compound').data;

            testCase.verifyClass(stub, 'types.untyped.DataStub')
            testCase.verifyEqual(stub.dataType, ...
                struct('index', 'uint32', 'timestamp', 'char'))

            loaded = stub.load();
            testCase.verifyEqual(loaded.index, uint32([1; 2]))
            testCase.verifyEqual(loaded.timestamp, timestamps)
        end
    end

    methods (Static, Access = private)
        function writeSourceDataset(fileName, datasetPath, data)
        % writeSourceDataset - Write a compound dataset in a new HDF5 file.
        %
        % The date member of data holds ISO 8601 text, which is how an NWB
        % writer stores an isodatetime member.
            fileId = H5F.create(fileName, 'H5F_ACC_TRUNC', 'H5P_DEFAULT', 'H5P_DEFAULT');
            fileCleanup = onCleanup(@() H5F.close(fileId));
            io.writeCompound(fileId, datasetPath, data, 'forceArray');
        end
    end
end
