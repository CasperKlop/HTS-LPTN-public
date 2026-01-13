# Simscape toolbox and MATLAB scripts to develop a LPTN for an HTS stator



TO PREPARE THE MODEL

* While in the HTS LPTN folder, run the command "ssc\_build thermal" in the MATLAB console to create the Simscape library
* Maybe you need to add the /Thermal folder to the MATLAB path? I'm not sure about this any more.

TO SET UP THE CASES
* Run Set\_constants.m and Set\_material\_params.m to generate MAT files with physical constants and material properties, or provide your own.
* Use Set\_params_base.m to generate a MAT file with machine parameters, or provide your own parameter list.


TO RUN THE MODEL

* The models used most are HTS\_LPTN\_VariableTurns.slx and HTS\_LPTN\_VariableTurns\_Cryostat.slx
* There are two ways to run a model

1. Load the required variables into the workspace, for example by loading "TEC paper data/LPTN\_data\_base.MAT" by double-clicking it. Then, open the Simscape model, and press "Run"
2. Set up the model programmatically as shown in the start of "MAIN.m", under "Simple base run"



ANALYZE RESULTS

Results can then be analyzed by means of the Simscape Result Explorer, or by one of the scripts I've written such as "PlotDetail.m", "CompareCases.m", etc. Have a look in the "MAIN.m" script for some examples

COMMENTS

* There is some initial code that could enable tiny 'capillary' cooling channels for every individual turn, rather than a central cooling channel, but I never ended up finishing this. This is referred to as "small" or "local" cooling in the model, but currently does not function. 
* The input data and results are not provided here on Github, but can be requested by contacting me. Some example cases are provided to test the scripts.