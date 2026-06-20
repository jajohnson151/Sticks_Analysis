function build_run_stick_experiment_mex
% build_run_stick_experiment_mex - Compile the C++ stick simulation MEX.
%
% Requires a MATLAB-supported C++ compiler. On Windows, install either
% MinGW-w64 via MATLAB Add-Ons or Microsoft Visual C++ Build Tools.

mex -largeArrayDims run_stick_experiment_mex.cpp

end % function build_run_stick_experiment_mex
