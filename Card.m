classdef Card
    % Card - class to represent a single playing card

    properties
        rank(1,1) = 0 % 1...13 (ACE..KING)
        suit(1,1) = 0 % 1=CLUBS, 2=DIAMONDS, 3=HEARTS, 4=SPADES
        deck(1,1) = 0 % deck index
        id(1,1) = 0 % Unique card identity within a CardDeck
        isWild(1,1) logical = false
    end

    methods
        %---------------------------------------------------------------
        % disp
        function disp(me)
            n = length(me);
            for ii = 1:n

                fprintf("%s\n", me(ii).char)
            end % for ii
        end % function disp

        %---------------------------------------------------------------
        % char
        function txt = char(me,longform)
            arguments
                me(1,1) Card
                longform(1,1) = false
            end % arguments

            switch me.rank
                case {1,14}, d = "A"; L = "ACE";
                case {2,3,4,5,6,7,8,9}, d = num2str(me.rank); L = d;
                case {10}, d = "T"; L = "TEN";
                case {11}, d = "J"; L = "JACK";
                case {12}, d = "Q"; L = "QUEEN";
                case {13}, d = "K"; L = "KING";
                otherwise, d = "?"; L = "UNKNOWN";
            end
            suits = '♣♦♥♠';
            suits_L = ["CLUBS","DIAMONDS","HEARTS","SPADES"];
            if longform
                if me.suit >= 1 && me.suit <= numel(suits_L)
                    txt = sprintf("%s %s", L, suits_L(me.suit));
                else
                    txt = L;
                end
            else
                if me.suit >= 1 && me.suit <= numel(suits)
                    txt = sprintf("%s%s", d, suits(me.suit));
                else
                    txt = d;
                end
            end
        end % function char

        %---------------------------------------------------------------
        % sort
        function cards_out = sort(cards_in,rank_over_suit)
            arguments
                cards_in(1,:) Card
                rank_over_suit(1,1) = true
            end % arguments
            n = length(cards_in);
            if rank_over_suit
                rank_multiplier = 100;
                suit_multiplier = 1;
            else
                rank_multiplier = 1;
                suit_multiplier = 100;
            end
            vals = zeros(1,n);
            for ii = 1:n
                vals(ii) = cards_in(ii).rank * rank_multiplier +cards_in(ii).suit * suit_multiplier;
            end % for ii
            [~,order] = sort(vals);
            cards_out = cards_in(order);
            
        end% function sort

    end % methods

end % clasdef