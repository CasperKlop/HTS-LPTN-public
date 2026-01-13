function blkStruct = slblocks
% This function specifies that the library 'mylib'
% should appear in the Library Browser with the 
% name 'My Library'

    Browser(1).Library = 'thermal_lib';
    % 'mylib' is the name of the library

    Browser(1).Name = 'Custom Thermal Library';
    % 'My Library' is the library name that appears
    % in the Library Browser

    Browser(2).Library = 'Thermal_subsystems';
    Browser(2).Name = 'Custom Thermal Subsystems';

    blkStruct.Browser = Browser;