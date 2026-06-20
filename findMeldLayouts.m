function layouts = findMeldLayouts(melds, hand, args)
% findMeldLayouts - Find non-overlapping card layouts for multiple melds.
%
% Each returned layout is a cell array with one Card array per requested
% meld, in the same order as the input meld list.

arguments
    melds
    hand
    args.MaxSolutions(1,1) double = Inf
end % arguments

melds = normalizeMeldList(melds);
hand = reshape(hand, 1, []);
layouts = findMeldLayoutsRecursive(melds, hand, args.MaxSolutions);

end % function findMeldLayouts

function layouts = findMeldLayoutsRecursive(melds, hand, maxSolutions)
if isempty(melds)
    layouts = {{}};
    return
end

layouts = {};
firstMeld = melds{1};
remainingMelds = melds(2:end);
firstMatches = firstMeld.findMatches(hand);

for matchIdx = 1:numel(firstMatches)
    usedCards = firstMatches{matchIdx};
    remainingHand = removeCards(hand, usedCards);
    remainingLayouts = findMeldLayoutsRecursive(remainingMelds, remainingHand, maxSolutions);
    
    for layoutIdx = 1:numel(remainingLayouts)
        layouts{end+1} = [{usedCards}, remainingLayouts{layoutIdx}]; %#ok<AGROW>
        
        if numel(layouts) >= maxSolutions
            return
        end
    end
end

end % function findMeldLayoutsRecursive

function melds = normalizeMeldList(melds)
if iscell(melds)
    return
end

melds = num2cell(melds);

end % function normalizeMeldList
