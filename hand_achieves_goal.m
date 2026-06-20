function [achieved, status] = hand_achieves_goal(goalDef, hand, args)
% hand_achieves_goal - True when a hand can satisfy a parsed stick goal.

arguments
    goalDef(1,1) struct
    hand
    args.MaxMatches(1,1) double = 5000
end % arguments

hand = reshape(hand, 1, []);
reqs = goalDef.stickDefList;
reqs = reqs(~arrayfun(@(req) req.type == STICK_TYPES.SPECIAL, reqs));

if isempty(reqs)
    achieved = false;
    status = "special";
    return
end

if ~all(arrayfun(@isSupportedRequirement, reqs))
    achieved = false;
    status = "unsupported";
    return
end

if sum(arrayfun(@requiredCardCount, reqs)) > numel(hand)
    achieved = false;
    status = "ok";
    return
end

[achieved, status] = canMeet(reqs, hand, []);

    function [tf, reqStatus] = canMeet(remainingReqs, remainingHand, usedSuitGroups)
        if isempty(remainingReqs)
            tf = true;
            reqStatus = "ok";
            return
        end

        [reqIdx, matches, reqStatus] = chooseNextRequirement( ...
            remainingReqs, remainingHand, usedSuitGroups, args.MaxMatches);
        if reqStatus ~= "ok"
            tf = false;
            return
        end

        tf = false;
        nextReqs = remainingReqs;
        nextReqs(reqIdx) = [];

        for matchIdx = 1:numel(matches)
            nextHand = removeCards(remainingHand, matches(matchIdx).cards);
            nextSuitGroups = usedSuitGroups;
            if ~isempty(matches(matchIdx).suitGroup)
                nextSuitGroups(end+1) = matches(matchIdx).suitGroup; %#ok<AGROW>
            end

            [tf, reqStatus] = canMeet(nextReqs, nextHand, nextSuitGroups);
            if tf
                return
            end
        end
    end
end % function hand_achieves_goal

function tf = isSupportedRequirement(req)
switch req.type
    case {STICK_TYPES.RUN, STICK_TYPES.MIXEDSUIT_RUN, ...
            STICK_TYPES.RAINBOW_RUN, STICK_TYPES.ALTCOLOR_RUN, ...
            STICK_TYPES.SET, STICK_TYPES.CONSECUTIVE_PAIRS, ...
            STICK_TYPES.RANK, STICK_TYPES.PARITY, STICK_TYPES.BOUNDED, ...
            STICK_TYPES.SAME_SUIT, STICK_TYPES.ANOTHER_SUIT, ...
            STICK_TYPES.SAME_COLOR}
        tf = true;
    otherwise
        tf = false;
end
end % function isSupportedRequirement

function count = requiredCardCount(req)
if req.type == STICK_TYPES.CONSECUTIVE_PAIRS
    count = 2 * req.count;
else
    count = req.count;
end
end % function requiredCardCount

function count = requiredNaturalCount(cardCount)
count = min(2, cardCount);
end % function requiredNaturalCount

function [bestIdx, bestMatches, status] = chooseNextRequirement(reqs, hand, usedSuitGroups, maxMatches)
bestIdx = 1;
bestMatches = emptyMatches;
status = "ok";

% "Another suit" depends on prior suit choices, so preserve authored order
% when such a dependency remains.
if any(arrayfun(@(req) req.type == STICK_TYPES.ANOTHER_SUIT, reqs))
    candidateIndices = 1;
else
    candidateIndices = 1:numel(reqs);
end

bestCount = Inf;
for reqIdx = candidateIndices
    [matches, matchStatus] = findRequirementMatches( ...
        reqs(reqIdx), hand, usedSuitGroups, maxMatches);

    if matchStatus ~= "ok"
        bestIdx = reqIdx;
        bestMatches = matches;
        status = matchStatus;
        return
    end

    if numel(matches) < bestCount
        bestIdx = reqIdx;
        bestMatches = matches;
        bestCount = numel(matches);

        if bestCount == 0
            return
        end
    end
end
end % function chooseNextRequirement

function [matches, status] = findRequirementMatches(req, hand, usedSuitGroups, maxMatches)
matches = emptyMatches;
status = "ok";

switch req.type
    case STICK_TYPES.RUN
        matches = findRunMatches(req, hand, "sameSuit", maxMatches);
    case STICK_TYPES.MIXEDSUIT_RUN
        matches = findRunMatches(req, hand, "mixedSuit", maxMatches);
    case STICK_TYPES.RAINBOW_RUN
        matches = findRunMatches(req, hand, "rainbow", maxMatches);
    case STICK_TYPES.ALTCOLOR_RUN
        matches = findRunMatches(req, hand, "altColor", maxMatches);
    case STICK_TYPES.SET
        matches = findSetMatches(req, hand, maxMatches);
    case STICK_TYPES.CONSECUTIVE_PAIRS
        matches = findConsecutivePairMatches(req, hand, maxMatches);
    case STICK_TYPES.RANK
        matches = findRankMatches(req, hand, maxMatches);
    case STICK_TYPES.PARITY
        naturalPool = filterNaturals(hand, req.allowWilds, ...
            @(card) mod(card.rank, 2) == req.parity);
        matches = buildCountMatches(naturalPool, wildPool(hand, req.allowWilds), ...
            req.count, requiredNaturalCount(req.count), [], maxMatches);
    case STICK_TYPES.BOUNDED
        naturalPool = filterNaturals(hand, req.allowWilds, ...
            @(card) card.rank >= req.lowerBound && card.rank <= req.upperBound);
        matches = buildCountMatches(naturalPool, wildPool(hand, req.allowWilds), ...
            req.count, requiredNaturalCount(req.count), [], maxMatches);
    case STICK_TYPES.SAME_SUIT
        matches = findSuitMatches(req, hand, req.color_list, maxMatches);
    case STICK_TYPES.ANOTHER_SUIT
        allowedSuits = setdiff(req.color_list, usedSuitGroups, 'stable');
        matches = findSuitMatches(req, hand, allowedSuits, maxMatches);
    case STICK_TYPES.SAME_COLOR
        matches = findColorMatches(req, hand, req.color_list, maxMatches);
    otherwise
        status = "unsupported";
end
end % function findRequirementMatches

function matches = findConsecutivePairMatches(req, hand, maxMatches)
matches = emptyMatches;
hand = filterWildCards(hand, req.allowWilds);
wilds = Card.empty(1, 0);
naturals = hand(~[hand.isWild]);
maxStartRank = 13 - req.count + 1;

for startRank = 1:maxStartRank
    targetRanks = startRank:(startRank + req.count - 1);
    matches = appendPairWindowMatches(matches, naturals, wilds, targetRanks, maxMatches);

    if numel(matches) >= maxMatches
        return
    end
end
end % function findConsecutivePairMatches

function matches = appendPairWindowMatches(matches, naturals, wilds, targetRanks, maxMatches)
matches = buildPairs(1, Card.empty(1, 0), matches);

    function outMatches = buildPairs(rankIdx, partialCards, outMatches)
        if numel(outMatches) >= maxMatches
            return
        end

        if rankIdx > numel(targetRanks)
            outMatches(end+1) = makeMatch(partialCards, []); %#ok<AGROW>
            return
        end

        naturalPool = naturals([naturals.rank] == targetRanks(rankIdx));
        pairMatches = buildCountMatches(naturalPool, wilds, 2, 2, [], ...
            maxMatches - numel(outMatches));

        for pairIdx = 1:numel(pairMatches)
            pairCards = pairMatches(pairIdx).cards;
            if any(ismember([pairCards.id], [partialCards.id]))
                continue
            end

            nextCards = [partialCards, pairCards];
            outMatches = buildPairs(rankIdx + 1, nextCards, outMatches);

            if numel(outMatches) >= maxMatches
                return
            end
        end
    end
end % function appendPairWindowMatches

function matches = findSetMatches(req, hand, maxMatches)
matches = emptyMatches;
hand = filterWildCards(hand, req.allowWilds);
naturals = hand(~[hand.isWild]);
wilds = wildPool(hand, req.allowWilds);

if isempty(naturals)
    return
end

for rank = unique([naturals.rank])
    naturalPool = naturals([naturals.rank] == rank);
    rankMatches = buildCountMatches(naturalPool, wilds, req.count, ...
        requiredNaturalCount(req.count), [], maxMatches - numel(matches));
    matches = [matches, rankMatches]; %#ok<AGROW>

    if numel(matches) >= maxMatches
        return
    end
end
end % function findSetMatches

function matches = findRankMatches(req, hand, maxMatches)
naturalPool = filterNaturals(hand, req.allowWilds, @(card) card.rank == req.rank);
matches = buildCountMatches(naturalPool, wildPool(hand, req.allowWilds), ...
    req.count, requiredNaturalCount(req.count), [], maxMatches);
end % function findRankMatches

function matches = findSuitMatches(req, hand, allowedSuits, maxMatches)
matches = emptyMatches;
if isempty(allowedSuits)
    return
end

for suit = reshape(allowedSuits, 1, [])
    naturalPool = filterNaturals(hand, req.allowWilds, @(card) card.suit == suit);
    suitMatches = buildCountMatches(naturalPool, wildPool(hand, req.allowWilds), ...
        req.count, requiredNaturalCount(req.count), suit, maxMatches - numel(matches));
    matches = [matches, suitMatches]; %#ok<AGROW>

    if numel(matches) >= maxMatches
        return
    end
end
end % function findSuitMatches

function matches = findColorMatches(req, hand, allowedColors, maxMatches)
matches = emptyMatches;
if isempty(allowedColors)
    return
end

for color = reshape(allowedColors, 1, [])
    naturalPool = filterNaturals(hand, req.allowWilds, @(card) cardColor(card) == color);
    colorMatches = buildCountMatches(naturalPool, wildPool(hand, req.allowWilds), ...
        req.count, requiredNaturalCount(req.count), [], maxMatches - numel(matches));
    matches = [matches, colorMatches]; %#ok<AGROW>

    if numel(matches) >= maxMatches
        return
    end
end
end % function findColorMatches

function matches = findRunMatches(req, hand, runMode, maxMatches)
hand = filterWildCards(hand, req.allowWilds);
wilds = hand([hand.isWild]);
naturals = hand(~[hand.isWild]);
maxStartRank = 13 - req.count + 1;
matches = emptyMatches;

for startRank = 1:maxStartRank
    targetRanks = startRank:(startRank + req.count - 1);

    switch runMode
        case "sameSuit"
            for suit = 1:4
                matches = appendRunWindowMatches(matches, naturals, wilds, ...
                    targetRanks, runMode, suit, [], maxMatches);
                if numel(matches) >= maxMatches
                    return
                end
            end
        case "altColor"
            for startColor = 1:2
                matches = appendRunWindowMatches(matches, naturals, wilds, ...
                    targetRanks, runMode, [], startColor, maxMatches);
                if numel(matches) >= maxMatches
                    return
                end
            end
        otherwise
            matches = appendRunWindowMatches(matches, naturals, wilds, ...
                targetRanks, runMode, [], [], maxMatches);
            if numel(matches) >= maxMatches
                return
            end
    end
end
end % function findRunMatches

function matches = appendRunWindowMatches(matches, naturals, wilds, targetRanks, ...
        runMode, fixedSuit, startColor, maxMatches)
partial = Card.empty(1, 0);
matches = buildRun(1, partial, [], 0, [], matches);

    function outMatches = buildRun(rankIdx, partialCards, usedIds, naturalsFound, ...
            usedRainbowSuits, outMatches)
        if numel(outMatches) >= maxMatches
            return
        end

        if rankIdx > numel(targetRanks)
            if naturalsFound >= 2
                outMatches(end+1) = makeMatch(partialCards, []); %#ok<AGROW>
            end
            return
        end

        currentRank = targetRanks(rankIdx);
        naturalCandidates = naturals([naturals.rank] == currentRank);
        naturalCandidates = filterRunCandidates( ...
            naturalCandidates, runMode, fixedSuit, startColor, rankIdx, usedRainbowSuits);

        for cardIdx = 1:numel(naturalCandidates)
            card = naturalCandidates(cardIdx);
            if ismember(card.id, usedIds)
                continue
            end

            nextCards = partialCards;
            nextCards(1, end+1) = card;
            nextRainbowSuits = usedRainbowSuits;
            if runMode == "rainbow"
                nextRainbowSuits(end+1) = card.suit; %#ok<AGROW>
            end

            outMatches = buildRun(rankIdx + 1, nextCards, [usedIds card.id], ...
                naturalsFound + 1, nextRainbowSuits, outMatches);
            if numel(outMatches) >= maxMatches
                return
            end
        end

        for wildIdx = 1:numel(wilds)
            card = wilds(wildIdx);
            if ismember(card.id, usedIds)
                continue
            end

            if runMode == "rainbow"
                representedSuits = setdiff(1:4, usedRainbowSuits, 'stable');
            else
                representedSuits = 0;
            end

            for representedSuit = representedSuits
                nextCards = partialCards;
                nextCards(1, end+1) = card;
                nextRainbowSuits = usedRainbowSuits;
                if runMode == "rainbow"
                    nextRainbowSuits(end+1) = representedSuit; %#ok<AGROW>
                end

                outMatches = buildRun(rankIdx + 1, nextCards, [usedIds card.id], ...
                    naturalsFound, nextRainbowSuits, outMatches);
                if numel(outMatches) >= maxMatches
                    return
                end
            end
        end
    end
end % function appendRunWindowMatches

function cards = filterRunCandidates(cards, runMode, fixedSuit, startColor, rankIdx, usedRainbowSuits)
switch runMode
    case "sameSuit"
        cards = cards([cards.suit] == fixedSuit);
    case "rainbow"
        cards = cards(~ismember([cards.suit], usedRainbowSuits));
    case "altColor"
        requiredColor = 1 + mod(startColor - 1 + rankIdx - 1, 2);
        cards = cards(arrayfun(@(card) cardColor(card) == requiredColor, cards));
end
end % function filterRunCandidates

function matches = buildCountMatches(naturalPool, wilds, count, minNaturals, suitGroup, maxMatches)
matches = emptyMatches;
maxNaturals = min(numel(naturalPool), count);
minNaturals = max(minNaturals, count - numel(wilds));

for naturalCount = maxNaturals:-1:minNaturals
    wildCount = count - naturalCount;
    naturalCombos = chooseLimitedCards(naturalPool, naturalCount, maxMatches);

    for naturalIdx = 1:numel(naturalCombos)
        remainingSlots = maxMatches - numel(matches);
        wildCombos = chooseLimitedCards(wilds, wildCount, remainingSlots);

        for wildIdx = 1:numel(wildCombos)
            matches(end+1) = makeMatch( ...
                [naturalCombos{naturalIdx}, wildCombos{wildIdx}], suitGroup); %#ok<AGROW>

            if numel(matches) >= maxMatches
                return
            end
        end
    end
end
end % function buildCountMatches

function combos = chooseLimitedCards(cards, count, maxCombos)
cards = reshape(cards, 1, []);
combos = {};

if count == 0
    combos = {Card.empty(1, 0)};
    return
end

if count > numel(cards) || maxCombos <= 0
    return
end

combos = buildCombos(1, count, Card.empty(1, 0), combos);

    function outCombos = buildCombos(startIdx, remainingCount, partialCards, outCombos)
        if numel(outCombos) >= maxCombos
            return
        end

        if remainingCount == 0
            outCombos{end+1} = partialCards; %#ok<AGROW>
            return
        end

        lastStart = numel(cards) - remainingCount + 1;
        for cardIdx = startIdx:lastStart
            nextCards = partialCards;
            nextCards(1, end+1) = cards(cardIdx);
            outCombos = buildCombos(cardIdx + 1, remainingCount - 1, ...
                nextCards, outCombos);

            if numel(outCombos) >= maxCombos
                return
            end
        end
    end
end % function chooseLimitedCards

function cards = filterWildCards(cards, allowWilds)
cards = reshape(cards, 1, []);
if ~allowWilds
    cards = cards(~[cards.isWild]);
end
end % function filterWildCards

function cards = filterNaturals(hand, allowWilds, predicate)
hand = filterWildCards(hand, allowWilds);
cards = hand(~[hand.isWild]);
keep = false(1, numel(cards));

for ii = 1:numel(cards)
    keep(ii) = predicate(cards(ii));
end

cards = cards(keep);
end % function filterNaturals

function cards = wildPool(hand, allowWilds)
if allowWilds
    hand = reshape(hand, 1, []);
    cards = hand([hand.isWild]);
else
    cards = Card.empty(1, 0);
end
end % function wildPool

function color = cardColor(card)
if card.suit == 2 || card.suit == 3
    color = 1; % red
else
    color = 2; % black
end
end % function cardColor

function match = makeMatch(cards, suitGroup)
match = struct('cards', reshape(cards, 1, []), 'suitGroup', suitGroup);
end % function makeMatch

function matches = emptyMatches
matches = repmat(makeMatch(Card.empty(1, 0), []), 1, 0);
end % function emptyMatches
