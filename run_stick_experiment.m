function results = run_stick_experiment(M, args)
% run_stick_experiment - Monte Carlo estimate of cards needed per stick.
%
% Each run starts from a freshly shuffled deck and a 15-card hand. Goals
% are checked after each draw; the first hand size that satisfies each goal
% is recorded.

arguments
    M(1,1) double {mustBeInteger, mustBePositive} = 100
    args.InitialHandSize(1,1) double {mustBeInteger, mustBePositive} = 15
    args.NumDecks(1,1) double {mustBeInteger, mustBePositive} = 4
    args.MaxMatches(1,1) double {mustBeInteger, mustBePositive} = 5000
    args.GoalIndices(1,:) double {mustBeInteger, mustBePositive} = []
    args.Verbose(1,1) logical = false
end % arguments

goals = get_sticks_goals;
if ~isempty(args.GoalIndices)
    goals = goals(args.GoalIndices);
end

goalDefs = parse_stick_goals(goals);
numGoals = numel(goals);

minCards = NaN(M, numGoals);
goalStatus = strings(1, numGoals);
activeGoals = true(1, numGoals);

for goalIdx = 1:numGoals
    [~, status] = hand_achieves_goal( ...
        goalDefs(goalIdx), Card.empty(1, 0), MaxMatches=1);
    goalStatus(goalIdx) = status;
    activeGoals(goalIdx) = status == "ok";
end

for runIdx = 1:M
    deck = CardDeck(numDecks=args.NumDecks);
    deck.shuffle;

    deckSize = numel(deck.cards);
    initialHandSize = min(args.InitialHandSize, deckSize);

    for goalIdx = find(activeGoals)
        if args.Verbose
            fprintf("Run %d of %d, goal %d of %d\n", runIdx, M, goalIdx, numGoals);
        end

        [minCards(runIdx, goalIdx), status] = findMinimumHandSize( ...
            goalDefs(goalIdx), deck.cards, initialHandSize, deckSize, args.MaxMatches);

        if status ~= "ok"
            goalStatus(goalIdx) = status;
        end
    end

    if args.Verbose
        fprintf("Completed run %d of %d\n", runIdx, M);
    end
end

summary = table( ...
    goals, ...
    goalStatus', ...
    mean(minCards, 1, "omitnan")', ...
    median(minCards, 1, "omitnan")', ...
    min(minCards, [], 1, "omitnan")', ...
    max(minCards, [], 1, "omitnan")', ...
    sum(~isnan(minCards), 1)', ...
    'VariableNames', ["Goal", "Status", "MeanCards", "MedianCards", ...
        "MinCards", "MaxCards", "RunsAchieved"]);

results = struct( ...
    'goals', goals, ...
    'goalDefs', goalDefs, ...
    'minCards', minCards, ...
    'summary', summary, ...
    'initialHandSize', args.InitialHandSize, ...
    'numDecks', args.NumDecks, ...
    'maxMatches', args.MaxMatches);

end % function run_stick_experiment

function [minHandSize, status] = findMinimumHandSize(goalDef, cards, initialHandSize, deckSize, maxMatches)
minHandSize = NaN;

[achievedAtInitial, status] = hand_achieves_goal( ...
    goalDef, cards(1:initialHandSize), MaxMatches=maxMatches);
if status ~= "ok"
    return
end

if achievedAtInitial
    minHandSize = initialHandSize;
    return
end

[achievedAtFullDeck, status] = hand_achieves_goal( ...
    goalDef, cards(1:deckSize), MaxMatches=maxMatches);
if status ~= "ok" || ~achievedAtFullDeck
    return
end

low = initialHandSize + 1;
high = deckSize;

while low < high
    mid = floor((low + high) / 2);
    [achievedAtMid, status] = hand_achieves_goal( ...
        goalDef, cards(1:mid), MaxMatches=maxMatches);

    if status ~= "ok"
        minHandSize = NaN;
        return
    end

    if achievedAtMid
        high = mid;
    else
        low = mid + 1;
    end
end

minHandSize = low;
end % function findMinimumHandSize
