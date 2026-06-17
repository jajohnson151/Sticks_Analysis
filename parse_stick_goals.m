function parse_stick_goals(goals)
% parse_stick_goals

arguments
    goals(:,1) string = get_sticks_goals
end % arguments

% Divide each goal into sub-goals
n = numel(goals);
for ii = 1:n
    no_wilds = false;
    no_wilds_in_run = false;
    goal = goals(ii);
    goal_parts = strtrim(strsplit(goal, ","));
    if ~isscalar(goal_parts)
        subgoals_unsplit = goal_parts(1);
        comma_phrase = goal_parts(2:end);
        assert(isscalar(comma_phrase));
        switch comma_phrase
            case "NO WILDS"
                no_wilds = true;
            case "NO WILDS IN RUN"
                no_wilds_in_run = true;
            case "EACH RUN SIZE 3+"
            case "KEEP 1"
            otherwise
                error('Unknown comma phrase "%s"', comma_phrase)
        end
    else
        subgoals_unsplit = goal_parts;
        comma_phrase = missing;
    end
    subgoals = strtrim(strsplit(subgoals_unsplit, " + "));
    % fprintf("[%3d] %d goals: %s\n", ii, length(subgoals), goal)
    stickDefList = repmat(STICK_DEF_TYPE,0,1);

    for jj = 1:length(subgoals)
        subgoal_base = subgoals(jj);
        stickDef = STICK_DEF_TYPE;
        stickDef.allowWilds(1) = ~no_wilds;

        [leadingNumber,valCount,errmsg,nextIndex] = sscanf(subgoal_base,'%d ');
        if valCount >= 1
            assert(isscalar(valCount))
            has_leading_number = true;
            subgoal = subgoal_base.extractAfter(nextIndex-1);
        else
            has_leading_number = false;
            subgoal = subgoal_base;
        end
        if subgoal.startsWith("STEAL")
            % Ignore special stick
            stickDef.type(1) = STICK_TYPES.SPECIAL;
        elseif subgoal.startsWith("SWAP")
            % Ignore special stick
            stickDef.type(1) = STICK_TYPES.SPECIAL;
        elseif subgoal.startsWith("FREE")
            % Ignore special stick
            stickDef.type(1) = STICK_TYPES.SPECIAL;
        elseif subgoal.startsWith("TRADE")
            % Ignore special stick
            stickDef.type(1) = STICK_TYPES.SPECIAL;
        elseif subgoal.startsWith("DRAW")
            % Ignore special stick
            stickDef.type(1) = STICK_TYPES.SPECIAL;
        elseif subgoal.startsWith("PLAY")
            % Ignore special stick
            stickDef.type(1) = STICK_TYPES.SPECIAL;
        elseif subgoal.startsWith("RUN OF ")
            therest = subgoal.extractAfter("RUN OF ");
            [runLength,valCount,errmsg,nextIndex] = sscanf(therest,"%d");
            assert(valCount == 1)
            therest = therest.extractAfter(nextIndex-1);
            assert(therest.strlength == 0)
            stickDef.type(1) = STICK_TYPES.RUN;
            stickDef.count(1) = runLength;
            stickDef.allowWilds(1) = ~(no_wilds | no_wilds_in_run);
        elseif subgoal.startsWith("RUNS OF ")
            str = subgoal.extractAfter("RUNS OF ");
            runLength = str2double(str);
            assert(~isnan(runLength))
            stickDef.type(1) = STICK_TYPES.RUN;
            stickDef.count(1) = runLength;
            stickDef.allowWilds(1) = ~(no_wilds | no_wilds_in_run);
            stickDef = repmat(stickDef,1,leadingNumber); % Multiple subgoals
        elseif subgoal.startsWith("RAINBOW RUN OF ")
            therest = subgoal.extractAfter("RAINBOW RUN OF ");
            [runLength,valCount,errmsg,nextIndex] = sscanf(therest,"%d");
            assert(valCount == 1)
            therest = therest.extractAfter(nextIndex-1);
            assert(therest.strlength == 0)
            stickDef.type(1) = STICK_TYPES.RAINBOW_RUN;
            stickDef.count(1) = runLength;
            stickDef.allowWilds(1) = ~(no_wilds | no_wilds_in_run);
        elseif subgoal.startsWith("MIXED-SUIT RUN OF ")
            therest = subgoal.extractAfter("MIXED-SUIT RUN OF ");
            [runLength,valCount,errmsg,nextIndex] = sscanf(therest,"%d");
            assert(valCount == 1)
            therest = therest.extractAfter(nextIndex-1);
            assert(therest.strlength == 0)
            stickDef.type(1) = STICK_TYPES.MIXEDSUIT_RUN;
            stickDef.count(1) = runLength;
            stickDef.allowWilds(1) = ~(no_wilds | no_wilds_in_run);
        elseif subgoal.startsWith("ALT-COLOR RUN OF ")
            therest = subgoal.extractAfter("ALT-COLOR RUN OF ");
            [runLength,valCount,errmsg,nextIndex] = sscanf(therest,"%d");
            assert(valCount == 1)
            therest = therest.extractAfter(nextIndex-1);
            assert(therest.strlength == 0)
            stickDef.type(1) = STICK_TYPES.ALTCOLOR_RUN;
            stickDef.count(1) = runLength;
            stickDef.allowWilds(1) = ~(no_wilds | no_wilds_in_run);
        elseif subgoal.startsWith("SET OF ")
            therest = subgoal.extractAfter("SET OF ");
            [setLength,valCount,errmsg,nextIndex] = sscanf(therest,"%d");
            assert(valCount == 1)
            therest = therest.extractAfter(nextIndex-1);
            assert(therest.strlength == 0)
            stickDef.type(1) = STICK_TYPES.SET;
            stickDef.count(1) = setLength;
        elseif subgoal.startsWith("SETS OF ")
            str = subgoal.extractAfter("SETS OF ");
            setLength = str2double(str);
            assert(~isnan(setLength))
            stickDef.type(1) = STICK_TYPES.SET;
            stickDef.count(1) = setLength;
            stickDef = repmat(stickDef,1,leadingNumber); % Multiple subgoals
        elseif subgoal == "KINGS"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 13;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "QUEENS"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 12;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "JACKS"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 11;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "TENS"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 10;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "NINES"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 9;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "EIGHTS"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 8;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "SEVENS"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 7;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "SIXES"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 6;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "FIVES"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 5;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "FOURS"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 4;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "THREES"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 3;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "ACES"
            stickDef.type(1) = STICK_TYPES.DENOMINATION;
            stickDef.denomination(1) = 1;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "ODD CARDS"
            stickDef.type(1) = STICK_TYPES.PARITY;
            stickDef.parity(1) = 1;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "EVEN CARDS"
            stickDef.type(1) = STICK_TYPES.PARITY;
            stickDef.parity(1) = 0;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "FACE CARDS"
            stickDef.type(1) = STICK_TYPES.BOUNDED;
            stickDef.lowerBound(1) = 11;
            stickDef.upperBound(1) = 13;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "NUMBER CARDS"
            stickDef.type(1) = STICK_TYPES.BOUNDED;
            stickDef.lowerBound(1) = 1;
            stickDef.upperBound(1) = 10;
            stickDef.count(1) = leadingNumber;
        elseif subgoal.startsWith("CARDS ALL >= ")
            therest = subgoal.extractAfter("CARDS ALL >= ");
            [cardValue,valCount,errmsg,nextIndex] = sscanf(therest,"%d");
            assert(valCount == 1)
            stickDef.type(1) = STICK_TYPES.BOUNDED;
            stickDef.lowerBound(1) = cardValue;
            stickDef.upperBound(1) = 14;
            stickDef.count(1) = leadingNumber;
        elseif subgoal.startsWith("CARDS ALL <= ")
            therest = subgoal.extractAfter("CARDS ALL <= ");
            [cardValue,valCount,errmsg,nextIndex] = sscanf(therest,"%d");
            assert(valCount == 1)
            stickDef.type(1) = STICK_TYPES.BOUNDED;
            stickDef.lowerBound(1) = 1;
            stickDef.upperBound(1) = cardValue;
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "CLUBS"
            stickDef.type(1) = STICK_TYPES.SAME_SUIT;
            stickDef.color_list = 1; % Clubs, Diamonds, Hearts, Spades
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "DIAMONDS"
            stickDef.type(1) = STICK_TYPES.SAME_SUIT;
            stickDef.color_list = [1 2 3 4]; % Clubs, Diamonds, Hearts, Spades
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "HEARTS"
            stickDef.type(1) = STICK_TYPES.SAME_SUIT;
            stickDef.color_list = 2; % Clubs, Diamonds, Hearts, Spades
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "SPADES"
            stickDef.type(1) = STICK_TYPES.SAME_SUIT;
            stickDef.color_list = 3; % Clubs, Diamonds, Hearts, Spades
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "SAME COLOR"
            stickDef.type(1) = STICK_TYPES.SAME_COLOR;
            stickDef.color_list = 4; % Clubs, Diamonds, Hearts, Spades
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "SAME SUIT"
            stickDef.type(1) = STICK_TYPES.SAME_SUIT;
            stickDef.color_list = [1 2 3 4]; % Clubs, Diamonds, Hearts, Spades
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "RED CARDS"
            stickDef.type(1) = STICK_TYPES.SAME_COLOR;
            stickDef.color_list = [1 3]; % Clubs, Diamonds, Hearts, Spades
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "BLACK CARDS"
            stickDef.type(1) = STICK_TYPES.SAME_COLOR;
            stickDef.color_list = [2 4]; % Clubs, Diamonds, Hearts, Spades
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "CARDS OF ONE SUIT"
            stickDef.type(1) = STICK_TYPES.SAME_SUIT;
            stickDef.color_list = [2 4]; % Clubs, Diamonds, Hearts, Spades
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "CARDS OF ANOTHER SUIT"
            stickDef.type(1) = STICK_TYPES.ANOTHER_SUIT;
            stickDef.color_list = [2 4]; % Clubs, Diamonds, Hearts, Spades
            stickDef.count(1) = leadingNumber;
        elseif subgoal == "CARDS EACH OF ALL 4 SUITS"
            for suit = 1:4
                stickDef(suit).type(1) = STICK_TYPES.ANOTHER_SUIT;
                stickDef(suit).color_list = suit; % Clubs, Diamonds, Hearts, Spades
                stickDef(suit).count(1) = leadingNumber;
                stickDef(suit).allowWilds(1) = ~no_wilds;
            end
        elseif subgoal == "CONSECUTIVE PAIRS"
            % Ignore
            stickDef.type(1) = STICK_TYPES.SPECIAL;
        elseif subgoal == "CARDS IN RUNS"
            stickDef.type(1) = STICK_TYPES.MULTI_RUN;
            stickDef.count(1) = leadingNumber;
        else
            fprintf("[%3d][%d] No match: %s\n", ii, jj, subgoal_base)

        end
        % [vals,valCount,errmsg,nextIndex] = sscanf(subgoal,"%d CARDS EACH OF ALL 4 SUITS");

        stickDefList = [stickDefList,stickDef];
    end % for jj

    goalDef = struct( ...
        'goalText', goal, ...
        'stickDefList', stickDefList);
    if ii == 1
        goalDefList = repmat(goalDef,1,n);
    else
        goalDefList(ii) = goalDef;
    end
end % for ii

end % function parse_stick_goals

