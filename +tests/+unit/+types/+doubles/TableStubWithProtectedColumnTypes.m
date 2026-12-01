classdef TableStubWithProtectedColumnTypes < handle
% TableStubWithProtectedColumnTypes - Test stub that lists the class of one
%   column in a protected constant. A protected property is inherited, so it
%   is also in the property list of each subclass.

    properties (Constant, Access = protected)
        DeclaredSchemaColumnTypes = struct('protectedColumn', 'parent.ColumnClass');
    end
end
