function remainingHand = removeCards(hand, usedCards)
% removeCards - Remove one instance of each used card from a hand.

remainingHand = reshape(hand, 1, []);
usedCards = reshape(usedCards, 1, []);

for ii = 1:numel(usedCards)
    cardIndex = findCardIndex(remainingHand, usedCards(ii));
    assert(~isempty(cardIndex), 'removeCards:CardNotFound', ...
        'Could not remove a card that is not present in the hand.')
    remainingHand(cardIndex) = [];
end

end % function removeCards

function cardIndex = findCardIndex(cards, targetCard)
cardIndex = [];

if isempty(cards)
    return
end

if targetCard.id ~= 0
    idMatches = find([cards.id] == targetCard.id, 1);
    if ~isempty(idMatches)
        cardIndex = idMatches;
        return
    end
end

for ii = 1:numel(cards)
    if cards(ii).rank == targetCard.rank && ...
            cards(ii).suit == targetCard.suit && ...
            cards(ii).deck == targetCard.deck && ...
            cards(ii).isWild == targetCard.isWild
        cardIndex = ii;
        return
    end
end

end % function findCardIndex
