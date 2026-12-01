.. _externalResources-tutorial:

Linking to External Resources
=============================

.. image:: https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg
   :target: https://matlab.mathworks.com/open/github/v1?repo=NeurodataWithoutBorders/matnwb&file=tutorials/externalResources.mlx
   :alt: Open in MATLAB Online
.. image:: https://img.shields.io/badge/View-Rendered_Live_Script-blue
   :target: ../../_static/html/tutorials/externalResources.html
   :alt: View rendered Live Script


.. contents:: On this page
   :local:
   :depth: 2

HERD, the HDMF External Resources Data Structure, lets you map terms used in your data to entities defined in external, web-accessible resources such as ontologies. For example, you may store a species name ``Mus musculus`` on a ``Subject`` and want to link it to the corresponding NCBI Taxonomy term, so that the value is standardised and easy to query.

From a user's point of view a :doc:`HERD </pages/neurodata_types/hdmf_common/HERD>` object can be treated as a single table that associates a **key**, a term used on an **object** in the file, with an **entity**, a term in an external resource identified by an ``entity_id`` and an ``entity_uri``. Internally, the :doc:`HERD </pages/neurodata_types/hdmf_common/HERD>` class stores this in six linked tables (``keys``, ``files``, ``entities``, ``entity_keys``, ``objects`` and ``object_keys``), and provides methods so you rarely need to work with those tables directly.

This tutorial creates a file, annotates two values in it, writes the file, and reads the annotations back.

Create a file to annotate
-------------------------

Start with an ``NwbFile`` describing a mouse (:doc:`Subject </pages/neurodata_types/core/Subject>`). The species is the first value we will annotate.

.. code:: matlab

   nwb = NwbFile( ...
       'session_description', 'a demonstration of external resources', ...
       'identifier', 'HERD_TUTORIAL', ...
       'session_start_time', datetime(2018, 4, 25, 2, 30, 3, 'TimeZone', 'local'), ...
       'general_experimenter', 'Lastname, Firstname', ...
       'general_institution', 'My University', ...
       'general_experiment_description', 'annotating values with external resources', ...
       'general_keywords', {'external resources', 'ontology'});
   nwb.general_subject = types.core.Subject( ...
       'subject_id', '001', ...
       'description', 'a mouse used in this session', ...
       'species', 'Mus musculus', ...
       'sex', 'M', ...
       'age', 'P90D');

Record a reference
------------------

``NwbFile.addRef`` records that an object in the file refers to an external entity. A file has at most one :doc:`HERD </pages/neurodata_types/hdmf_common/HERD>` object, so the first call creates and attaches one and later calls add to it. The object being annotated (i.e the :doc:`Subject </pages/neurodata_types/core/Subject>`) must already be part of the file, because a reference records which file the object belongs to.

An entity is identified by an ``entity_id`` and an ``entity_uri``. The ``entity_id`` is a compact URI of the form ``prefix:identifier`` whose prefix is registered with `bioregistry <https://bioregistry.io/>`__, such as ``NCBITaxon`` for the NCBI Taxonomy. The ``entity_uri`` is the URL that identifier resolves to, which you can look up at ``https://bioregistry.io/<entity_id>``.

Here the subject's species is linked to the NCBI Taxonomy entry for *Mus musculus*. The object is the subject, ``Attribute`` names the property holding the value, and the key is the value itself.

A value such as the species is plain text rather than a neurodata object, so it has no object id of its own. The reference is recorded on the object that holds it, together with the path of the value within that object's schema. This path is stored as ``relative_path``, here ``species``. For a value nested deeper in the schema, the path joins the names of the nodes leading to it, so the unit of a :doc:`TimeSeries </pages/neurodata_types/core/TimeSeries>`, the property ``data_unit``, is recorded as ``data/unit``.

.. code:: matlab

   nwb.addRef(nwb.general_subject, ...
       Attribute = "species", ...
       Key = nwb.general_subject.species, ...
       EntityId = "NCBITaxon:10090", ...
       EntityUri = "http://purl.obolibrary.org/obo/NCBITaxon_10090");

Reference a column of a table
-----------------------------

A reference can also point at a column of a table rather than at a whole object. Below, a set of electrodes records the brain region each one sits in, and that region is linked to the corresponding structure in the `Allen Mouse Brain Atlas <https://atlas.brain-map.org/>`__.

Build the electrodes table first. Every electrode needs a group, and every group needs a device.

.. code:: matlab

   device = types.core.Device('description', 'a recording probe');
   nwb.general_devices.set('probe', device);
   electrodeGroup = types.core.ElectrodeGroup( ...
       'description', 'a shank of the recording probe', ...
       'location', 'VISp', ...
       'device', types.untyped.SoftLink(device));
   nwb.general_extracellular_ephys.set('shank0', electrodeGroup);
   electrodes = types.core.ElectrodesTable( ...
       'colnames', {'location', 'group', 'group_name'}, ...
       'description', 'electrodes on the recording probe');
   nwb.general_extracellular_ephys_electrodes = electrodes;
   for iElectrode = 1:4
       electrodes.addRow( ...
           'location', 'VISp', ...
           'group', types.untyped.ObjectView(electrodeGroup), ...
           'group_name', 'shank0');
   end

Annotate the column
~~~~~~~~~~~~~~~~~~~

Pass the table as the object and the column name as ``Attribute``. A column is itself a neurodata object, so the reference is attached to the column, which holds the values, rather than to the table, and its ``relative_path`` is empty. A ragged column works the same way: ``Attribute`` names the column holding the values, and the index that groups them into rows is a separate property.

.. code:: matlab

   nwb.addRef(nwb.general_extracellular_ephys_electrodes, ...
       Attribute = "location", ...
       Key = "VISp", ...
       EntityId = "MBA:385", ...
       EntityUri = "https://purl.brain-bican.org/ontology/mbao/MBA_385");

Inspect the references
----------------------

``getExternalResources`` returns the file's :doc:`HERD </pages/neurodata_types/hdmf_common/HERD>` object, creating and attaching an empty one if the file does not have one yet, and returning the existing one otherwise, for example when the file was read from disk. The ``general_external_resources`` property returns the :doc:`HERD </pages/neurodata_types/hdmf_common/HERD>` without creating one, and is empty when the file has no external resources.

Displaying a :doc:`HERD </pages/neurodata_types/hdmf_common/HERD>` shows how many keys, entities, objects and files it holds, followed by every reference it records.

.. code:: matlab

   herd = nwb.getExternalResources()

.. code:: text

   herd = 
     HERD with 2 key(s), 2 entity(ies), 2 object(s), 1 file(s)
                    file_object_id                                object_id                     object_type      relative_path      field             key                entity_id                               entity_uri                      
       ________________________________________    ________________________________________    ______________    _____________    __________    ________________    ___________________    ______________________________________________________

       {'49d19c98-e959-44c3-880b-26fa41183de7'}    {'32899959-6ac9-42df-8b53-091f0c3bc011'}    {'Subject'   }     {'species'}     {0x0 char}    {'Mus musculus'}    {'NCBITaxon:10090'}    {'http://purl.obolibrary.org/obo/NCBITaxon_10090'    }
       {'49d19c98-e959-44c3-880b-26fa41183de7'}    {'a4a2e4a1-c23e-435e-a9a6-7222dc5d2bbd'}    {'VectorData'}     {0x0 char }     {0x0 char}    {'VISp'        }    {'MBA:385'        }    {'https://purl.brain-bican.org/ontology/mbao/MBA_385'}

As a table
~~~~~~~~~~

``toTable`` returns the same flattened view as a MATLAB table, one row per object, key and entity association, with the internal row indices already resolved into the values they point at.

.. code:: matlab

   references = herd.toTable()

.. list-table::
   :header-rows: 1

   * - 
     - file_object_id
     - object_id
     - object_type
     - relative_path
     - field
     - key
     - entity_id
     - entity_uri
   * - 1
     - '49d19c98-e959-44c3-880b-26fa41183de7'
     - '32899959-6ac9-42df-8b53-091f0c3bc011'
     - 'Subject'
     - 'species'
     - ''
     - 'Mus musculus'
     - 'NCBITaxon:10090'
     - 'http://purl.obolibrary.org/obo/NCBITaxon_10090'
   * - 2
     - '49d19c98-e959-44c3-880b-26fa41183de7'
     - 'a4a2e4a1-c23e-435e-a9a6-7222dc5d2bbd'
     - 'VectorData'
     - ''
     - ''
     - 'VISp'
     - 'MBA:385'
     - 'https://purl.brain-bican.org/ontology/mbao/MBA_385'

The underlying tables
~~~~~~~~~~~~~~~~~~~~~

The six tables are available individually when you want to see how the associations are stored. The ``keys`` table holds the terms used in the file.

.. code:: matlab

   herd.keys.data

.. list-table::
   :header-rows: 1

   * - 
     - key
   * - 1
     - 'Mus musculus'
   * - 2
     - 'VISp'

Look up what an object refers to
--------------------------------

``getObjectEntities`` returns the entities annotated on one object. Pass ``Attribute`` the same way as when the reference was added.

.. code:: matlab

   herd.getObjectEntities(nwb, nwb.general_subject, Attribute="species")

.. list-table::
   :header-rows: 1

   * - 
     - entity_id
     - entity_uri
   * - 1
     - 'NCBITaxon:10090'
     - 'http://purl.obolibrary.org/obo/NCBITaxon_10090'

Everything annotated on one type
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

``getObjectType`` returns every reference recorded on objects of a given type, which is useful when the same kind of value is annotated in several places. By default it returns references recorded on the objects themselves, so pass ``RelativePath`` to return those recorded on a value stored on them.

.. code:: matlab

   herd.getObjectType("Subject", RelativePath="species")

.. list-table::
   :header-rows: 1

   * - 
     - file_object_id
     - object_id
     - object_type
     - relative_path
     - field
     - key
     - entity_id
     - entity_uri
   * - 1
     - '49d19c98-e959-44c3-880b-26fa41183de7'
     - '32899959-6ac9-42df-8b53-091f0c3bc011'
     - 'Subject'
     - 'species'
     - ''
     - 'Mus musculus'
     - 'NCBITaxon:10090'
     - 'http://purl.obolibrary.org/obo/NCBITaxon_10090'

Write and read the file
-----------------------

Writing the file stores the :doc:`HERD </pages/neurodata_types/hdmf_common/HERD>` inside it, under ``/general/external_resources``. Reading the file back makes the annotations available again.

.. code:: matlab

   nwbExport(nwb, 'externalResources.nwb');
   readFile = nwbRead('externalResources.nwb', 'ignorecache');
   readFile.general_external_resources.toTable()

.. list-table::
   :header-rows: 1

   * - 
     - file_object_id
     - object_id
     - object_type
     - relative_path
     - field
     - key
     - entity_id
     - entity_uri
   * - 1
     - '49d19c98-e959-44c3-880b-26fa41183de7'
     - '32899959-6ac9-42df-8b53-091f0c3bc011'
     - 'Subject'
     - 'species'
     - ''
     - 'Mus musculus'
     - 'NCBITaxon:10090'
     - 'http://purl.obolibrary.org/obo/NCBITaxon_10090'
   * - 2
     - '49d19c98-e959-44c3-880b-26fa41183de7'
     - 'a4a2e4a1-c23e-435e-a9a6-7222dc5d2bbd'
     - 'VectorData'
     - ''
     - ''
     - 'VISp'
     - 'MBA:385'
     - 'https://purl.brain-bican.org/ontology/mbao/MBA_385'

Look up an annotation from the file that was read
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The lookups work the same way on a :doc:`HERD </pages/neurodata_types/hdmf_common/HERD>` read from disk. Object identity survives the round trip, so the subject read back from the file matches the reference recorded for it.

.. code:: matlab

   readFile.general_external_resources.getObjectEntities(readFile, readFile.general_subject, Attribute="species")

.. list-table::
   :header-rows: 1

   * - 
     - entity_id
     - entity_uri
   * - 1
     - 'NCBITaxon:10090'
     - 'http://purl.obolibrary.org/obo/NCBITaxon_10090'

Notes
-----

A few things are worth knowing when annotating your own files.

- Reusing an entity is normal. The first reference stores its URI, and later references to the same ``entity_id`` reuse it.
- The same term used on two different objects is recorded once per object, so each object keeps its own association.
- ``Attribute`` accepts a property that holds a neurodata object, such as a column of a table, or a plain value, such as the species. It does not accept a link, a set of neurodata objects such as ``acquisition``, or a value stored inside another neurodata object, such as ``spike_times_resolution`` on ``Units``, which belongs to the ``spike_times`` column.
- Without ``Attribute``, a reference is recorded on the object itself, with an empty ``relative_path``.

For the concepts behind HERD and the equivalent Python API, see the `HDMF documentation <https://hdmf.readthedocs.io/en/stable/tutorials/plot_external_resources.html>`__.
