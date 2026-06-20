classdef CardRun < Meld
    properties
        Size        % Required length of the run (e.g., 3, 4)
        SameSuit    % Logical: True if the run must be the same suit
    end
    
    methods
        function obj = CardRun(size, sameSuit)
            if nargin < 2, sameSuit = true; end
            obj.Size = max(size, 3); % Enforce game rule: Minimum size is 3
            obj.SameSuit = sameSuit;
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
            
            % RULE CHECK: If the entire hand doesn't have at least 2 naturals,
            % it's mathematically impossible to fulfill this meld.
            if length(naturalPool) < 2
                return;
            end
            
            % 2. Define all possible starting ranks for a run (1..13)
            maxStartRank = 13 - obj.Size + 1;
            
            if obj.SameSuit
                % Track suits (1=Clubs, 2=Diamonds, 3=Hearts, 4=Spades)
                for s = 1:4
                    % Isolate natural cards matching this suit
                    suitNaturals = naturalPool([naturalPool.suit] == s);
                    
                    % If this suit doesn't contain at least 2 natural cards, skip it
                    if length(suitNaturals) < 2
                        continue;
                    end
                    
                    % Test this suit against every possible run window
                    for startRank = 1:maxStartRank
                        targetRanks = startRank : (startRank + obj.Size - 1);
                        combos = obj.checkWindow(suitNaturals, wildPool, targetRanks);
                        validCombinations = [validCombinations, combos]; %#ok<AGROW>
                    end
                end
            else
                % Mixed suit run (Wildcards fill missing ranks, naturals can be any suit)
                for startRank = 1:maxStartRank
                    targetRanks = startRank : (startRank + obj.Size - 1);
                    combos = obj.checkWindow(naturalPool, wildPool, targetRanks);
                    validCombinations = [validCombinations, combos]; %#ok<AGROW>
                end
            end
        end
    end
    
    methods (Access = private)
        function combos = checkWindow(obj, availableNaturals, availableWilds, targetRanks)
            combos = {};
            
            matchPool = cell(1, obj.Size);
            wildsNeeded = 0;
            naturalsFound = 0;
            
            % Analyze the window rank by rank
            for i = 1:obj.Size
                currentRank = targetRanks(i);
                matchingCards = availableNaturals([availableNaturals.rank] == currentRank);
                
                if isempty(matchingCards)
                    % If no natural card matches, we MUST use a wildcard here
                    wildsNeeded = wildsNeeded + 1;
                    matchPool{i} = []; 
                else
                    matchPool{i} = matchingCards;
                    naturalsFound = naturalsFound + 1;
                end
            end
            
            % --- CONSTRAINT CHECKS ---
            % 1. Rule Check: Must contain at least two natural cards in this specific window
            if naturalsFound < 2
                return;
            end
            
            % 2. Resource Check: Do we have enough wildcards to fill the empty gaps?
            if wildsNeeded > length(availableWilds)
                return;
            end
            
            % Generate every valid concrete card array from natural choices
            % and every possible wildcard selection.
            combos = obj.buildCombinations(matchPool, availableWilds, wildsNeeded);
        end
        
        function combos = buildCombinations(obj, matchPool, availableWilds, wildsNeeded)
            wildCombos = chooseCardCombinations(availableWilds, wildsNeeded);
            combos = {};
            
            for wildIdx = 1:numel(wildCombos)
                windowCombos = obj.buildWindowCombinations( ...
                    matchPool, wildCombos{wildIdx}, 1, 1, Card.empty(1, 0));
                combos = [combos, windowCombos]; %#ok<AGROW>
            end
        end
        
        function combos = buildWindowCombinations(obj, matchPool, wildsToUse, rankIndex, wildIndex, partialCombo)
            if rankIndex > obj.Size
                combos = {partialCombo};
                return
            end
            
            combos = {};
            if isempty(matchPool{rankIndex})
                nextCombo = partialCombo;
                nextCombo(1, end+1) = wildsToUse(wildIndex);
                combos = obj.buildWindowCombinations( ...
                    matchPool, wildsToUse, rankIndex + 1, wildIndex + 1, nextCombo);
            else
                matchingCards = matchPool{rankIndex};
                for cardIdx = 1:numel(matchingCards)
                    nextCombo = partialCombo;
                    nextCombo(1, end+1) = matchingCards(cardIdx);
                    nextCombos = obj.buildWindowCombinations( ...
                        matchPool, wildsToUse, rankIndex + 1, wildIndex, nextCombo);
                    combos = [combos, nextCombos]; %#ok<AGROW>
                end
            end
        end
    end
end