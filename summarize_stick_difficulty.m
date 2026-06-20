function difficultyTable = summarize_stick_difficulty(results, args)
% summarize_stick_difficulty - Summarize MC stick results by quantile.
%
% Example:
%   results = run_stick_experiment_mex(1000);
%   T = summarize_stick_difficulty(results);
%
% To exclude sticks you do not want to keep:
%   T = summarize_stick_difficulty(results, ExcludeGoalIndices=[5 6 7]);

arguments
    results(1,1) struct
    args.Quantiles(1,:) double = [0.05 0.25 0.50 0.75 0.95]
    args.DifficultyQuantile(1,1) double = 0.50
    args.KeepMask(1,:) logical = logical.empty(1, 0)
    args.ExcludeGoalIndices(1,:) double {mustBeInteger, mustBePositive} = []
    args.GroupCount(1,1) double {mustBeInteger, mustBePositive} = 4
    args.GroupLabels(1,:) string = ["Easy" "Moderate" "Hard" "Brutal"]
    args.SortByDifficulty(1,1) logical = true
end % arguments

goals = resultGoals(results);
statuses = resultStatuses(results, numel(goals));
minCards = results.minCards;

if size(minCards, 2) ~= numel(goals)
    error("summarize_stick_difficulty:SizeMismatch", ...
        "results.minCards must have one column per goal.");
end

numRuns = size(minCards, 1);
numGoals = numel(goals);
quantiles = args.Quantiles;

quantileValues = NaN(numGoals, numel(quantiles));
for goalIdx = 1:numGoals
    values = minCards(:, goalIdx);
    values = values(~isnan(values));
    for quantileIdx = 1:numel(quantiles)
        quantileValues(goalIdx, quantileIdx) = localQuantile(values, quantiles(quantileIdx));
    end
end

runsAchieved = sum(~isnan(minCards), 1)';
achievementRate = runsAchieved ./ numRuns;
difficultyScore = NaN(numGoals, 1);
for goalIdx = 1:numGoals
    values = minCards(:, goalIdx);
    difficultyScore(goalIdx) = localQuantile(values(~isnan(values)), args.DifficultyQuantile);
end

keep = statuses == "ok" & runsAchieved > 0;
if ~isempty(args.KeepMask)
    if numel(args.KeepMask) ~= numGoals
        error("summarize_stick_difficulty:KeepMaskSize", ...
            "KeepMask must have one element per goal.");
    end
    keep = keep & reshape(args.KeepMask, [], 1);
end
keep(args.ExcludeGoalIndices) = false;

difficultyGroup = strings(numGoals, 1);
difficultyGroup(~keep) = "Discard";
difficultyGroup = assignDifficultyGroups(difficultyGroup, keep, difficultyScore, ...
    args.GroupCount, args.GroupLabels);

difficultyTable = table( ...
    (1:numGoals)', ...
    goals, ...
    statuses, ...
    keep, ...
    difficultyGroup, ...
    runsAchieved, ...
    achievementRate, ...
    difficultyScore, ...
    'VariableNames', ["StickIndex" "Goal" "Status" "Keep" "DifficultyGroup" ...
    "RunsAchieved" "AchievementRate" "DifficultyScore"]);

for quantileIdx = 1:numel(quantiles)
    variableName = quantileVariableName(quantiles(quantileIdx));
    difficultyTable.(variableName) = quantileValues(:, quantileIdx);
end

if args.SortByDifficulty
    difficultyTable = sortrows(difficultyTable, ["Keep" "DifficultyScore" "StickIndex"], ...
        ["descend" "ascend" "ascend"]);
end

end % function summarize_stick_difficulty

function goals = resultGoals(results)
if isfield(results, "goals")
    goals = string(results.goals(:));
elseif isfield(results, "summary") && istable(results.summary)
    goals = string(results.summary.Goal(:));
else
    error("summarize_stick_difficulty:MissingGoals", ...
        "Results must include goals or a summary table with Goal.");
end
end % function resultGoals

function statuses = resultStatuses(results, numGoals)
if isfield(results, "status")
    statuses = string(results.status(:));
elseif isfield(results, "summary") && istable(results.summary) && any(strcmp(results.summary.Properties.VariableNames, "Status"))
    statuses = string(results.summary.Status(:));
else
    statuses = strings(numGoals, 1);
    statuses(:) = "ok";
end
end % function resultStatuses

function value = localQuantile(values, q)
if isempty(values)
    value = NaN;
    return
end

if q < 0 || q > 1
    error("summarize_stick_difficulty:InvalidQuantile", ...
        "Quantiles must be between 0 and 1.");
end

values = sort(reshape(values, [], 1));
if numel(values) == 1
    value = values;
    return
end

position = 1 + (numel(values) - 1) * q;
lowerIndex = floor(position);
upperIndex = ceil(position);
fraction = position - lowerIndex;
value = values(lowerIndex) + fraction * (values(upperIndex) - values(lowerIndex));
end % function localQuantile

function name = quantileVariableName(q)
percent = round(100 * q);
if abs(q - percent / 100) < 1e-12
    name = "Q" + compose("%02d", percent);
else
    name = "Q" + matlab.lang.makeValidName(strrep(num2str(q), ".", "p"));
end
end % function quantileVariableName

function difficultyGroup = assignDifficultyGroups(difficultyGroup, keep, difficultyScore, groupCount, groupLabels)
keptIndices = find(keep & ~isnan(difficultyScore));
if isempty(keptIndices)
    return
end

if numel(groupLabels) < groupCount
    groupLabels(end+1:groupCount) = "Group " + (numel(groupLabels)+1:groupCount);
end

[~, order] = sort(difficultyScore(keptIndices), "ascend");
orderedIndices = keptIndices(order);
numKept = numel(orderedIndices);

for ii = 1:numKept
    groupIndex = floor((ii - 1) * groupCount / numKept) + 1;
    difficultyGroup(orderedIndices(ii)) = groupLabels(groupIndex);
end
end % function assignDifficultyGroups
