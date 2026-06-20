function T = run_all_experiments(experimentCount, args)
% run_all_experiments - Run or reload MC stick results, summarize difficulty, and export XLSX.
%
% Usage:
%   run_all_experiments(1000)              % run 1000 Monte Carlo experiments and save cache
%   run_all_experiments(0)                 % reload cached results_save.mat
%   T = run_all_experiments(1000)          % also return the difficulty table
%
% The default 0-experiment mode is intended for iterating on summary/export
% logic without rerunning the expensive MEX simulation.

arguments
    experimentCount(1,1) double {mustBeInteger, mustBeNonnegative} = 0
    args.MatFile(1,1) string = "results_save.mat"
    args.OutputFile(1,1) string = "stick_difficulty.xlsx"
    args.ExcludeGoalIndices(1,:) double {mustBeInteger, mustBePositive} = []
    args.ForceRebuildMex(1,1) logical = false
    args.OpenFile(1,1) logical = false
end % arguments

if experimentCount == 0
    results = loadCachedResults(args.MatFile);
else
    ensureMexIsAvailable(args.ForceRebuildMex);
    fprintf("Running %d Monte Carlo experiment(s)...\n", experimentCount);
    results = run_stick_experiment_mex(experimentCount);
    save(args.MatFile, "results");
    fprintf("Saved raw results to %s\n", args.MatFile);
end

T = summarize_stick_difficulty(results, ExcludeGoalIndices=args.ExcludeGoalIndices);
outputFile = export_stick_difficulty_table(T, args.OutputFile, OpenFile=args.OpenFile);

fprintf("Wrote stick difficulty table to %s\n", outputFile);

end % function run_all_experiments

%---------------------------------------------------------------
function results = loadCachedResults(matFile)
if ~isfile(matFile)
    error("go:MissingResultsCache", ...
        "Could not find %s. Run go with a positive experiment count first.", matFile);
end

loadedData = load(matFile, "results");
if ~isfield(loadedData, "results")
    error("go:InvalidResultsCache", ...
        "%s does not contain a variable named results.", matFile);
end

results = loadedData.results;
validateResults(results);
fprintf("Loaded cached results from %s\n", matFile);
end % function loadCachedResults

%---------------------------------------------------------------
function ensureMexIsAvailable(forceRebuildMex)
if forceRebuildMex || exist("run_stick_experiment_mex", "file") ~= 3
    if exist("build_run_stick_experiment_mex", "file") ~= 2
        error("go:MissingMexBuilder", ...
            "run_stick_experiment_mex is unavailable and build_run_stick_experiment_mex was not found.");
    end
    fprintf("Building run_stick_experiment_mex...\n");
    build_run_stick_experiment_mex;
end
end % function ensureMexIsAvailable

%---------------------------------------------------------------
function validateResults(results)
requiredFields = ["goals" "minCards"];
for fieldName = requiredFields
    if ~isfield(results, fieldName)
        error("go:InvalidResults", ...
            "Results struct is missing required field %s.", fieldName);
    end
end
end % function validateResults

