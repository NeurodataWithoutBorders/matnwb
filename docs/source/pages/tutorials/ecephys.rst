.. _ecephys-tutorial:

Extracellular Electrophysiology 🎬
==================================

.. image:: https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg
   :target: https://matlab.mathworks.com/open/github/v1?repo=NeurodataWithoutBorders/matnwb&file=tutorials/ecephys.mlx
   :alt: Open in MATLAB Online
.. image:: https://img.shields.io/badge/View-Rendered_Live_Script-blue
   :target: ../../_static/html/tutorials/ecephys.html
   :alt: View rendered Live Script
.. image:: https://img.shields.io/badge/View-Youtube-red
   :target: https://www.youtube.com/watch?v=W8t4_quIl1k&ab_channel=NeurodataWithoutBorders
   :alt: View tutorial on YouTube

.. contents:: On this page
   :local:
   :depth: 2

About This Tutorial
-------------------

This tutorial describes storage of hypothetical data from extracellular electrophysiology experiments in NWB for the following data categories:

- Raw voltage recording
- Local field potential (LFP) and filtered electrical signals
- Spike times

Before You Begin
----------------

It is recommended to first work through the :doc:`Introduction to MatNWB tutorial <intro>`, which demonstrates installing MatNWB and creating an NWB file with subject information, animal position, and trials, as well as writing and reading NWB files in MATLAB.

**Important**: The dimensions of timeseries data in MatNWB should be defined in the opposite order of how it is defined in the nwb-schemas. In NWB, time is always stored in the first dimension of the data, whereas in MatNWB time should be stored in the last dimension of the data. This is explained in more detail here: :doc:`MatNWB \<-> HDF5 Dimension Mapping <dimensionMapNoDataPipes>`.

Setting up the NWB File
-----------------------

An NWB file represents a single session of an experiment. Each file must have a ``session_description``, ``identifier``, and ``session_start_time``. Create a new :doc:`NWBFile </pages/functions/NwbFile>` object these required fields along with any additional metadata. In MatNWB, arguments are specified using MATLAB's keyword argument pair convention, where each argument name is followed by its value.

.. code:: matlab

   nwb = NwbFile( ...
       'session_description', 'mouse in open exploration',...
       'identifier', 'Mouse5_Day3', ...
       'session_start_time', datetime(2018, 4, 25, 2, 30, 3, 'TimeZone', 'local'), ...
       'timestamps_reference_time', datetime(2018, 4, 25, 3, 0, 45, 'TimeZone', 'local'), ...
       'general_experimenter', 'Last Name, First Name', ... % optional
       'general_session_id', 'session_1234', ... % optional
       'general_institution', 'University of My Institution', ... % optional
       'general_related_publications', {'DOI:10.1016/j.neuron.2016.12.011'}); % optional
   nwb

.. code:: text

   nwb = 
     NwbFile with properties:

                                                nwb_version: '2.11.0'
                                           file_create_date: []
                                                 identifier: 'Mouse5_Day3'
                                        session_description: 'mouse in open exploration'
                                         session_start_time: 2018-04-25T02:30:03.000000+02:00
                                  timestamps_reference_time: 2018-04-25T03:00:45.000000+02:00
                                                acquisition: [0x1 types.untyped.Set]
                                                   analysis: [0x1 types.untyped.Set]
                                                    events_: [0x1 types.untyped.Set]
                                                    general: [0x1 types.untyped.Set]
                                    general_data_collection: ''
                                            general_devices: [0x1 types.untyped.Set]
                                     general_devices_models: [0x1 types.untyped.Set]
                             general_experiment_description: ''
                                       general_experimenter: 'Last Name, First Name'
                                 general_external_resources: []
                                general_extracellular_ephys: [0x1 types.untyped.Set]
                     general_extracellular_ephys_electrodes: []
                                        general_institution: 'University of My Institution'
                                general_intracellular_ephys: [0x1 types.untyped.Set]
        general_intracellular_ephys_experimental_conditions: []
                      general_intracellular_ephys_filtering: ''
       general_intracellular_ephys_intracellular_recordings: []
                    general_intracellular_ephys_repetitions: []
          general_intracellular_ephys_sequential_recordings: []
        general_intracellular_ephys_simultaneous_recordings: []
                    general_intracellular_ephys_sweep_table: []
                                           general_keywords: ''
                                                general_lab: ''
                                              general_notes: ''
                                       general_optogenetics: [0x1 types.untyped.Set]
                                     general_optophysiology: [0x1 types.untyped.Set]
                                       general_pharmacology: ''
                                           general_protocol: ''
                               general_related_publications: {'DOI:10.1016/j.neuron.2016.12.011'}
                                         general_session_id: 'session_1234'
                                             general_slices: ''
                                      general_source_script: ''
                            general_source_script_file_name: ''
                                           general_stimulus: ''
                                            general_subject: []
                                            general_surgery: ''
                                              general_virus: ''
                                   general_was_generated_by: ''
                                                  intervals: [0x1 types.untyped.Set]
                                           intervals_epochs: []
                                    intervals_invalid_times: []
                                           intervals_trials: []
                                                 processing: [0x1 types.untyped.Set]
                                                    scratch: [0x1 types.untyped.Set]
                                      stimulus_presentation: [0x1 types.untyped.Set]
                                         stimulus_templates: [0x1 types.untyped.Set]
                                                      units: []

Subject Information
~~~~~~~~~~~~~~~~~~~

It is also recommended to store information about the experimental subject in the file. Create a :doc:`Subject </pages/neurodata_types/core/Subject>` object to store metadata about the subject, then assign it to ``nwb.general_subject``.

.. code:: matlab

   subject = types.core.Subject( ...
       'subject_id', '005', ...
       'age', 'P90D', ...
       'description', 'mouse 5', ...
       'species', 'Mus musculus', ...
       'sex', 'M' ...
   );
   nwb.general_subject = subject;

Electrode Information
---------------------

In order to store extracellular electrophysiology data, you first must create an electrodes table describing the electrodes that generated this data. Extracellular electrodes are stored in an ``electrodes`` table, which is also a :doc:`DynamicTable </pages/neurodata_types/hdmf_common/DynamicTable>`. ``electrodes`` has several required fields: ``x``, ``y``, ``z``, ``impedance``, ``location``, ``filtering``, and ``electrode_group``.

The electrodes table references a required :doc:`ElectrodeGroup </pages/neurodata_types/core/ElectrodeGroup>`, which is used to represent a group of electrodes. Before creating an :doc:`ElectrodeGroup </pages/neurodata_types/core/ElectrodeGroup>`, you must define a :doc:`Device </pages/neurodata_types/core/Device>` object. The fields ``description``, ``serial_number`` and ``model`` are optional, but recommended. The ``model`` property can contain a :doc:`DeviceModel </pages/neurodata_types/core/DeviceModel>` object which stores information about the device model. This property can be useful when searching a set of NWB files or a data archive for all files that use a specific device model (e.g., Neuropixels probe).

.. code:: matlab

   device_model = types.core.DeviceModel( ...
        'manufacturer', 'Array Technologies', ...
        'model_number', 'PRB_1_4_0480_123', ...
        'description', 'Neurovoxels 0.99 - A 12-channel array with 4 shanks and 3 channels per shank' ...
   );
   % Add device model to nwb object
   nwb.general_devices_models.set('Neurovoxels 0.99', device_model);

.. code:: matlab


   device = types.core.Device(...
       'description', 'A 12-channel array with 4 shanks and 3 channels per shank', ...
       'serial_number', '1234567890', ...
       'model', device_model ...
   );

   % Add device to nwb object
   nwb.general_devices.set('array', device);

Electrodes Table
~~~~~~~~~~~~~~~~

.. image:: ../../_static/tutorials/media/ecephys/image_0.png
   :class: tutorial-media
   :width: 576px
   :alt: image_0.png

Since this is a :doc:`DynamicTable </pages/neurodata_types/hdmf_common/DynamicTable>`, we can add additional metadata fields. We will be adding a "label" column to the table.

.. code:: matlab

   numShanks = 4;
   numChannelsPerShank = 3;
   numChannels = numShanks * numChannelsPerShank;

   electrodesDynamicTable = types.core.ElectrodesTable(...
       'colnames', {'location', 'group', 'group_name', 'label'}, ...
       'description', 'all electrodes');

   for iShank = 1:numShanks
       shankGroupName = sprintf('shank%d', iShank);
       electrodeGroup = types.core.ElectrodeGroup( ...
           'description', sprintf('electrode group for %s', shankGroupName), ...
           'location', 'brain area', ...
           'device', types.untyped.SoftLink(device) ...
       );
       
       nwb.general_extracellular_ephys.set(shankGroupName, electrodeGroup);
       for iElectrode = 1:numChannelsPerShank
           electrodesDynamicTable.addRow( ...
               'location', 'Primary visual area', ...
               'group', types.untyped.ObjectView(electrodeGroup), ...
               'group_name', shankGroupName, ...
               'label', sprintf('%s-electrode%d', shankGroupName, iElectrode));
       end
   end
   electrodesDynamicTable.toTable() % Display the table

.. list-table::
   :header-rows: 1

   * - 
     - id
     - location
     - group
     - group_name
     - label
   * - 1
     - 0
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank1'
     - 'shank1-electrode1'
   * - 2
     - 1
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank1'
     - 'shank1-electrode2'
   * - 3
     - 2
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank1'
     - 'shank1-electrode3'
   * - 4
     - 3
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank2'
     - 'shank2-electrode1'
   * - 5
     - 4
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank2'
     - 'shank2-electrode2'
   * - 6
     - 5
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank2'
     - 'shank2-electrode3'
   * - 7
     - 6
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank3'
     - 'shank3-electrode1'
   * - 8
     - 7
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank3'
     - 'shank3-electrode2'
   * - 9
     - 8
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank3'
     - 'shank3-electrode3'
   * - 10
     - 9
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank4'
     - 'shank4-electrode1'
   * - 11
     - 10
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank4'
     - 'shank4-electrode2'
   * - 12
     - 11
     - 'Primary visual area'
     - 1x1 ObjectView
     - 'shank4'
     - 'shank4-electrode3'

.. code:: matlab

   nwb.general_extracellular_ephys_electrodes = electrodesDynamicTable;

Links
~~~~~

In the above loop, we create :doc:`ElectrodeGroup </pages/neurodata_types/core/ElectrodeGroup>` objects. The ``electrodes`` table then uses an ``ObjectView`` in each row to link to the corresponding :doc:`ElectrodeGroup </pages/neurodata_types/core/ElectrodeGroup>` object. An ``ObjectView`` is a construct that enables linking one neurodata type to another, allowing a neurodata type to reference another within the NWB file.

Recorded Extracellular Signals
------------------------------

Voltage data are stored using the :doc:`ElectricalSeries </pages/neurodata_types/core/ElectricalSeries>` class, a subclass of the :doc:`TimeSeries </pages/neurodata_types/core/TimeSeries>` class specialized for voltage data.

Referencing Electrodes
~~~~~~~~~~~~~~~~~~~~~~

In order to create our :doc:`ElectricalSeries </pages/neurodata_types/core/ElectricalSeries>` object, we first need to reference a set of rows in the ``electrodes`` table to indicate which electrode (channel) each entry in the electrical series were recorded from. We will do this by creating a :doc:`DynamicTableRegion </pages/neurodata_types/hdmf_common/DynamicTableRegion>`, which is a type of link that allows you to reference specific rows of a :doc:`DynamicTable </pages/neurodata_types/hdmf_common/DynamicTable>`, such as the ``electrodes`` table, using row indices.

Create a :doc:`DynamicTableRegion </pages/neurodata_types/hdmf_common/DynamicTableRegion>` that references all rows of the ``electrodes`` table.

.. code:: matlab

   electrode_table_region = types.hdmf_common.DynamicTableRegion( ...
       'table', types.untyped.ObjectView(electrodesDynamicTable), ...
       'description', 'all electrodes', ...
       'data', (0:length(electrodesDynamicTable.id.data)-1)');

Raw Voltage Data
~~~~~~~~~~~~~~~~

Now create an :doc:`ElectricalSeries </pages/neurodata_types/core/ElectricalSeries>` object to hold acquisition data collected during the experiment.

.. image:: ../../_static/tutorials/media/ecephys/image_1.png
   :class: tutorial-media
   :width: 840px
   :alt: image_1.png

.. code:: matlab

   raw_electrical_series = types.core.ElectricalSeries( ...
       'starting_time', 0.0, ... % seconds
       'starting_time_rate', 30000., ... % Hz
       'data', randn(numChannels, 3000), ... % nChannels x nTime
       'electrodes', electrode_table_region, ...
       'data_unit', 'volts');

This is the voltage data recorded directly from our electrodes, so it goes in the acquisition group.

.. code:: matlab

   nwb.acquisition.set('ElectricalSeries', raw_electrical_series);

Processed Extracellular Electrical Signals
------------------------------------------

LFP
~~~

LFP refers to data that has been low-pass filtered, typically below 300 Hz. This data may also be downsampled. Because it is filtered and potentially resampled, it is categorized as processed data. LFP data would also be stored in an :doc:`ElectricalSeries </pages/neurodata_types/core/ElectricalSeries>`. To help data analysis and visualization tools know that this :doc:`ElectricalSeries </pages/neurodata_types/core/ElectricalSeries>` object represents LFP data, we store it inside an :doc:`LFP </pages/neurodata_types/core/LFP>` object and then place the :doc:`LFP </pages/neurodata_types/core/LFP>` object in a :doc:`ProcessingModule </pages/neurodata_types/core/ProcessingModule>` named ``'ecephys'``. This is analogous to how we stored the :doc:`SpatialSeries </pages/neurodata_types/core/SpatialSeries>` object inside of a :doc:`Position </pages/neurodata_types/core/Position>` object and stored the :doc:`Position </pages/neurodata_types/core/Position>` object in a :doc:`ProcessingModule </pages/neurodata_types/core/ProcessingModule>` named ``'behavior'`` in the :doc:`behavior <behavior>` tutorial

.. image:: ../../_static/tutorials/media/ecephys/image_2.png
   :class: tutorial-media
   :width: 1311px
   :alt: image_2.png

.. code:: matlab

   % The electrode table region created above is reused here. Wrapping it in a
   % SoftLink writes a link to that region instead of a second copy of it, so
   % both series refer to the same object in the file.
   lfp_electrical_series = types.core.ElectricalSeries( ...
       'starting_time', 0.0, ... % seconds
       'starting_time_rate', 1000., ... % Hz
       'data', randn(numChannels, 100), ... nChannels x nTime
       'filtering', 'Low-pass filter at 300 Hz', ...
       'electrodes', types.untyped.SoftLink(electrode_table_region), ...
       'data_unit', 'volts');

   lfp = types.core.LFP('ElectricalSeries', lfp_electrical_series);

   ecephys_module = types.core.ProcessingModule(...
       'description', 'extracellular electrophysiology');

   ecephys_module.nwbdatainterface.set('LFP', lfp);
   nwb.processing.set('ecephys', ecephys_module);

Other Types of Filtered Electrical Signals
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

If your acquired data is filtered for frequency ranges other than LFP—such as Gamma or Theta—you can store the result in an :doc:`ElectricalSeries </pages/neurodata_types/core/ElectricalSeries>` and encapsulate it within a :doc:`FilteredEphys </pages/neurodata_types/core/FilteredEphys>` object instead of the :doc:`LFP </pages/neurodata_types/core/LFP>` object.

.. code:: matlab

   % Generate filtered data
   filtered_data = randn(50, 12); % 50 time points, 12 channels
   filtered_data = permute(filtered_data, [2, 1]); % permute timeseries for matnwb

   % Create an ElectricalSeries object
   filtered_electrical_series = types.core.ElectricalSeries( ...
       'description', 'Data filtered in the theta range', ...
       'data', filtered_data, ...
       'electrodes', types.untyped.SoftLink(electrode_table_region), ...
       'filtering', 'Band-pass filtered between 4 and 8 Hz', ...
       'starting_time', 0.0, ...
       'starting_time_rate', 200.0 ...
       );

   % Create a FilteredEphys object and add the filtered electrical series
   filtered_ephys = types.core.FilteredEphys();
   filtered_ephys.electricalseries.set('FilteredElectricalSeries', filtered_electrical_series);

   % Add the FilteredEphys object to the ecephys module
   ecephys_module.nwbdatainterface.set('FilteredEphys', filtered_ephys);

Decomposition of LFP Data into Frequency Bands
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

In some cases, you may want to further process the LFP data and decompose the signal into different frequency bands for additional downstream analyses. You can then store the processed data from these spectral analyses using a :doc:`DecompositionSeries </pages/neurodata_types/core/DecompositionSeries>` object. This object allows you to include metadata about the frequency bands and metric used (e.g., ``power``, ``phase``, ``amplitude``), as well as link the decomposed data to the original :doc:`TimeSeries </pages/neurodata_types/core/TimeSeries>` signal the data was derived from.

In this tutorial, the examples for :doc:`FilteredEphys </pages/neurodata_types/core/FilteredEphys>` and :doc:`DecompositionSeries </pages/neurodata_types/core/DecompositionSeries>` may appear similar. However, the key difference is that :doc:`DecompositionSeries </pages/neurodata_types/core/DecompositionSeries>` is specialized for storing the results of spectral analyses of timeseries data in general, whereas :doc:`FilteredEphys </pages/neurodata_types/core/FilteredEphys>` is defined specifically as a container for filtered electrical signals.

**Note**: When adding data to a :doc:`DecompositionSeries </pages/neurodata_types/core/DecompositionSeries>`, the ``data`` argument is assumed to be 3D where the first dimension is time, the second dimension is channels, and the third dimension is bands. As mentioned in the beginning of this tutorial, in MatNWB the data needs to be permuted because the dimensions are written to file in reverse order (See the :doc:`dimensionMapNoDataPipes <dimensionMapNoDataPipes>` tutorial)

.. code:: matlab

   % Define the frequency bands of interest (in Hz):
   band_names = {'theta'; 'beta'; 'gamma'};
   band_mean = [8; 21; 55];
   band_stdev = [2; 4.5; 12.5];
   band_limits = [band_mean - 2*band_stdev, band_mean + 2*band_stdev];

   % The bands should be added to the DecompositionSeries as a dynamic table
   bands = table(band_names, band_mean, band_stdev, band_limits, ...
       'VariableNames', {'band_name', 'band_mean', 'band_stdev', 'band_limits'})

.. list-table::
   :header-rows: 1

   * - 
     - band_name
     - band_mean
     - band_stdev
     - band_limits
     - 
   * - 
     - 
     - 
     - 
     - 1
     - 2
   * - 1
     - 'theta'
     - 8
     - 2
     - 4
     - 12
   * - 2
     - 'beta'
     - 21
     - 4.5000
     - 12
     - 30
   * - 3
     - 'gamma'
     - 55
     - 12.5000
     - 30
     - 80

.. code:: matlab

   bands = util.table2nwb( bands, 'Frequency bands for lfp', 'types.core.FrequencyBandsTable');

   % Generate random phase data for the demonstration.
   phase_data = randn(50, 12, numel(band_names)); % 50 samples, 12 channels, 3 frequency bands
   phase_data = permute(phase_data, [3,2,1]); % See dimensionMapNoDataPipes tutorial

   decomp_series = types.core.DecompositionSeries(...
       'data', phase_data, ...
       'bands', bands, ...
       'metric', 'phase', ...
       'starting_time', 0.0, ... % seconds
       'starting_time_rate', 1000.0, ... % Hz
       'source_channels', types.untyped.SoftLink(electrode_table_region), ...
       'source_timeseries', lfp_electrical_series);

   % Add decomposition series to ecephys module
   ecephys_module.nwbdatainterface.set('theta', decomp_series);

Spike Times and Extracellular Events
------------------------------------

Sorted Spike Times
~~~~~~~~~~~~~~~~~~

Spike times are stored in a :doc:`Units </pages/neurodata_types/core/Units>` table, a specialization of the :doc:`DynamicTable </pages/neurodata_types/hdmf_common/DynamicTable>` class. The default :doc:`Units </pages/neurodata_types/core/Units>` table is located at ``/units`` in the HDF5 file. You can add columns to the :doc:`Units </pages/neurodata_types/core/Units>` table just like you did for ``electrodes`` and ``trials`` (see :doc:`convertTrials <convertTrials>`). Here, we generate some random spike time data and populate the table. Note: Spike times of a :doc:`Units </pages/neurodata_types/core/Units>` table should be sorted in ascending order.

.. code:: matlab

   num_cells = 10;
   spike_times = cell(1, num_cells);
   for iShank = 1:num_cells
       spike_times{iShank} = sort( rand(1, randi([16, 28])), 'ascend');
   end
   spike_times

.. list-table::
   :header-rows: 1

   * - 
     - 1
     - 2
     - 3
     - 4
     - 5
     - 6
     - 7
     - 8
     - 9
     - 10
   * - 1
     - 1x24 double
     - 1x24 double
     - 1x18 double
     - 1x23 double
     - 1x25 double
     - 1x22 double
     - 1x28 double
     - 1x21 double
     - 1x25 double
     - 1x21 double

Ragged Arrays
^^^^^^^^^^^^^

Spike times are an example of a ragged array- it's like a matrix, but each row has a different number of elements. We can represent this type of data as an indexed column of the :doc:`Units </pages/neurodata_types/core/Units>` table. These indexed columns have two components, the :doc:`VectorData </pages/neurodata_types/hdmf_common/VectorData>` object that holds the data and the :doc:`VectorIndex </pages/neurodata_types/hdmf_common/VectorIndex>` object that holds the indices in the vector that indicate the row breaks. A ``RaggedArrayColumn`` creates both objects from a cell array with one cell per row. It is passed to the table under the name of the column. For more information about ragged arrays, see the **"Ragged array columns in a table constructor"** section of the `ragged array how-to guide <../../pages/how_to/ragged_arrays.html#ragged-array-columns-in-a-table-constructor>`__.

.. image:: ../../_static/tutorials/media/ecephys/image_3.png
   :class: tutorial-media
   :width: 703px
   :alt: image_3.png

.. code:: matlab

   spike_times_resolution = 1/20000; % If original sampling rate was 20 kHz 

   nwb.units = types.core.Units( ...
       'colnames', {'spike_times'}, ...
       'description', 'units table', ...
       'spike_times_resolution', spike_times_resolution, ...
       'spike_times', types.untyped.RaggedArrayColumn(spike_times, 'Description', 'Spike times per unit, in seconds') ...
   );

   nwb.units.toTable()

.. list-table::
   :header-rows: 1

   * - 
     - id
     - spike_times
   * - 1
     - 0
     - 24x1 double
   * - 2
     - 1
     - 24x1 double
   * - 3
     - 2
     - 18x1 double
   * - 4
     - 3
     - 23x1 double
   * - 5
     - 4
     - 25x1 double
   * - 6
     - 5
     - 22x1 double
   * - 7
     - 6
     - 28x1 double
   * - 8
     - 7
     - 21x1 double
   * - 9
     - 8
     - 25x1 double
   * - 10
     - 9
     - 21x1 double

Unsorted Spike Times
~~~~~~~~~~~~~~~~~~~~

While the :doc:`Units </pages/neurodata_types/core/Units>` table is used to store spike times and waveform data for spike-sorted, single-unit activity, you may also want to store spike times and waveform snippets of unsorted spiking activity. This is useful for recording multi-unit activity detected via threshold crossings during data acquisition. Such information can be stored using :doc:`SpikeEventSeries </pages/neurodata_types/core/SpikeEventSeries>` objects.

.. code:: matlab

   % In the SpikeEventSeries the dimensions should be ordered as 
   % [num_events, num_channels, num_samples].
   % Define spike snippets: 20 events, 3 channels, 40 samples per event. 
   spike_snippets = rand(20, 3, 40);
   % Permute spike snippets (See dimensionMapNoDataPipes tutorial)
   spike_snippets = permute(spike_snippets, [3,2,1]) 

.. code:: text

   spike_snippets = 
   spike_snippets(:,:,1) =

       0.3499    0.0227    0.1817
       0.9690    0.2726    0.8938
       0.3474    0.6020    0.5982
       0.3179    0.7388    0.3881
       0.7677    0.6396    0.5232
       0.4514    0.7404    0.4288
       0.0049    0.5804    0.3455
       0.8156    0.2402    0.1863
       0.0350    0.1887    0.4330
       0.2901    0.1815    0.4609
       0.2929    0.9195    0.3200
       0.8313    0.2361    0.4907
       0.8421    0.6032    0.8215
       0.1730    0.5210    0.2679
       0.7004    0.2354    0.7740
       0.1951    0.6905    0.1315
       0.0568    0.7566    0.6559
       0.3016    0.7616    0.8908
       0.7571    0.7245    0.2005
       0.4214    0.1150    0.5347
       0.5815    0.1898    0.9975
       0.1561    0.5220    0.8708
       0.6042    0.4575    0.8598
       0.1048    0.6037    0.8020
       0.0499    0.9917    0.6385
       0.9790    0.4511    0.8127
       0.7550    0.0539    0.5886
       0.0774    0.5899    0.1624
       0.3398    0.9651    0.6857
       0.1047    0.4619    0.5290
       0.6810    0.9731    0.1920
       0.5816    0.4636    0.5861
       0.6081    0.5712    0.8730
       0.3513    0.0659    0.3548
       0.6439    0.0550    0.4439
       0.5447    0.3947    0.6404
       0.4591    0.9700    0.4503
       0.3045    0.0879    0.7745
       0.1106    0.0349    0.7059
       0.7816    0.4086    0.5693

   spike_snippets(:,:,2) =

       0.7048    0.9266    0.4278
       0.8469    0.1677    0.1562
       0.5416    0.6814    0.6820
       0.2348    0.2821    0.7911
       0.5691    0.6095    0.3432
       0.6745    0.1840    0.2288
       0.3858    0.7700    0.5405
       0.3910    0.0734    0.8260
       0.6443    0.9111    0.1236
       0.9005    0.4296    0.6665
       0.6805    0.0380    0.4587
       0.5999    0.7878    0.0885
       0.2015    0.5051    0.7043
       0.0446    0.5220    0.2642
       0.5144    0.2537    0.6370
       0.4301    0.9878    0.1798
       0.6280    0.6374    0.7583
       0.7625    0.0403    0.2856
       0.7827    0.0389    0.2731
       0.2626    0.3483    0.2653
       0.4353    0.3551    0.6215
       0.5443    0.9922    0.6489
       0.6024    0.1956    0.9051
       0.8427    0.2428    0.0789
       0.0966    0.3149    0.7377
       0.9133    0.2299    0.6590
       0.0280    0.3573    0.5648
       0.9409    0.9143    0.3472
       0.9018    0.3465    0.1253
       0.2018    0.1260    0.2404
       0.9269    0.4519    0.2003
       0.5730    0.4970    0.6213
       0.8586    0.4381    0.4287
       0.8923    0.9482    0.9396
       0.9731    0.1267    0.0671
       0.3199    0.5935    0.7783
       0.7828    0.0059    0.7794
       0.6663    0.4581    0.9672
       0.2310    0.6868    0.8122
       0.4715    0.3555    0.0662

   spike_snippets(:,:,3) =

       0.6474    0.5724    0.2231
       0.5318    0.9807    0.0773
       0.0889    0.9761    0.6015
       0.3836    0.1342    0.6413
       0.0551    0.3157    0.5829
       0.2861    0.8512    0.3771
       0.5525    0.2077    0.0744
       0.8813    0.6027    0.3047
       0.5395    0.8953    0.9153
       0.8332    0.9756    0.3115
       0.2328    0.4288    0.5545
       0.4113    0.5557    0.0039
       0.7663    0.3242    0.7651
       0.1864    0.5375    0.2052
       0.5102    0.8409    0.0479
       0.0260    0.7345    0.0030
       0.3784    0.3981    0.7919
       0.3323    0.5769    0.7987
       0.2238    0.6284    0.2168
       0.8576    0.6228    0.5180
       0.7045    0.2822    0.2653
       0.3873    0.6534    0.8928
       0.2990    0.3048    0.1891
       0.8871    0.1839    0.7017
       0.3157    0.2519    0.2515
       0.3249    0.4758    0.1172
       0.6422    0.7690    0.1809
       0.5221    0.3712    0.0307
       0.6741    0.5869    0.6523
       0.5553    0.7502    0.5354
       0.4282    0.2870    0.4825
       0.0670    0.1634    0.2618
       0.7059    0.2671    0.7508
       0.6343    0.0484    0.5577
       0.6750    0.4014    0.5357
       0.1031    0.9414    0.1951
       0.4354    0.0933    0.4876
       0.1550    0.1222    0.5372
       0.4752    0.2539    0.7212
       0.3263    0.2570    0.2018

   spike_snippets(:,:,4) =

       0.1434    0.8957    0.6892
       0.5303    0.6792    0.3299
       0.6394    0.5446    0.3029
       0.2769    0.8801    0.0269
       0.8012    0.0775    0.3415
       0.7278    0.6934    0.9955
       0.8917    0.7443    0.4437
       0.0042    0.4889    0.5568
       0.9961    0.8403    0.3221
       0.6657    0.6740    0.3971
       0.6825    0.1106    0.5080
       0.1736    0.9913    0.2207
       0.5370    0.6407    0.7669
       0.3961    0.4991    0.3239
       0.0930    0.2454    0.2922
       0.6411    0.7080    0.9470
       0.3305    0.9248    0.0164
       0.2433    0.7008    0.8762
       0.1575    0.7887    0.5883
       0.5979    0.2091    0.8660
       0.6511    0.4102    0.6069
       0.3895    0.5355    0.6113
       0.3804    0.3179    0.5148
       0.4862    0.1592    0.8001
       0.9033    0.4448    0.6547
       0.5495    0.2714    0.2794
       0.6929    0.6143    0.5115
       0.2802    0.2841    0.0350
       0.3258    0.2939    0.2728
       0.5484    0.6442    0.4307
       0.4934    0.3934    0.2394
       0.6760    0.0589    0.7529
       0.6512    0.6917    0.8896
       0.5841    0.1705    0.6306
       0.5468    0.5233    0.5540
       0.7608    0.5502    0.6837
       0.5430    0.8940    0.1211
       0.4290    0.8067    0.7768
       0.9180    0.3101    0.8249
       0.2384    0.2936    0.8390

   spike_snippets(:,:,5) =

       0.0227    0.8846    0.3081
       0.4695    0.0614    0.2083
       0.5142    0.3264    0.3233
       0.4766    0.2374    0.0843
       0.4749    0.5060    0.8318
       0.8784    0.0695    0.2877
       0.2615    0.4697    0.6910
       0.8176    0.8841    0.8905
       0.4192    0.2578    0.0182
       0.6555    0.7429    0.7920
       0.7279    0.2265    0.6672
       0.0726    0.4875    0.6416
       0.3889    0.0338    0.8206
       0.1554    0.5521    0.0236
       0.6018    0.2087    0.5491
       0.0255    0.6259    0.1333
       0.6248    0.9828    0.7276
       0.3826    0.5302    0.1892
       0.5862    0.9677    0.1419
       0.0022    0.4408    0.9715
       0.1249    0.8169    0.9342
       0.2163    0.7749    0.0624
       0.2830    0.6052    0.2696
       0.4842    0.7454    0.3131
       0.5761    0.8900    0.5952
       0.8508    0.3537    0.5307
       0.2322    0.5839    0.9647
       0.4169    0.2227    0.4800
       0.8594    0.1279    0.9567
       0.4138    0.8091    0.6651
       0.4523    0.9836    0.1701
       0.0074    0.4922    0.9765
       0.7852    0.9752    0.2340
       0.7337    0.5315    0.8233
       0.5916    0.1987    0.2607
       0.8585    0.2602    0.7114
       0.6588    0.8657    0.8058
       0.5448    0.1437    0.1363
       0.6009    0.4840    0.8889
       0.1683    0.2749    0.7240

   spike_snippets(:,:,6) =

       0.1887    0.7678    0.4501
       0.7531    0.4754    0.2117
       0.0105    0.6433    0.1576
       0.9450    0.8269    0.5695
       0.4408    0.5492    0.8615
       0.0336    0.9369    0.1315
       0.7191    0.9854    0.0659
       0.3456    0.2093    0.8769
       0.9510    0.2087    0.9255
       0.2458    0.1462    0.7029
       0.0917    0.1646    0.5616
       0.9688    0.3929    0.5694
       0.1083    0.0603    0.6040
       0.6725    0.1927    0.2130
       0.0106    0.7743    0.9038
       0.5701    0.4448    0.5778
       0.3320    0.6760    0.6277
       0.0590    0.4898    0.4004
       0.5190    0.0130    0.3077
       0.8565    0.3111    0.8684
       0.4061    0.2083    0.5577
       0.4939    0.4034    0.7264
       0.4653    0.4654    0.1449
       0.0573    0.4110    0.6260
       0.1707    0.0768    0.5391
       0.7238    0.3637    0.7323
       0.2905    0.7046    0.5473
       0.2646    0.0531    0.0241
       0.7035    0.0017    0.4153
       0.3828    0.4951    0.6429
       0.0112    0.1216    0.9337
       0.5767    0.1648    0.3568
       0.4156    0.9055    0.8030
       0.3495    0.1414    0.8949
       0.7026    0.4659    0.9095
       0.2603    0.6538    0.7573
       0.5387    0.4051    0.1886
       0.2211    0.2312    0.3114
       0.2543    0.8277    0.3437
       0.1405    0.2477    0.7619

   spike_snippets(:,:,7) =

       0.5020    0.1776    0.1429
       0.9259    0.0700    0.0400
       0.7178    0.7009    0.5971
       0.3365    0.4316    0.9264
       0.9238    0.7397    0.2612
       0.7449    0.5528    0.5117
       0.0528    0.3843    0.5694
       0.3073    0.6741    0.4110
       0.9927    0.3482    0.6506
       0.1116    0.3662    0.7461
       0.5746    0.4627    0.7129
       0.2855    0.7947    0.5606
       0.1852    0.8944    0.0834
       0.1806    0.4122    0.9656
       0.8944    0.3009    0.7063
       0.3273    0.4278    0.6046
       0.9000    0.4736    0.8320
       0.5920    0.2394    0.6989
       0.8477    0.9060    0.4957
       0.0090    0.8987    0.0527
       0.0115    0.1328    0.3439
       0.7164    0.0280    0.7949
       0.2902    0.3710    0.2989
       0.0608    0.2231    0.1163
       0.0803    0.3157    0.0866
       0.7330    0.6571    0.8264
       0.2056    0.5102    0.5544
       0.5246    0.8982    0.8769
       0.9194    0.1817    0.5827
       0.3046    0.9821    0.5704
       0.9420    0.3976    0.6810
       0.7627    0.7908    0.8712
       0.1124    0.6732    0.9614
       0.8405    0.2556    0.3987
       0.1161    0.7584    0.0121
       0.7130    0.5428    0.7929
       0.0391    0.3239    0.4396
       0.9453    0.7069    0.2121
       0.4432    0.4353    0.4728
       0.5324    0.3038    0.3231

   spike_snippets(:,:,8) =

       0.2067    0.4594    0.8119
       0.8989    0.3867    0.9829
       0.6938    0.3839    0.5774
       0.4041    0.4124    0.1447
       0.2578    0.9358    0.0361
       0.6919    0.5322    0.7337
       0.7742    0.9849    0.4501
       0.2955    0.9612    0.0656
       0.1991    0.4314    0.4335
       0.9532    0.0158    0.5742
       0.2220    0.3460    0.9708
       0.8243    0.9811    0.0316
       0.0468    0.3868    0.5135
       0.8710    0.2067    0.1139
       0.0563    0.7812    0.9860
       0.9832    0.4880    0.7868
       0.7896    0.1107    0.1639
       0.2708    0.3801    0.6508
       0.5580    0.9243    0.0086
       0.8061    0.8663    0.2333
       0.1855    0.8372    0.4362
       0.4364    0.8592    0.2600
       0.8291    0.9387    0.8577
       0.1931    0.6926    0.0824
       0.5469    0.9192    0.9890
       0.9414    0.2797    0.2294
       0.8432    0.5763    0.1938
       0.4058    0.1994    0.6784
       0.6078    0.2709    0.7016
       0.9706    0.3927    0.7104
       0.7827    0.7184    0.7585
       0.3516    0.2513    0.0816
       0.8022    0.5867    0.1631
       0.0678    0.8910    0.4574
       0.0970    0.4114    0.7253
       0.4576    0.7610    0.6725
       0.2467    0.2331    0.5074
       0.4646    0.7787    0.7313
       0.1641    0.3155    0.6730
       0.0071    0.7440    0.7191

   spike_snippets(:,:,9) =

       0.8360    0.6226    0.9406
       0.3510    0.6247    0.2151
       0.5764    0.9003    0.8167
       0.3834    0.8876    0.6178
       0.1539    0.0062    0.3681
       0.8752    0.3252    0.3163
       0.7268    0.5188    0.0178
       0.2491    0.8431    0.8473
       0.8703    0.5975    0.7470
       0.7989    0.2438    0.6209
       0.0886    0.7655    0.9160
       0.8604    0.2853    0.6261
       0.4561    0.1317    0.5305
       0.7679    0.1795    0.2392
       0.1880    0.8950    0.3932
       0.6893    0.4474    0.8631
       0.0246    0.9714    0.9827
       0.1428    0.2149    0.1341
       0.2565    0.2493    0.5431
       0.0128    0.0759    0.9831
       0.7665    0.6811    0.7386
       0.9094    0.8721    0.4132
       0.0695    0.9124    0.8577
       0.3562    0.4486    0.2098
       0.8335    0.2766    0.0782
       0.6732    0.0600    0.9226
       0.0953    0.9656    0.2695
       0.5536    0.7143    0.8193
       0.3175    0.1239    0.2877
       0.8327    0.4988    0.1756
       0.9615    0.7196    0.4760
       0.8264    0.1853    0.8790
       0.3442    0.4202    0.6488
       0.1433    0.7198    0.4785
       0.6249    0.8338    0.8565
       0.5158    0.6809    0.1197
       0.6416    0.2386    0.5008
       0.4678    0.6882    0.8496
       0.5891    0.7050    0.1102
       0.0718    0.2238    0.2126

   spike_snippets(:,:,10) =

       0.6730    0.4708    0.0137
       0.8528    0.8994    0.3991
       0.8081    0.0867    0.2170
       0.3388    0.3100    0.3649
       0.0271    0.1615    0.4711
       0.2412    0.7324    0.0633
       0.3915    0.7209    0.7671
       0.8225    0.5932    0.2361
       0.6982    0.3774    0.0616
       0.2591    0.8471    0.1995
       0.1913    0.7986    0.3834
       0.5335    0.4478    0.6442
       0.9352    0.7934    0.5407
       0.4676    0.6651    0.2227
       0.2353    0.1871    0.5626
       0.2257    0.6194    0.5374
       0.8475    0.4648    0.8082
       0.6501    0.5734    0.7150
       0.5238    0.9664    0.3912
       0.5468    0.4124    0.4441
       0.1401    0.2445    0.2344
       0.4531    0.9305    0.9399
       0.3820    0.9668    0.1392
       0.9337    0.6442    0.1539
       0.1425    0.6237    0.0885
       0.4884    0.3690    0.3675
       0.1907    0.1474    0.9295
       0.2707    0.7314    0.1959
       0.5085    0.7382    0.1342
       0.7667    0.3699    0.0484
       0.5169    0.6828    0.9437
       0.8029    0.3070    0.7562
       0.7029    0.5377    0.6163
       0.3970    0.3987    0.4001
       0.8858    0.4560    0.5231
       0.3268    0.5139    0.7126
       0.1754    0.9566    0.6252
       0.0760    0.1184    0.4989
       0.5242    0.5383    0.1373
       0.8520    0.5105    0.2951

   spike_snippets(:,:,11) =

       0.0168    0.4933    0.4434
       0.7473    0.7807    0.0616
       0.0378    0.0379    0.1725
       0.5827    0.7531    0.8168
       0.2354    0.9169    0.3319
       0.8263    0.3022    0.8670
       0.5731    0.2588    0.5547
       0.2515    0.6007    0.0566
       0.2255    0.9653    0.2168
       0.5006    0.9039    0.9002
       0.9952    0.6363    0.2898
       0.6527    0.8805    0.5455
       0.5320    0.8095    0.3755
       0.4204    0.6042    0.6518
       0.0646    0.8361    0.2897
       0.3218    0.8637    0.6005
       0.5776    0.6675    0.6303
       0.9194    0.9769    0.9013
       0.2546    0.5187    0.5516
       0.3971    0.9081    0.2859
       0.4471    0.6424    0.1774
       0.4287    0.6025    0.3579
       0.4061    0.5751    0.2936
       0.5783    0.8174    0.8784
       0.9029    0.4918    0.0155
       0.3432    0.2625    0.0380
       0.7631    0.7754    0.1030
       0.7923    0.2289    0.4570
       0.8627    0.8091    0.8617
       0.1734    0.2540    0.9934
       0.8568    0.5181    0.6730
       0.1047    0.8753    0.4050
       0.6495    0.3767    0.2184
       0.0679    0.0405    0.8440
       0.1370    0.9127    0.5926
       0.3973    0.4285    0.3745
       0.8558    0.6197    0.9261
       0.2890    0.6667    0.6694
       0.7461    0.1314    0.8390
       0.6030    0.6152    0.3161

   spike_snippets(:,:,12) =

       0.4823    0.6879    0.5548
       0.2267    0.5801    0.4469
       0.3204    0.2596    0.6636
       0.4982    0.8260    0.5684
       0.8051    0.0836    0.6989
       0.7994    0.2111    0.6588
       0.3797    0.9644    0.0190
       0.4047    0.4923    0.8410
       0.6001    0.3247    0.7550
       0.0523    0.3286    0.0980
       0.0034    0.2556    0.2754
       0.9620    0.7956    0.8461
       0.0262    0.2391    0.7937
       0.9131    0.0344    0.9427
       0.1531    0.8684    0.2399
       0.3591    0.6632    0.1344
       0.0930    0.0405    0.7236
       0.9242    0.1379    0.6468
       0.1406    0.2408    0.6510
       0.2885    0.0909    0.5771
       0.3584    0.0622    0.1572
       0.4973    0.2010    0.0637
       0.4779    0.4286    0.8697
       0.0557    0.8966    0.3945
       0.3917    0.5064    0.9542
       0.8683    0.4206    0.6489
       0.2149    0.6896    0.1836
       0.0319    0.6884    0.4490
       0.0078    0.5339    0.3074
       0.0169    0.3103    0.8725
       0.6433    0.0780    0.4763
       0.0641    0.0929    0.6144
       0.0007    0.1184    0.9869
       0.7694    0.9747    0.3408
       0.6548    0.0973    0.4959
       0.5167    0.8449    0.2306
       0.4321    0.0572    0.0086
       0.8290    0.5171    0.4301
       0.1448    0.7612    0.3939
       0.3958    0.2612    0.1939

   spike_snippets(:,:,13) =

       0.1185    0.0342    0.3223
       0.8442    0.6861    0.7401
       0.4148    0.3241    0.3116
       0.5345    0.5100    0.9863
       0.0568    0.3540    0.3001
       0.8019    0.1511    0.1454
       0.3684    0.9274    0.3410
       0.6532    0.6668    0.0966
       0.0192    0.5780    0.2273
       0.4138    0.0888    0.2954
       0.3167    0.0015    0.7786
       0.3584    0.0081    0.7987
       0.6259    0.4743    0.3473
       0.3039    0.9837    0.8784
       0.3836    0.7341    0.7155
       0.8288    0.6641    0.1455
       0.7246    0.6341    0.2427
       0.3261    0.1087    0.1473
       0.0299    0.2229    0.0711
       0.5200    0.9286    0.9027
       0.3146    0.7136    0.7279
       0.4730    0.2617    0.7727
       0.2160    0.0055    0.5377
       0.2529    0.8861    0.6814
       0.1102    0.3293    0.5481
       0.3420    0.2000    0.8178
       0.0469    0.1182    0.2431
       0.6806    0.7621    0.2289
       0.5874    0.9011    0.8404
       0.1735    0.8080    0.7497
       0.1594    0.5717    0.1782
       0.2074    0.6367    0.6752
       0.2618    0.9698    0.6915
       0.4031    0.6845    0.4453
       0.8123    0.9193    0.0609
       0.5360    0.7419    0.7754
       0.9512    0.7045    0.9831
       0.6003    0.0500    0.2255
       0.7976    0.4116    0.8304
       0.7271    0.9106    0.2699

   spike_snippets(:,:,14) =

       0.1679    0.0912    0.8713
       0.2278    0.9918    0.1449
       0.8604    0.7363    0.7194
       0.1884    0.3186    0.6531
       0.8847    0.2757    0.2498
       0.0949    0.0994    0.6497
       0.7267    0.1608    0.6175
       0.9010    0.3848    0.1831
       0.7132    0.1500    0.8489
       0.2778    0.6109    0.8980
       0.6999    0.8495    0.3878
       0.8152    0.0373    0.8770
       0.6523    0.1275    0.5168
       0.4698    0.2427    0.1258
       0.1803    0.4155    0.5171
       0.3008    0.6288    0.4703
       0.4565    0.7104    0.6945
       0.9312    0.5995    0.3206
       0.6914    0.4532    0.8111
       0.4513    0.8793    0.4036
       0.4476    0.9974    0.6760
       0.6492    0.1055    0.1858
       0.8184    0.0253    0.1965
       0.7575    0.3241    0.6556
       0.3031    0.0155    0.6060
       0.3505    0.7818    0.4211
       0.1786    0.7591    0.7447
       0.8726    0.3501    0.1109
       0.8488    0.0933    0.5427
       0.4374    0.3254    0.8158
       0.5635    0.3804    0.6672
       0.2632    0.1595    0.8575
       0.2331    0.7568    0.6339
       0.4928    0.4445    0.5064
       0.5500    0.6206    0.6395
       0.9730    0.5253    0.4428
       0.6132    0.2654    0.1978
       0.3026    0.9089    0.2983
       0.1637    0.7596    0.0215
       0.0321    0.0766    0.0621

   spike_snippets(:,:,15) =

       0.1615    0.0025    0.1459
       0.7538    0.1517    0.5117
       0.6431    0.8960    0.1377
       0.9244    0.8123    0.1992
       0.3735    0.1952    0.7514
       0.6330    0.1808    0.1938
       0.8551    0.0740    0.1440
       0.9796    0.2570    0.0640
       0.5234    0.6386    0.1790
       0.2735    0.2120    0.7774
       0.2553    0.6748    0.8520
       0.6785    0.5447    0.7112
       0.5963    0.0124    0.3075
       0.8439    0.2646    0.0695
       0.0365    0.4707    0.0256
       0.5965    0.0856    0.7257
       0.4952    0.4950    0.6075
       0.4204    0.4664    0.4832
       0.5725    0.9703    0.0719
       0.9083    0.2998    0.4559
       0.9837    0.7124    0.0481
       0.4737    0.0933    0.9115
       0.9346    0.5967    0.8437
       0.2458    0.2029    0.2805
       0.9302    0.6162    0.0128
       0.2239    0.1331    0.8050
       0.4371    0.3335    0.2439
       0.9918    0.2456    0.5845
       0.1507    0.0931    0.1594
       0.1324    0.4917    0.8430
       0.9455    0.7883    0.4174
       0.4884    0.0875    0.7428
       0.8280    0.5623    0.4264
       0.4331    0.8121    0.3473
       0.4137    0.3280    0.3206
       0.9915    0.1261    0.7188
       0.6281    0.1365    0.3554
       0.1392    0.8919    0.9948
       0.2190    0.1608    0.9746
       0.5384    0.4946    0.4206

   spike_snippets(:,:,16) =

       0.3531    0.8228    0.9442
       0.4032    0.3237    0.8103
       0.3950    0.7423    0.4986
       0.7615    0.8691    0.0852
       0.1996    0.3578    0.4257
       0.8843    0.8387    0.9002
       0.6641    0.2041    0.0143
       0.5402    0.5167    0.5628
       0.7312    0.6108    0.2906
       0.9242    0.4630    0.1758
       0.3135    0.0205    0.8518
       0.2418    0.5262    0.1674
       0.5067    0.4089    0.9991
       0.1822    0.7884    0.0400
       0.1653    0.6410    0.9058
       0.5174    0.4946    0.7433
       0.1787    0.7518    0.0127
       0.5890    0.9073    0.7887
       0.5296    0.1296    0.1057
       0.0471    0.0058    0.0089
       0.7088    0.9600    0.6975
       0.5002    0.7166    0.5206
       0.8709    0.1319    0.3216
       0.9866    0.0543    0.8277
       0.1012    0.9830    0.5491
       0.0679    0.3422    0.2069
       0.7016    0.6767    0.4115
       0.7968    0.2232    0.5788
       0.3354    0.5976    0.3959
       0.7954    0.9662    0.8854
       0.9853    0.7348    0.1303
       0.7676    0.7619    0.8519
       0.5123    0.9194    0.8404
       0.6805    0.9105    0.9829
       0.2781    0.2290    0.9931
       0.8041    0.1087    0.9720
       0.8603    0.6479    0.9857
       0.3719    0.1167    0.8199
       0.0192    0.6638    0.1061
       0.5327    0.0290    0.8477

   spike_snippets(:,:,17) =

       0.4499    0.6134    0.5885
       0.3423    0.1183    0.2604
       0.3798    0.5256    0.3608
       0.8832    0.2858    0.1264
       0.3064    0.2859    0.7334
       0.2944    0.3381    0.9803
       0.6451    0.5431    0.5807
       0.0406    0.4799    0.8773
       0.5314    0.3400    0.9923
       0.2608    0.8113    0.9244
       0.2940    0.3347    0.2332
       0.0101    0.2333    0.9129
       0.0681    0.2128    0.5448
       0.3792    0.0360    0.3512
       0.0791    0.7557    0.2200
       0.5377    0.4000    0.3468
       0.8187    0.3555    0.9765
       0.2193    0.6885    0.9593
       0.1945    0.1612    0.9819
       0.3553    0.9964    0.9824
       0.9950    0.7850    0.0191
       0.6174    0.2270    0.7208
       0.4780    0.9372    0.8851
       0.3547    0.8554    0.8740
       0.7434    0.6028    0.5059
       0.9375    0.3139    0.3112
       0.4367    0.3977    0.2647
       0.6507    0.2468    0.7429
       0.2079    0.7754    0.0720
       0.7249    0.0076    0.6844
       0.4085    0.0431    0.6827
       0.9898    0.5338    0.4895
       0.3769    0.1542    0.9570
       0.1497    0.2036    0.6779
       0.6737    0.4829    0.2374
       0.2352    0.4294    0.8527
       0.9174    0.4663    0.4832
       0.3808    0.4247    0.3132
       0.7548    0.0986    0.7158
       0.0750    0.5339    0.3512

   spike_snippets(:,:,18) =

       0.8423    0.4308    0.6541
       0.1481    0.0938    0.1761
       0.6727    0.9610    0.1595
       0.4643    0.0948    0.9870
       0.1020    0.0897    0.4651
       0.2587    0.7514    0.5395
       0.5858    0.4688    0.6207
       0.9243    0.9637    0.3052
       0.8662    0.0259    0.4001
       0.7504    0.0234    0.8414
       0.5776    0.7659    0.2896
       0.1170    0.3748    0.7700
       0.1445    0.7873    0.5033
       0.0687    0.0879    0.7492
       0.8181    0.9076    0.2682
       0.3631    0.2653    0.0582
       0.7956    0.5671    0.9133
       0.9822    0.0162    0.4773
       0.4532    0.0087    0.5879
       0.2088    0.5822    0.8991
       0.1336    0.2491    0.8113
       0.7353    0.7919    0.9129
       0.9751    0.3105    0.5427
       0.9187    0.8212    0.2891
       0.4269    0.5111    0.8031
       0.3001    0.8789    0.8726
       0.3327    0.1335    0.4702
       0.5351    0.7309    0.7727
       0.5064    0.8556    0.1418
       0.0887    0.2571    0.4041
       0.9500    0.5720    0.5602
       0.3529    0.7081    0.0925
       0.6452    0.3417    0.9564
       0.6172    0.5839    0.1894
       0.6074    0.0945    0.6478
       0.9446    0.4578    0.3053
       0.5519    0.2423    0.1680
       0.9583    0.6057    0.9365
       0.4147    0.7717    0.9565
       0.9850    0.3684    0.9254

   spike_snippets(:,:,19) =

       0.9126    0.9374    0.1659
       0.2533    0.5788    0.3009
       0.0751    0.2478    0.3444
       0.5844    0.4445    0.9626
       0.2154    0.1244    0.1008
       0.5587    0.9033    0.2623
       0.3271    0.2845    0.5997
       0.3215    0.0872    0.6523
       0.3066    0.7309    0.9388
       0.6298    0.9902    0.1932
       0.4261    0.5160    0.1553
       0.5285    0.6608    0.3350
       0.8781    0.0082    0.0676
       0.8734    0.7894    0.9551
       0.1821    0.2748    0.8054
       0.5085    0.9052    0.4167
       0.3240    0.5012    0.4800
       0.9802    0.1842    0.5065
       0.2094    0.6631    0.3257
       0.1879    0.2753    0.4528
       0.0166    0.0069    0.5783
       0.4747    0.3161    0.9264
       0.1853    0.8313    0.4728
       0.9598    0.1132    0.4024
       0.2902    0.4940    0.5091
       0.9219    0.5484    0.5867
       0.4860    0.6166    0.3843
       0.2874    0.8044    0.5276
       0.8080    0.8229    0.6250
       0.0726    0.9061    0.9606
       0.5962    0.3240    0.8966
       0.3820    0.1209    0.4245
       0.1647    0.4794    0.4930
       0.6469    0.9574    0.2454
       0.6284    0.9210    0.1823
       0.0366    0.8407    0.9439
       0.8197    0.9474    0.9586
       0.8819    0.3803    0.7021
       0.4014    0.0225    0.8360
       0.0317    0.1779    0.6685

   spike_snippets(:,:,20) =

       0.7627    0.0262    0.6509
       0.8108    0.4714    0.1005
       0.6203    0.5650    0.0461
       0.4697    0.7227    0.8733
       0.3312    0.4704    0.5766
       0.8302    0.5158    0.4500
       0.2334    0.9071    0.3355
       0.0500    0.2051    0.2235
       0.0056    0.3661    0.9883
       0.3355    0.4293    0.4648
       0.5287    0.0194    0.9827
       0.4458    0.1245    0.8911
       0.4948    0.8459    0.4370
       0.0943    0.0628    0.4018
       0.8478    0.3653    0.0638
       0.5163    0.8012    0.4738
       0.2973    0.7760    0.6095
       0.2426    0.7980    0.5812
       0.4773    0.1467    0.9940
       0.2056    0.5693    0.0021
       0.7411    0.5434    0.8831
       0.7911    0.8284    0.3754
       0.6065    0.0334    0.0842
       0.9517    0.9639    0.8137
       0.2687    0.2100    0.7579
       0.2215    0.0567    0.7518
       0.0110    0.7965    0.2088
       0.0984    0.7768    0.3581
       0.0227    0.2947    0.0490
       0.0201    0.4328    0.7971
       0.3429    0.4187    0.2632
       0.9712    0.3791    0.2501
       0.5784    0.2719    0.7765
       0.9270    0.2747    0.0971
       0.1487    0.4007    0.3138
       0.4245    0.9023    0.9412
       0.4570    0.4753    0.9767
       0.2028    0.2519    0.8620
       0.8113    0.2877    0.3980
       0.6720    0.2430    0.5651

.. code:: matlab


   % Create electrode table region referencing electrodes 0, 1, and 2
   shank0_table_region = types.hdmf_common.DynamicTableRegion( ...
       'table', types.untyped.ObjectView(electrodesDynamicTable), ...
       'description', 'shank0', ...
       'data', (0:2)');

   % Define spike event series for unsorted spike times
   spike_events = types.core.SpikeEventSeries( ...
       'data', spike_snippets, ...
       'timestamps', (0:19)', ...  % Timestamps for each event
       'description', 'events detected with 100uV threshold', ...
       'electrodes', shank0_table_region ...
   );

   % Add spike event series to NWB file acquisition
   nwb.acquisition.set('SpikeEvents_Shank0', spike_events);

Detected Events
~~~~~~~~~~~~~~~

If you need to store the complete, continuous raw voltage traces, along with unsorted spike times, you should store the traces in :doc:`ElectricalSeries </pages/neurodata_types/core/ElectricalSeries>` objects in the acquisition group, and use the :doc:`EventDetection </pages/neurodata_types/core/EventDetection>` class to identify the spike events in your raw traces.

.. code:: matlab

   % Create the EventDetection object
   event_detection = types.core.EventDetection( ...
       'detection_method', 'thresholding, 1.5 * std', ...
       'source_electricalseries', types.untyped.SoftLink(raw_electrical_series), ...
       'source_idx', [1000; 2000; 3000], ...
       'times', [.033, .066, .099] ...
   );

   % Add the EventDetection object to the ecephys module
   ecephys_module.nwbdatainterface.set('ThresholdEvents', event_detection);

Storing Spike Features (e.g Principal Components)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

NWB also provides a way to store features of spikes, such as principal components, using the :doc:`FeatureExtraction </pages/neurodata_types/core/FeatureExtraction>` class.

.. code:: matlab

   % Generate random feature data (time x channel x feature)
   features = rand(3, 12, 4); % 3 time points, 12 channels, 4 features
   features = permute(features, [3,2,1]); % reverse dimension order for matnwb

   % Create the FeatureExtraction object
   feature_extraction = types.core.FeatureExtraction( ...
       'description', {'PC1', 'PC2', 'PC3', 'PC4'}, ... % Feature descriptions
       'electrodes', types.untyped.SoftLink(electrode_table_region), ...
       'times', [.033; .066; .099], ... % Column vector for times
       'features', features ...
   );

   % Add the FeatureExtraction object to the ecephys module (if required)
   ecephys_module.nwbdatainterface.set('PCA_features', feature_extraction);

Choosing NWB-Types for Electrophysiology Data (A Summary)
---------------------------------------------------------

As mentioned above, :doc:`ElectricalSeries </pages/neurodata_types/core/ElectricalSeries>` objects are meant for storing electrical timeseries data like raw voltage signals or processed signals like LFP or other filtered signals. In addition to the :doc:`ElectricalSeries </pages/neurodata_types/core/ElectricalSeries>` class, NWB provides some more classes for storing event-based electropysiological data. We will briefly discuss them here, and refer the reader to the :doc:`API documentation </pages/neurodata_types/core/index>` and the section on `Extracellular Physiology <https://nwb-schema.readthedocs.io/en/latest/format.html#extracellular-electrophysiology>`__ in the "NWB Format Specification" for more details on using these objects.

For storing unsorted spiking data, there are two options. Which one you choose depends on what data you have available. If you need to store complete and/or continuous raw voltage traces, you should store the traces with :doc:`ElectricalSeries </pages/neurodata_types/core/ElectricalSeries>` objects as acquisition data, and use the :doc:`EventDetection </pages/neurodata_types/core/EventDetection>` class for identifying the spike events in your raw traces. If you do not want to store the entire raw voltage traces, only the waveform ‘snippets’ surrounding spike events, you should use :doc:`SpikeEventSeries </pages/neurodata_types/core/SpikeEventSeries>` objects.

The results of spike sorting (or clustering) should be stored in the top-level :doc:`Units </pages/neurodata_types/core/Units>` table. The :doc:`Units </pages/neurodata_types/core/Units>` table can hold just the spike times of sorted units or, optionally, include additional waveform information. You can use the optional predefined columns ``waveform_mean``, ``waveform_sd``, and ``waveforms`` in the :doc:`Units </pages/neurodata_types/core/Units>` table to store individual and mean waveform data.

Writing the NWB File
--------------------

.. code:: matlab

   nwbExport(nwb, 'ecephys_tutorial.nwb')

Reading NWB Data
----------------

Data arrays are read passively from the file. Calling ``TimeSeries.data`` does not read the data values, but presents an HDF5 object that can be indexed to read data. This allows you to conveniently work with datasets that are too large to fit in RAM all at once. ``load`` with no input arguments reads the entire dataset:

.. code:: matlab

   nwb2 = nwbRead('ecephys_tutorial.nwb', 'ignorecache');
   nwb2.processing.get('ecephys'). ...
       nwbdatainterface.get('LFP'). ...
       electricalseries.get('ElectricalSeries'). ...
       data.load;

Accessing Data Regions
----------------------

If all you need is a data region, you can index a ``DataStub`` object like you would any normal array in MATLAB, as shown below. When indexing the dataset this way, only the selected region is read from disk into RAM. This allows you to handle very large datasets that would not fit entirely into RAM.

.. code:: matlab

   % read section of LFP
   nwb2.processing.get('ecephys'). ...
       nwbdatainterface.get('LFP'). ...
       electricalseries.get('ElectricalSeries'). ...
       data(1:5, 1:10)

.. code:: text

   ans = 5x10
       0.9480    0.6317   -1.4433    2.0604   -0.2232    0.2118   -0.1559   -0.6068   -0.6552   -0.2465
       0.6727    1.7378   -0.7422    0.0750   -0.0273   -0.8758    0.3834   -0.4999    1.4887    0.6643
       0.2618   -2.5254    1.3142    0.8806    1.4934    0.5140   -0.6729   -0.7561    0.2510    0.6277
   1.1717   -1.1904    0.7132    0.0084    1.4642   -0.1078   -0.0132   -0.6559   -0.5547   -0.3065
       2.1662    0.2702   -0.3266   -1.5412   -0.0915   -0.3877   -0.2726   -1.8526    1.7191    0.9800

.. code:: matlab


   % You can use the getRow method of the table to load spike times of a specific unit.
   % To get the values, unpack from the returned table.
   nwb.units.getRow(1).spike_times{1}

.. code:: text

   ans = 24x1
       0.0737
       0.1109
       0.2031
       0.2093
       0.2561
       0.3130
       0.3399
       0.3780
       0.4066
       0.4409

Learn more!
-----------

See the :doc:`API documentation </pages/neurodata_types/core/index>` to learn what data types are available.
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

MATLAB tutorials
----------------

- :doc:`Optical physiology <ophys>`
- :doc:`Intracellular electrophysiology <icephys>`

Python tutorials
----------------

See our tutorials for more details about your data type:

- `Calcium imaging <https://pynwb.readthedocs.io/en/stable/tutorials/domain/ophys.html#sphx-glr-tutorials-domain-ophys-py>`__
- `Extracellular electrophysiology <https://pynwb.readthedocs.io/en/stable/tutorials/domain/ecephys.html#sphx-glr-tutorials-domain-ecephys-py>`__
- `Intracellular electrophysiology <https://pynwb.readthedocs.io/en/stable/tutorials/domain/plot_icephys.html#intracellular-electrophysiology>`__

**Check out other tutorials that teach advanced NWB topics:**

- `Iterative data write <https://pynwb.readthedocs.io/en/stable/tutorials/advanced_io/plot_iterative_write.html#sphx-glr-tutorials-advanced-io-plot-iterative-write-py>`__
- `Extensions <https://pynwb.readthedocs.io/en/stable/tutorials/general/extensions.html#sphx-glr-tutorials-general-extensions-py>`__
- `Advanced HDF5 I/O <https://pynwb.readthedocs.io/en/stable/tutorials/advanced_io/h5dataio.html#sphx-glr-tutorials-advanced-io-h5dataio-py>`__
