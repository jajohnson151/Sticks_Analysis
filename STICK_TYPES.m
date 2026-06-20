classdef STICK_TYPES < int32
    enumeration
        UNDEFINED(-1)
        SPECIAL(1) % "STEAL A STICK..."
        SUIT_COLLECTIONS(1) % "2 CARDS EACH OF ALL 4 SUITS"
        RUN(2)
        SET(3)
        RAINBOW_RUN(4)
        MIXEDSUIT_RUN(5)
        ALTCOLOR_RUN(6)
        RANK(7) % "5 KINGS"
        PARITY(8) % "11 ODD CARDS"
        BOUNDED(9) % Value face value is bounded, e.h. <= 7
        SUIT(10) % "7 HEARTS"
        SAME_SUIT(11)
        ANOTHER_SUIT(12)
        SAME_COLOR(13)
        COLOR(14) % 8 RED CARDS
        MULTI_RUN(15) % "9 CARDS IN RUNS"
        CONSECUTIVE_PAIRS(16) % "3 CONSECUTIVE PAIRS"
    end
end % classdef STICK_TYPES

