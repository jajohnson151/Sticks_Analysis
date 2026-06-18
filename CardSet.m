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
                
                % 3. Evaluate combinations based on how many wildcards we need
                if numNaturals >= obj.Size
                    % Scenario A: We have enough natural cards to satisfy the set on their own!
                    % We find all nchoosek combinations of just the natural cards.
                    combos = nchoosek(matchNaturals, obj.Size);
                    for i = 1:size(combos, 1)
                        validCombinations{end+1} = combos(i, :); %#ok<AGROW>
                    end
                    
                    % (Optional addition): If your game allows a set to be padded with 
                    % extra wildcards even if you have enough naturals, you could mix 
                    % combinations here. The code below focuses on satisfying the exact size.
                    
                else
                    % Scenario B: We are short on natural cards and MUST use wildcards.
                    wildsNeeded = obj.Size - numNaturals;
                    
                    % Check if we actually have enough wildcards in the hand to bridge the gap
                    if wildsNeeded <= length(wildPool)
                        % Grab the exact number of wildcards required
                        wildsToUse = wildPool(1:wildsNeeded);
                        
                        % Combine ALL available matching naturals with the wildcards
                        % to form a completed set.
                        validCombinations{end+1} = [matchNaturals, wildsToUse]; %#ok<AGROW>
                    end
                end
            end
        end
    end
end % end class def

