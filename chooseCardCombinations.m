function combinations = chooseCardCombinations(cards, count)
% chooseCardCombinations - Return all count-card selections from a Card array.

cards = reshape(cards, 1, []);

if count == 0
    combinations = {Card.empty(1, 0)};
    return
end

if count > numel(cards)
    combinations = {};
    return
end

indexCombinations = nchoosek(1:numel(cards), count);
numCombinations = size(indexCombinations, 1);
combinations = cell(1, numCombinations);

for ii = 1:numCombinations
    combinations{ii} = cards(indexCombinations(ii, :));
end

end % function chooseCardCombinations
