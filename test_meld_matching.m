function test_meld_matching
% test_meld_matching - Exercize meld matching with intentionally built hands.
%
% These are deterministic unit-style checks. Each hand is constructed to
% either satisfy or fail a specific meld rule, so failures are easier to
% diagnose than in Monte Carlo output.

fprintf("Testing CardSet.findMatches...\n");
testCardSetMatches;

fprintf("Testing CardRun.findMatches...\n");
testCardRunMatches;

fprintf("Testing findMeldLayouts recursion...\n");
testRecursiveMeldLayouts;

fprintf("Testing parsed stick goals...\n");
testParsedStickGoals;

fprintf("All meld matching tests passed.\n");

end % function test_meld_matching

function testCardSetMatches
% Two natural sevens plus any one wild should satisfy a set of three.
hand = [card(7, 1, 1), card(7, 2, 2), wild(3), wild(4)];
matches = CardSet(3).findMatches(hand);
assert(numel(matches) == 2, ...
    "Expected two set matches because either wildcard can complete the set.");
assert(all(cellfun(@numel, matches) == 3), ...
    "Every CardSet match should contain exactly three cards.");

% One natural seven plus wilds is not enough: every set needs two naturals.
hand = [card(7, 1, 1), wild(2), wild(3)];
matches = CardSet(3).findMatches(hand);
assert(isempty(matches), ...
    "A set with fewer than two natural cards should not match.");

% Three natural sevens plus one wild should include natural-only and
% wild-assisted choices.
hand = [card(7, 1, 1), card(7, 2, 2), card(7, 3, 3), wild(4)];
matches = CardSet(3).findMatches(hand);
assert(numel(matches) == 4, ...
    "Expected one natural-only set plus three two-natural/one-wild sets.");
end % function testCardSetMatches

function testCardRunMatches
% 3C, 4C, and a wild can make 3C-4C-5C.
hand = [card(3, 1, 1), card(4, 1, 2), wild(3)];
matches = CardRun(3, true).findMatches(hand);
assert(~isempty(matches), ...
    "Two same-suit naturals plus a wild should complete a same-suit run.");
assert(any(cellfun(@(match) numel(match) == 3, matches)), ...
    "A run match should contain exactly the requested run size.");

% Same-suit runs need two naturals in the same suit window.
hand = [card(3, 1, 1), card(5, 2, 2), wild(3)];
matches = CardRun(3, true).findMatches(hand);
assert(isempty(matches), ...
    "Naturals split across suits should not satisfy a same-suit run.");

% Mixed-suit runs allow naturals from different suits.
hand = [card(3, 1, 1), card(4, 2, 2), card(5, 4, 3)];
matches = CardRun(3, false).findMatches(hand);
assert(~isempty(matches), ...
    "A mixed-suit run should accept consecutive naturals from different suits.");

% One natural plus wilds is still invalid because a run needs two naturals.
hand = [card(3, 1, 1), wild(2), wild(3)];
matches = CardRun(3, true).findMatches(hand);
assert(isempty(matches), ...
    "A run with fewer than two natural cards should not match.");
end % function testCardRunMatches

function testRecursiveMeldLayouts
% This hand has enough distinct cards for both melds:
% - same-suit run: 3C, 4C, wild
% - set: 7C, 7D, another wild
hand = [ ...
    card(3, 1, 1), card(4, 1, 2), wild(3), ...
    card(7, 1, 4), card(7, 2, 5), wild(6)];
layouts = findMeldLayouts({CardRun(3, true), CardSet(3)}, hand, MaxSolutions=20);
assert(~isempty(layouts), ...
    "Recursive evaluator should find a non-overlapping run plus set layout.");
assert(all(cellfun(@numel, layouts{1}) == [3 3]), ...
    "A two-meld layout should contain one three-card run and one three-card set.");

% Removing one wildcard makes the two melds individually plausible, but not
% jointly achievable without reusing the same wild card.
hand = [ ...
    card(3, 1, 1), card(4, 1, 2), wild(3), ...
    card(7, 1, 4), card(7, 2, 5)];
layouts = findMeldLayouts({CardRun(3, true), CardSet(3)}, hand, MaxSolutions=20);
assert(isempty(layouts), ...
    "Recursive evaluator must reject layouts that would reuse one wildcard.");

% Order should not hide a solution: the same hand should also satisfy set
% first, then run, because removeCards consumes only the selected cards.
hand = [ ...
    card(3, 1, 1), card(4, 1, 2), wild(3), ...
    card(7, 1, 4), card(7, 2, 5), wild(6)];
layouts = findMeldLayouts({CardSet(3), CardRun(3, true)}, hand, MaxSolutions=20);
assert(~isempty(layouts), ...
    "Recursive evaluator should find a solution regardless of meld order.");
end % function testRecursiveMeldLayouts

function testParsedStickGoals
% Parsed goal: RUN OF 3 + SET OF 3. This checks parse_stick_goals plus
% hand_achieves_goal, which uses its own recursive requirement matcher.
goalDef = parse_stick_goals("RUN OF 3 + SET OF 3");
hand = [ ...
    card(3, 1, 1), card(4, 1, 2), wild(3), ...
    card(7, 1, 4), card(7, 2, 5), wild(6)];
[achieved, status] = hand_achieves_goal(goalDef, hand, MaxMatches=100);
assert(status == "ok" && achieved, ...
    "Parsed RUN OF 3 + SET OF 3 should be achieved by this constructed hand.");

hand = [ ...
    card(3, 1, 1), card(4, 1, 2), wild(3), ...
    card(7, 1, 4), card(7, 2, 5)];
[achieved, status] = hand_achieves_goal(goalDef, hand, MaxMatches=100);
assert(status == "ok" && ~achieved, ...
    "Parsed RUN OF 3 + SET OF 3 should fail when both melds need the same wild.");

% Parsed goal: rank requirement with NO WILDS.
goalDef = parse_stick_goals("4 KINGS, NO WILDS");
hand = [card(13, 1, 1), card(13, 2, 2), card(13, 3, 3), card(13, 4, 4)];
[achieved, status] = hand_achieves_goal(goalDef, hand, MaxMatches=100);
assert(status == "ok" && achieved, ...
    "Four natural kings should satisfy 4 KINGS, NO WILDS.");

hand = [card(13, 1, 1), card(13, 2, 2), card(13, 3, 3), wild(4)];
[achieved, status] = hand_achieves_goal(goalDef, hand, MaxMatches=100);
assert(status == "ok" && ~achieved, ...
    "A wildcard should not satisfy a NO WILDS rank requirement.");

% Parsed goal: two cards in every suit, no wilds.
goalDef = parse_stick_goals("2 CARDS EACH OF ALL 4 SUITS, NO WILDS");
hand = [ ...
    card(3, 1, 1), card(4, 1, 2), ...
    card(5, 2, 3), card(6, 2, 4), ...
    card(7, 3, 5), card(8, 3, 6), ...
    card(9, 4, 7), card(10, 4, 8)];
[achieved, status] = hand_achieves_goal(goalDef, hand, MaxMatches=100);
assert(status == "ok" && achieved, ...
    "Two natural cards in each suit should satisfy the all-suits goal.");

hand(end) = wild(8);
[achieved, status] = hand_achieves_goal(goalDef, hand, MaxMatches=100);
assert(status == "ok" && ~achieved, ...
    "A wildcard should not fill a NO WILDS all-suits goal.");
end % function testParsedStickGoals

function c = card(rank, suit, id)
c = Card;
c.rank = rank;
c.suit = suit;
c.deck = 1;
c.id = id;
c.isWild = false;
end % function card

function c = wild(id)
c = card(2, 1, id);
c.isWild = true;
end % function wild
