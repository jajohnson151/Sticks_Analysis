function s = STICK_DEF_TYPE
% STICK_DEF_TYPE - Returns structure template for a stick definition

s = struct( ...
    'type', STICK_TYPES.UNDEFINED, ...
    'count', 0, ... % The number of cards required in the meld (3 or more)
    'allowWilds', true, ... % True if wild cards are allowed in the meld
    'rank', 0, ... % The card required matching denomination for RANKS   type, e.g. "4 SEVENS"
    'parity', 0, ... % 0=EVEN, 1=ODD matching parity for PARITY type, e.g. "11 ODD CARDS"
    'lowerBound', 0, ... % for BOUNDED type "9 CARDS <= 7"
    'upperBound', 0, ... % for BOUNDED type "9 CARDS <= 7"
    'color_list', 0, ... % 1=CLUBS, 2=DIAMONDS, 3=HEARTS, 4=SPADES; suits allow in the meld
    'lastfield', 0); % Just a placeholder

end % function s = STICK_DEF_TYPE

