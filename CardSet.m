classdef CardSet < Meld
    properties
        Size % Required size of the set (e.g., 3 for three-of-a-kind, 4 for four-of-a-kind)
    end
    
    methods
        function obj = CardSet(size)
            if nargin < 1, size = 3; end
            obj.Size = max(size, 3); % Enforce a minimum size of 3
        end
        
        function validCombinations = findMatches(obj, hand)
            validCombinations = {};
            if length(hand) < obj.Size
                return; 
            end
            
            % 1. Separate wildcards from natural cards
            isWildMask = [hand.isWild];
            wildPool = hand(isWildMask);
            naturalPool = hand(~isWildMask);
            
            % If we don't have at least 2 natural cards in the whole hand, 
            % no valid set can ever be made under the game rules.
            if length(naturalPool) < 2
                return;
            end
            
            % 2. Group natural cards by rank (1..13)
            naturalRanks = [naturalPool.rank];
            uniqueRanks = unique(naturalRanks);
            
            for r = uniqueRanks
                % Gather all natural cards matching this specific rank
                matchNaturals = naturalPool(naturalRanks == r);
                numNaturals = length(matchNaturals);
                
                % RULE CHECK: Must have at least two natural cards of this rank
                if numNaturals < 2
                    continue; 
                end
                
                minNaturalsToUse = max(2, obj.Size - length(wildPool));
                maxNaturalsToUse = min(numNaturals, obj.Size);
                
                for naturalsToUse = minNaturalsToUse:maxNaturalsToUse
                    wildsToUse = obj.Size - naturalsToUse;
                    naturalCombos = chooseCardCombinations(matchNaturals, naturalsToUse);
                    wildCombos = chooseCardCombinations(wildPool, wildsToUse);
                    
                    for naturalIdx = 1:numel(naturalCombos)
                        for wildIdx = 1:numel(wildCombos)
                            validCombinations{end+1} = [naturalCombos{naturalIdx}, wildCombos{wildIdx}]; %#ok<AGROW>
                        end
                    end
                end
            end
        end
    end
end % end class def