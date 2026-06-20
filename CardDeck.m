classdef CardDeck < handle
    % CardDeck - A deck of cards, or possibly a sub-deck
    properties
        numDecks(1,1) = 4 % Number of 52 card decks
        numSuits(1,1) = 4 % Number of suits
        numRanks(1,1) = 13 % Number of ranks (denominations) (including 2's which are wild)
        cards(:,1) Card % List of all the cards in the deck(s)
    end % properties

    methods
        %---------------------------------------------------------------
        % CardDeck (constructor)
        function me = CardDeck(args)
            arguments
                args.numDecks(1,1) = 4
            end % arguments
            me.numDecks = args.numDecks;
            numCards = (me.numRanks*me.numSuits + 2)*me.numDecks; % 2 Jokers
            me.cards = repmat(Card,numCards,1);
            count = 0;
            for deck = 1:me.numDecks
                for suit = 1:me.numSuits
                    for rank = 1:me.numRanks
                        count = count + 1;
                        me.cards(count).rank = rank;
                        me.cards(count).suit = suit;
                        me.cards(count).deck = deck;
                        me.cards(count).id = count;
                        me.cards(count).isWild = rank == 2;
                    end % for rank
                end % for suit
                for jokers = 1:2
                    count = count + 1;
                    me.cards(count).rank = 2; % No real "Jokers", just use a 2
                    me.cards(count).suit = jokers;
                    me.cards(count).deck = deck;
                    me.cards(count).id = count;
                    me.cards(count).isWild = true;
                end
            end % for deck

        end % function CardDeck (constructor)

        %---------------------------------------------------------------
        % shuffle
        function shuffle(me)
            numCards = length(me.cards);
            order = randperm(numCards);
            me.cards = me.cards(order);
        end % function shuffle

        %---------------------------------------------------------------
        % deal
        function cards_out = deal(me,count)
            numCards = length(me.cards);
            assert(count < numCards)
            cards_out = me.cards(1:count);
        end % function shuffle

    end % methods
end % class def