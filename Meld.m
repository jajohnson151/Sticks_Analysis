classdef (Abstract) Meld
    methods (Abstract)
        % Hand: an array of Card objects
        % Returns: a cell array of Card arrays, where each element 
        % is a valid combination of cards that satisfies this meld.
        validCombinations = findMatches(obj, hand)
    end
end