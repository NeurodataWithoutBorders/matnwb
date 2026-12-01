.. _ophys-tutorial:

Calcium Imaging 🎬
==================

.. image:: https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg
   :target: https://matlab.mathworks.com/open/github/v1?repo=NeurodataWithoutBorders/matnwb&file=tutorials/ophys.mlx
   :alt: Open in MATLAB Online
.. image:: https://img.shields.io/badge/View-Rendered_Live_Script-blue
   :target: ../../_static/html/tutorials/ophys.html
   :alt: View rendered Live Script
.. image:: https://img.shields.io/badge/View-Youtube-red
   :target: https://www.youtube.com/watch?v=OBidHdocnTc&ab_channel=NeurodataWithoutBorders
   :alt: View tutorial on YouTube

.. contents:: On this page
   :local:
   :depth: 2

Introduction
------------

In this tutorial, we will create fake data for a hypothetical optical physiology experiment with a freely moving animal. The types of data we will convert are:

- Acquired two-photon images
- Image segmentation (ROIs)
- Fluorescence and dF/F response

It is recommended to first work through the :doc:`Introduction to MatNWB tutorial <intro>`, which demonstrates installing MatNWB and creating an NWB file with subject information, animal position, and trials, as well as writing and reading NWB files in MATLAB.

**Please note**: The dimensions of timeseries data in MatNWB should be defined in the opposite order of how it is defined in the nwb-schemas. In NWB, time is always stored in the first dimension of the data, whereas in MatNWB data should be specified with time along the last dimension. This is explained in more detail here: :doc:`MatNWB \<-> HDF5 Dimension Mapping <dimensionMapNoDataPipes>`.

Set up the NWB file
-------------------

An NWB file represents a single session of an experiment. Each file must have a session_description, identifier, and session start time. Create a new ``NWBFile`` object with those and additional metadata. For all MatNWB functions, we use the Matlab method of entering keyword argument pairs, where arguments are entered as name followed by value.

.. code:: matlab

   nwb = NwbFile( ...
       'session_description', 'mouse in open exploration',...
       'identifier', 'Mouse5_Day3', ...
       'session_start_time', datetime(2018, 4, 25, 2, 30, 3, 'TimeZone', 'local'), ...
       'timestamps_reference_time', datetime(2018, 4, 25, 3, 0, 45, 'TimeZone', 'local'), ...
       'general_experimenter', 'LastName, FirstName', ... % optional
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
                                       general_experimenter: 'LastName, FirstName'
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

It is recommended to store information about the experimental subject in the file. Create a :doc:`Subject </pages/neurodata_types/core/Subject>` object to store metadata about the subject, then assign it to ``nwb.general_subject``.

.. code:: matlab

   subject = types.core.Subject( ...
       'subject_id', '005', ...
       'age', 'P90D', ...
       'description', 'mouse 5', ...
       'species', 'Mus musculus', ...
       'sex', 'M' ...
   );
   nwb.general_subject = subject;

Optical Physiology
------------------

Optical physiology results are written in four steps:

1. Create imaging plane
2. Acquired two-photon images
3. Image segmentation
4. Fluorescence and dF/F responses

Imaging Plane
~~~~~~~~~~~~~

First, you must create an :doc:`ImagingPlane </pages/neurodata_types/core/ImagingPlane>` object, which will hold information about the area and method used to collect the optical imaging data. This requires creation of a :doc:`Device </pages/neurodata_types/core/Device>` object for the microscope and an :doc:`OpticalChannel </pages/neurodata_types/core/OpticalChannel>` object. Then you can create an :doc:`ImagingPlane </pages/neurodata_types/core/ImagingPlane>`.

.. image:: ../../_static/tutorials/media/ophys/image_0.png
   :class: tutorial-media
   :width: 527px
   :alt: image_0.png

Create a :doc:`Device </pages/neurodata_types/core/Device>` representing a two-photon microscope. The fields ``description``, ``manufacturer``, ``model_number``, ``model_name``, and ``serial_number`` are optional, but recommended. Then create an :doc:`OpticalChannel </pages/neurodata_types/core/OpticalChannel>` and add both of these to the :doc:`ImagingPlane </pages/neurodata_types/core/ImagingPlane>`.

.. code:: matlab

   device = types.core.Device( ...
       'description', 'My two-photon microscope', ...
       'manufacturer', 'Loki Labs', ...
       'model_number', 'ABC-123', ...
       'model_name', 'Loki 1.0', ...
       'serial_number', '1234567890');

   % Add device to nwb object
   nwb.general_devices.set('Device', device);

   optical_channel = types.core.OpticalChannel( ...
       'description', 'description', ...
       'emission_lambda', 500.);

   imaging_plane_name = 'imaging_plane';
   imaging_plane = types.core.ImagingPlane( ...
       'optical_channel', optical_channel, ...
       'description', 'a very interesting part of the brain', ...
       'device', types.untyped.SoftLink(device), ...
       'excitation_lambda', 600., ...
       'imaging_rate', 5., ...
       'indicator', 'GFP', ...
       'location', 'Primary visual area');

   nwb.general_optophysiology.set(imaging_plane_name, imaging_plane);

Storing Two-Photon Data
~~~~~~~~~~~~~~~~~~~~~~~

You can create a :doc:`TwoPhotonSeries </pages/neurodata_types/core/TwoPhotonSeries>` class representing two photon imaging data. :doc:`TwoPhotonSeries </pages/neurodata_types/core/TwoPhotonSeries>`, like :doc:`SpatialSeries </pages/neurodata_types/core/SpatialSeries>`, inherits from :doc:`TimeSeries </pages/neurodata_types/core/TimeSeries>` and is similar in behavior to :doc:`OnePhotonSeries </pages/neurodata_types/core/OnePhotonSeries>`.

.. image:: ../../_static/tutorials/media/ophys/image_1.png
   :class: tutorial-media
   :width: 669px
   :alt: image_1.png

.. code:: matlab

   InternalTwoPhoton = types.core.TwoPhotonSeries( ...
       'imaging_plane', types.untyped.SoftLink(imaging_plane), ...
       'starting_time', 0.0, ...
       'starting_time_rate', 3.0, ...
       'data', ones(200, 100, 1000), ...
       'data_unit', 'lumens');

   nwb.acquisition.set('2pInternal', InternalTwoPhoton);

Storing One-Photon Data
~~~~~~~~~~~~~~~~~~~~~~~

Now that we have our :doc:`ImagingPlane </pages/neurodata_types/core/ImagingPlane>`, we can create a :doc:`OnePhotonSeries </pages/neurodata_types/core/OnePhotonSeries>` object to store raw one-photon imaging data.

.. code:: matlab

   % using internal data. this data will be stored inside the NWB file
   InternalOnePhoton = types.core.OnePhotonSeries( ...
       'data', ones(100, 100, 1000), ... 
       'imaging_plane', types.untyped.SoftLink(imaging_plane), ...
       'starting_time', 0., ...
       'starting_time_rate', 1.0, ...
       'data_unit', 'normalized amplitude' ...
   );
   nwb.acquisition.set('1pInternal', InternalOnePhoton);

Motion Correction (optional)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

You can also store the result of motion correction using a :doc:`MotionCorrection </pages/neurodata_types/core/MotionCorrection>` object, a container type that can hold one or more :doc:`CorrectedImageStack </pages/neurodata_types/core/CorrectedImageStack>` objects.

.. code:: matlab

   % Create the corrected ImageSeries
   corrected = types.core.ImageSeries( ...
       'description', 'A motion corrected image stack', ...
       'data', ones(100, 100, 1000), ...  % 3D data array
       'data_unit', 'n/a', ...
       'format', 'raw', ...
       'starting_time', 0.0, ...
       'starting_time_rate', 1.0 ...
   );

   % Create the xy_translation TimeSeries
   xy_translation = types.core.TimeSeries( ...
       'description', 'x,y translation in pixels', ...
       'data', ones(2, 1000), ...  % 2D data array
       'data_unit', 'pixels', ...
       'starting_time', 0.0, ...
       'starting_time_rate', 1.0 ...
   );

   % Create the CorrectedImageStack
   corrected_image_stack = types.core.CorrectedImageStack( ...
       'corrected', corrected, ...
       'original', types.untyped.SoftLink(InternalOnePhoton), ... % Ensure `InternalOnePhoton` exists
       'xy_translation', xy_translation ...
   );

   % Create the MotionCorrection object
   motion_correction = types.core.MotionCorrection();
   motion_correction.correctedimagestack.set('CorrectedImageStack', corrected_image_stack);

The motion corrected data is considered processed data and will be added to the ``processing`` field of the ``nwb`` object using a :doc:`ProcessingModule </pages/neurodata_types/core/ProcessingModule>` called "``ophys``". First, create the :doc:`ProcessingModule </pages/neurodata_types/core/ProcessingModule>` object and then add the ``motion_correction`` object to it, naming it "``MotionCorrection``".

.. code:: matlab

   ophys_module = types.core.ProcessingModule( ...
       'description', 'Contains optical physiology data');
   ophys_module.nwbdatainterface.set('MotionCorrection', motion_correction);

Finally, add the "ophys" :doc:`ProcessingModule </pages/neurodata_types/core/ProcessingModule>` to the ``nwb`` (Note that we can continue adding objects to the "ophys" :doc:`ProcessingModule </pages/neurodata_types/core/ProcessingModule>` without needing to explicitly update the nwb):

.. code:: matlab

   nwb.processing.set('ophys', ophys_module);

Plane Segmentation
~~~~~~~~~~~~~~~~~~

Image segmentation stores the detected regions of interest in the :doc:`TwoPhotonSeries </pages/neurodata_types/core/TwoPhotonSeries>` data. :doc:`ImageSegmentation </pages/neurodata_types/core/ImageSegmentation>` allows you to have more than one segmentation by creating more :doc:`PlaneSegmentation </pages/neurodata_types/core/PlaneSegmentation>` objects.

.. image:: ../../_static/tutorials/media/ophys/image_2.png
   :class: tutorial-media
   :width: 958px
   :alt: image_2.png

Regions of interest (ROIs)
~~~~~~~~~~~~~~~~~~~~~~~~~~

ROIs can be added to a :doc:`PlaneSegmentation </pages/neurodata_types/core/PlaneSegmentation>` either as an image_mask **or** as a pixel_mask. An image mask is an array that is the same size as a single frame of the :doc:`TwoPhotonSeries </pages/neurodata_types/core/TwoPhotonSeries>`, and indicates where a single region of interest is. This image mask may be boolean or continuous between 0 and 1. A pixel_mask, on the other hand, is a list of indices (i.e coordinates) and weights for the ROI. The pixel_mask is represented as a compound data type using a `ragged array <https://nwb-schema.readthedocs.io/en/latest/format_description.html#tables-and-ragged-arrays>`__ and below is an example demonstrating how to create either an image_mask or a pixel_mask. Changing the dropdown selection will update the :doc:`PlaneSegmentation </pages/neurodata_types/core/PlaneSegmentation>` object accordingly.

.. code:: matlab

   selection = "Create Image Mask"; % "Create Image Mask" or "Create Pixel Mask"

   % generate fake image_mask data
   imaging_shape = [100, 100];
   x = imaging_shape(1);
   y = imaging_shape(2);

   n_rois = 20;
   image_mask = zeros(y, x, n_rois);
   center = randi(90,2,n_rois);
   for i = 1:n_rois
       image_mask(center(1,i):center(1,i)+10, center(2,i):center(2,i)+10, i) = 1;
   end

   if selection == "Create Pixel Mask"
       ind = find(image_mask);
       [y_ind, x_ind, roi_ind] = ind2sub(size(image_mask), ind);

       % One entry per pixel, for all ROIs. find returns the pixels ROI by ROI,
       % so the pixels of each ROI are contiguous.
       pixel_mask_struct = struct();
       pixel_mask_struct.x = uint32(x_ind); % Add x coordinates to struct field x
       pixel_mask_struct.y = uint32(y_ind); % Add y coordinates to struct field y
       pixel_mask_struct.weight = single(ones(size(x_ind)));

       num_pixels_per_roi = zeros(n_rois, 1); % Column vector
       for i_roi = 1:n_rois
           num_pixels_per_roi(i_roi) = sum(roi_ind == i_roi);
       end

       % pixel_mask is a ragged array column: each ROI (row) has its own number
       % of pixels. A RaggedArrayColumn takes the pixels of all ROIs and the
       % number of pixels of each ROI. The table stores the pixels in pixel_mask
       % and the position of each ROI's last pixel in pixel_mask_index.
       plane_segmentation = types.core.PlaneSegmentation( ...
           'colnames', {'pixel_mask'}, ...
           'description', 'roi pixel position (x,y) and pixel weight', ...
           'imaging_plane', types.untyped.SoftLink(imaging_plane), ...
           'pixel_mask', types.untyped.RaggedArrayColumn(struct2table(pixel_mask_struct), ...
               'ElementsPerRow', num_pixels_per_roi, ...
               'Description', 'pixel masks') ...
       );

   else % selection == "Create Image Mask"
       plane_segmentation = types.core.PlaneSegmentation( ...
           'colnames', {'image_mask'}, ...
           'description', 'output from segmenting my favorite imaging plane', ...
           'imaging_plane', types.untyped.SoftLink(imaging_plane), ...
           'image_mask', types.hdmf_common.VectorData(...
               'data', image_mask, ...
               'description', 'image masks') ...
       );
   end

Adding ROIs to NWB file
~~~~~~~~~~~~~~~~~~~~~~~

Now create an :doc:`ImageSegmentation </pages/neurodata_types/core/ImageSegmentation>` object and put the ``plane_segmentation`` object inside of it, naming it "``PlaneSegmentation"``.

.. code:: matlab

   img_seg = types.core.ImageSegmentation();
   img_seg.planesegmentation.set('PlaneSegmentation', plane_segmentation);

Add the ``img_seg`` object to the "ophys" :doc:`ProcessingModule </pages/neurodata_types/core/ProcessingModule>` we created before, naming it "``ImageSegmentation``".

.. code:: matlab

   ophys_module.nwbdatainterface.set('ImageSegmentation', img_seg);

Storing fluorescence of ROIs over time
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Now that ROIs are stored, you can store fluorescence data for these regions of interest. This type of data is stored using the :doc:`RoiResponseSeries </pages/neurodata_types/core/RoiResponseSeries>` class.

.. image:: ../../_static/tutorials/media/ophys/image_3.png
   :class: tutorial-media
   :width: 958px
   :alt: image_3.png

To create a :doc:`RoiResponseSeries </pages/neurodata_types/core/RoiResponseSeries>` object, we will need to reference a set of rows from the :doc:`PlaneSegmentation </pages/neurodata_types/core/PlaneSegmentation>` table to indicate which ROIs correspond to which rows of your recorded data matrix. This is done using a :doc:`DynamicTableRegion </pages/neurodata_types/hdmf_common/DynamicTableRegion>`, which is a type of link that allows you to reference specific rows of a :doc:`DynamicTable </pages/neurodata_types/hdmf_common/DynamicTable>`, such as a :doc:`PlaneSegmentation </pages/neurodata_types/core/PlaneSegmentation>` table by row indices.

First, we create a :doc:`DynamicTableRegion </pages/neurodata_types/hdmf_common/DynamicTableRegion>` that references the ROIs of the :doc:`PlaneSegmentation </pages/neurodata_types/core/PlaneSegmentation>` table.

.. code:: matlab

   roi_table_region = types.hdmf_common.DynamicTableRegion( ...
       'table', types.untyped.ObjectView(plane_segmentation), ...
       'description', 'all_rois', ...
       'data', (0:n_rois-1)');

Then we create a :doc:`RoiResponseSeries </pages/neurodata_types/core/RoiResponseSeries>` object to store fluorescence data for those ROIs.

.. code:: matlab

   roi_response_series = types.core.RoiResponseSeries( ...
       'rois', roi_table_region, ...
       'data', NaN(n_rois, 100), ... % [nRoi, nT]
       'data_unit', 'lumens', ...
       'starting_time_rate', 3.0, ...
       'starting_time', 0.0);

To help data analysis and visualization tools know that this :doc:`RoiResponseSeries </pages/neurodata_types/core/RoiResponseSeries>` object represents fluorescence data, we will store the :doc:`RoiResponseSeries </pages/neurodata_types/core/RoiResponseSeries>` object inside of a :doc:`Fluorescence </pages/neurodata_types/core/Fluorescence>` object. Then we add the :doc:`Fluorescence </pages/neurodata_types/core/Fluorescence>` object into the same :doc:`ProcessingModule </pages/neurodata_types/core/ProcessingModule>` named ``"ophys"`` that we created earlier.

.. code:: matlab

   fluorescence = types.core.Fluorescence();
   fluorescence.roiresponseseries.set('RoiResponseSeries', roi_response_series);

   ophys_module.nwbdatainterface.set('Fluorescence', fluorescence);

**Tip**: If you want to store dF/F data instead of fluorescence data, then store the :doc:`RoiResponseSeries </pages/neurodata_types/core/RoiResponseSeries>` object in a :doc:`DfOverF </pages/neurodata_types/core/DfOverF>` object, which works the same way as the :doc:`Fluorescence </pages/neurodata_types/core/Fluorescence>` class.

Writing the NWB file
--------------------

.. code:: matlab

   nwb_file_name = 'ophys_tutorial.nwb';
   if isfile(nwb_file_name); delete(nwb_file_name); end
   nwbExport(nwb, nwb_file_name);

Reading the NWB file
--------------------

.. code:: matlab

   read_nwb = nwbRead(nwb_file_name, 'ignorecache');

Data arrays are read passively from the file. Calling ``TimeSeries.data`` does not read the data values, but presents an HDF5 object that can be indexed to read data.

.. code:: matlab

   read_nwb.processing.get('ophys').nwbdatainterface.get('Fluorescence')...
       .roiresponseseries.get('RoiResponseSeries').data

.. code:: text

   ans = 
     DataStub with properties:

       filename: 'ophys_tutorial.nwb'
           path: '/processing/ophys/Fluorescence/RoiResponseSeries/data'
           dims: [20 100]
          ndims: 2
       dataType: 'double'

This allows you to conveniently work with datasets that are too large to fit in RAM all at once. Access the data in the matrix using the ``load`` method.

``load`` with no input arguments reads the entire dataset:

.. code:: matlab

   read_nwb.processing.get('ophys').nwbdatainterface.get('Fluorescence'). ...
       roiresponseseries.get('RoiResponseSeries').data.load

.. code:: text

   ans = 20x100
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN

If all you need is a section of the data, you can read only that section by indexing the ``DataStub`` object like a normal array in MATLAB. This will just read the selected region from disk into RAM. This technique is particularly useful if you are dealing with a large dataset that is too big to fit entirely into your available RAM.

.. code:: matlab

   read_nwb.processing.get('ophys'). ...
       nwbdatainterface.get('Fluorescence'). ...
       roiresponseseries.get('RoiResponseSeries'). ...
       data(1:5, 1:10)

.. code:: text

   ans = 5x10
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN
      NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN   NaN

Finally, read back the image/pixel masks and display the first roi in a figure:

.. code:: matlab

   plane_segmentation = read_nwb.processing.get('ophys'). ...
       nwbdatainterface.get('ImageSegmentation'). ...
       planesegmentation.get('PlaneSegmentation');

   if ~isempty(plane_segmentation.image_mask)
       roi_mask = plane_segmentation.image_mask.data(:,:,1);
   elseif ~isempty(plane_segmentation.pixel_mask)
       row = plane_segmentation.getRow(1, 'columns', {'pixel_mask'});
       pixel_mask = row.pixel_mask{1};
       roi_mask = zeros(imaging_shape);
       ind = sub2ind(imaging_shape, pixel_mask.y, pixel_mask.x);
       roi_mask(ind) = pixel_mask.weight;
   end    
   imshow(roi_mask)

.. image:: ../../_static/tutorials/media/ophys/figure_0.png
   :class: tutorial-media
   :alt: figure_0.png

Learn more!
-----------

See the :doc:`API documentation </pages/neurodata_types/core/index>` to learn what data types are available.
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Other MatNWB tutorials
----------------------

- :doc:`Extracellular electrophysiology <ecephys>`
- :doc:`Intracellular electrophysiology <icephys>`

Python tutorials
----------------

See our tutorials for more details about your data type:

- `Extracellular electrophysiology <https://pynwb.readthedocs.io/en/stable/tutorials/domain/ecephys.html#sphx-glr-tutorials-domain-ecephys-py>`__
- `Calcium imaging <https://pynwb.readthedocs.io/en/stable/tutorials/domain/ophys.html#sphx-glr-tutorials-domain-ophys-py>`__
- `Intracellular electrophysiology <https://pynwb.readthedocs.io/en/stable/tutorials/domain/plot_icephys.html#intracellular-electrophysiology>`__

**Check out other tutorials that teach advanced NWB topics:**

- `Iterative data write <https://pynwb.readthedocs.io/en/stable/tutorials/advanced_io/plot_iterative_write.html#sphx-glr-tutorials-advanced-io-plot-iterative-write-py>`__
- `Extensions <https://pynwb.readthedocs.io/en/stable/tutorials/general/extensions.html#sphx-glr-tutorials-general-extensions-py>`__
- `Advanced HDF5 I/O <https://pynwb.readthedocs.io/en/stable/tutorials/advanced_io/h5dataio.html#sphx-glr-tutorials-advanced-io-h5dataio-py>`__
