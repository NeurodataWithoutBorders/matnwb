function values = listConstantPropertyAcrossHierarchy(className, propertyName)
% listConstantPropertyAcrossHierarchy - List the values of a constant property
% across a generated neurodata class hierarchy.
%
% Syntax:
%   values = listConstantPropertyAcrossHierarchy(className, propertyName)
%   This function lists the value of a constant property in a generated
%   neurodata type and in each of its generated parent types that declare a
%   property of the same name. A public or protected property is listed
%   once, for the class that declares it, and not again for each class that
%   inherits it. The values are read from the class definitions, so no
%   object is created.
%
% Input Arguments:
%   className (1,1) string - The full class name of a generated neurodata type.
%   propertyName (1,1) string - The constant property to read.
%
% Output Arguments:
%   values - A row cell array with one value per class that declares the
%   property, ordered from the given class to its most distant parent type.
%   The cell array is empty if no class in the hierarchy declares the
%   property.
%
% Assumptions:
%   1. Class name is the name of a generated neurodata type
%   2. A parent neurodata type (superclass) is always defined as the first
%      superclass if a class inherits from multiple classes.

    arguments
        className (1,1) string
        propertyName (1,1) string
    end

    values = {};
    currentType = className;

    % NWB parent type inheritance is represented by the first superclass.
    % Additional superclasses are mixins and implementation base classes.
    while ~strcmp(currentType, 'types.untyped.MetaClass')

        metaClass = meta.class.fromName(currentType);

        % The property list of a class also holds the public and protected
        % properties it inherits. Only a property that the class defines
        % itself is a declaration of that class.
        isProp = strcmp({metaClass.PropertyList.Name}, propertyName);
        if any(isProp)
            metaProperty = metaClass.PropertyList(isProp);
            if strcmp(metaProperty.DefiningClass.Name, currentType)
                values{end+1} = metaProperty.DefaultValue; %#ok<AGROW>
            end
        end

        if isempty(metaClass.SuperclassList)
            break % Reached the base type
        end

        % Get superclass for next iteration. NWB parent type should
        % always be the first superclass in the list
        currentType = metaClass.SuperclassList(1).Name;
    end
end
