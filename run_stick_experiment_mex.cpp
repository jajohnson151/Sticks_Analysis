#include "mex.h"

#include <algorithm>
#include <bitset>
#include <cmath>
#include <cstdint>
#include <functional>
#include <limits>
#include <numeric>
#include <random>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

constexpr int kMaxCards = 256;

enum class StickType {
    Special,
    Run,
    Set,
    RainbowRun,
    MixedSuitRun,
    AltColorRun,
    Rank,
    Parity,
    Bounded,
    SameSuit,
    AnotherSuit,
    SameColor,
    MultiRun,
    ConsecutivePairs,
    Unsupported
};

struct Card {
    int id = 0;
    int rank = 0;
    int suit = 0;
    bool wild = false;
};

struct Requirement {
    StickType type = StickType::Unsupported;
    int count = 0;
    bool allowWilds = true;
    int rank = 0;
    int parity = 0;
    int lowerBound = 0;
    int upperBound = 0;
    std::vector<int> values;
};

struct Goal {
    std::string text;
    std::vector<Requirement> reqs;
};

struct Match {
    std::bitset<kMaxCards> cards;
    int suitGroup = 0;
};

struct Options {
    int M = 100;
    int initialHandSize = 15;
    int numDecks = 4;
    int maxMatches = 5000;
    bool verbose = false;
    uint32_t seed = std::random_device{}();
    std::vector<int> goalIndices;
};

bool startsWith(const std::string& text, const std::string& prefix) {
    return text.rfind(prefix, 0) == 0;
}

std::string trim(const std::string& text) {
    const char* ws = " \t\r\n";
    const size_t first = text.find_first_not_of(ws);
    if (first == std::string::npos) {
        return "";
    }
    const size_t last = text.find_last_not_of(ws);
    return text.substr(first, last - first + 1);
}

std::vector<std::string> split(const std::string& text, const std::string& delim) {
    std::vector<std::string> parts;
    size_t start = 0;
    while (true) {
        const size_t pos = text.find(delim, start);
        if (pos == std::string::npos) {
            parts.push_back(trim(text.substr(start)));
            break;
        }
        parts.push_back(trim(text.substr(start, pos - start)));
        start = pos + delim.size();
    }
    return parts;
}

int parseLeadingNumber(const std::string& text, std::string& rest) {
    std::istringstream iss(text);
    int value = 0;
    if (iss >> value) {
        std::getline(iss, rest);
        rest = trim(rest);
        return value;
    }
    rest = text;
    return 0;
}

int cardColor(const Card& card) {
    return (card.suit == 2 || card.suit == 3) ? 1 : 2; // 1=red, 2=black
}

int requiredNaturalCount(int cardCount) {
    return std::min(2, cardCount);
}

int requiredCardCount(const Requirement& req) {
    if (req.type == StickType::ConsecutivePairs) {
        return 2 * req.count;
    }
    return req.count;
}

std::vector<std::string> allGoalTexts() {
    return {
        "2 CARDS EACH OF ALL 4 SUITS, NO WILDS",
        "3 CONSECUTIVE PAIRS",
        "4 CARDS EACH OF ALL 4 SUITS",
        "6 HEARTS + 6 CLUBS",
        "STEAL A WILD CARD FROM ANY PLAYER",
        "STEAL A COMPLETED STICK FROM ANY PLAYER",
        "SWAP HAND WITH ANY PLAYER",
        "STEAL A WILD CARD FROM LEFT PLAYER",
        "3 RUNS OF 4",
        "7 SEVENS",
        "RUN OF 5 + SET OF 6",
        "4 KINGS, NO WILDS",
        "RUN OF 8",
        "RUN OF 3 + SET OF 5, NO WILDS IN RUN",
        "2 RUNS OF 5",
        "RUN OF 6 + 6 SAME SUIT",
        "RUN OF 3 + RUN OF 7",
        "6 SEVENS",
        "RUN OF 3 + SET OF 7",
        "RUN OF 6 + 5 FACE CARDS",
        "9 FACE CARDS",
        "RUN OF 4 + SET OF 6",
        "3 SETS OF 4",
        "RUN OF 7",
        "2 SETS OF 5",
        "RUN OF 4 + 7 FACE CARDS",
        "RUN OF 6 + SET OF 4",
        "SET OF 3 + SET OF 4 + SET OF 5",
        "RUN OF 6 + RAINBOW RUN OF 4",
        "RUN OF 6 + 4 FACE CARDS",
        "RUN OF 5 + SET OF 5",
        "RUN OF 3 + RUN OF 6",
        "RUN OF 4 + RUN OF 5",
        "12 CARDS ALL >= 8",
        "ALT-COLOR RUN OF 9",
        "12 CARDS ALL <= 7",
        "5 JACKS",
        "RUN OF 5 + 6 SAME SUIT",
        "SET OF 7",
        "10 RED CARDS, NO WILDS",
        "ALT-COLOR RUN OF 5, NO WILDS",
        "RUN OF 6 + 3 EVEN CARDS",
        "RAINBOW RUN OF 4 + SET OF 6",
        "10 BLACK CARDS, NO WILDS",
        "RUN OF 4 + 7 SAME SUIT",
        "RUN OF 3 + 8 EVEN CARDS",
        "RUN OF 5 + 5 FACE CARDS",
        "ALT-COLOR RUN OF 7 + SET OF 4",
        "RUN OF 6 + 3 ODD CARDS",
        "MIXED-SUIT RUN OF 12",
        "ALT-COLOR RUN OF 7 + RAINBOW RUN OF 4",
        "RUN OF 6 + 4 SAME SUIT",
        "MIXED-SUIT RUN OF 5 + SET OF 6",
        "RUN OF 6 + 6 NUMBER CARDS",
        "RUN OF 6 + 5 NUMBER CARDS",
        "RUN OF 6",
        "RUN OF 6 + 3 SAME SUIT",
        "RUN OF 6 + 4 SAME COLOR",
        "RUN OF 4 + 6 FACE CARDS",
        "7 SAME SUIT, NO WILDS",
        "SET OF 6 + SET OF 3, NO WILDS",
        "MIXED-SUIT RUN OF 7 + SET OF 5",
        "MIXED-SUIT RUN OF 6 + SET OF 4, NO WILDS IN RUN",
        "SET OF 4 + SET OF 4, NO WILDS",
        "ALT-COLOR RUN OF 8",
        "ALT-COLOR RUN OF 8 + 3 SAME SUIT",
        "2 RUNS OF 4",
        "RUN OF 4 + RUN OF 4",
        "8 CARDS IN RUNS, EACH RUN SIZE 3+",
        "4 CARDS OF ONE SUIT + 8 CARDS OF ANOTHER SUIT",
        "RUN OF 3 + SET OF 4, NO WILDS IN RUN",
        "ALT-COLOR RUN OF 7 + 5 ODD CARDS",
        "RUN OF 5 + 5 EVEN CARDS",
        "RUN OF 5 + MIXED-SUIT RUN OF 6",
        "SET OF 3 + SET OF 6",
        "RUN OF 4 + SET OF 5",
        "MIXED-SUIT RUN OF 5 + SET OF 4, NO WILDS IN RUN",
        "2 CARDS OF ONE SUIT + 8 CARDS OF ANOTHER SUIT",
        "3 CARDS OF ONE SUIT + 8 CARDS OF ANOTHER SUIT",
        "SET OF 3 + SET OF 4 + SET OF 4",
        "ALT-COLOR RUN OF 5 + SET OF 5",
        "SET OF 3 + SET OF 3 + SET OF 5",
        "SET OF 4 + SET OF 5",
        "SET OF 5 + SET OF 4",
        "RUN OF 5 + SET OF 4",
        "3 RUNS OF 3",
        "9 CARDS IN RUNS, EACH RUN SIZE 3+",
        "RUN OF 3 + RUN OF 5",
        "RUN OF 5 + RAINBOW RUN OF 4",
        "SET OF 4, NO WILDS",
        "RUN OF 5 + SET OF 3, NO WILDS IN RUN",
        "11 CARDS ALL <= 7",
        "11 CARDS ALL >= 8",
        "ALT-COLOR RUN OF 6 + SET OF 4",
        "RUN OF 4 + 6 EVEN CARDS",
        "RUN OF 5 + 5 SAME SUIT",
        "4 SETS OF 3",
        "10 SAME COLOR, NO WILDS",
        "RUN OF 5 + 4 EVEN CARDS",
        "ALT-COLOR RUN OF 7 + SET OF 3",
        "RUN OF 5 + 7 SAME COLOR",
        "SET OF 6",
        "RUN OF 3 + 7 SAME SUIT",
        "RAINBOW RUN OF 4 + SET OF 5",
        "DRAW 2 STICKS, KEEP 1",
        "DRAW ONLY FROM DECK THIS ROUND",
        "DRAW ONLY FROM DISCARD THIS ROUND",
        "FREE STICK",
        "PLAY ENTIRE HAND IN ONE TURN",
        "TRADE HAND WITH RIGHT PLAYER"
    };
}

Requirement makeRequirement(StickType type, int count, bool allowWilds) {
    Requirement req;
    req.type = type;
    req.count = count;
    req.allowWilds = allowWilds;
    return req;
}

Goal parseGoal(const std::string& goalText) {
    Goal goal;
    goal.text = goalText;

    bool noWilds = false;
    bool noWildsInRun = false;
    std::string subgoalsText = goalText;
    const std::vector<std::string> commaParts = split(goalText, ",");
    if (commaParts.size() > 1) {
        subgoalsText = commaParts[0];
        const std::string phrase = commaParts[1];
        if (phrase == "NO WILDS") {
            noWilds = true;
        } else if (phrase == "NO WILDS IN RUN") {
            noWildsInRun = true;
        }
    }

    for (const std::string& subgoalBase : split(subgoalsText, " + ")) {
        std::string subgoal;
        const int leading = parseLeadingNumber(subgoalBase, subgoal);
        const bool defaultAllowWilds = !noWilds;

        if (startsWith(subgoal, "STEAL") || startsWith(subgoal, "SWAP") ||
            startsWith(subgoal, "FREE") || startsWith(subgoal, "TRADE") ||
            startsWith(subgoal, "DRAW") || startsWith(subgoal, "PLAY")) {
            goal.reqs.push_back(makeRequirement(StickType::Special, 0, false));
        } else if (startsWith(subgoal, "RUN OF ")) {
            const int count = std::stoi(subgoal.substr(7));
            goal.reqs.push_back(makeRequirement(StickType::Run, count, !(noWilds || noWildsInRun)));
        } else if (startsWith(subgoal, "RUNS OF ")) {
            const int count = std::stoi(subgoal.substr(8));
            for (int ii = 0; ii < leading; ++ii) {
                goal.reqs.push_back(makeRequirement(StickType::Run, count, !(noWilds || noWildsInRun)));
            }
        } else if (startsWith(subgoal, "RAINBOW RUN OF ")) {
            const int count = std::stoi(subgoal.substr(15));
            goal.reqs.push_back(makeRequirement(StickType::RainbowRun, count, !(noWilds || noWildsInRun)));
        } else if (startsWith(subgoal, "MIXED-SUIT RUN OF ")) {
            const int count = std::stoi(subgoal.substr(18));
            goal.reqs.push_back(makeRequirement(StickType::MixedSuitRun, count, !(noWilds || noWildsInRun)));
        } else if (startsWith(subgoal, "ALT-COLOR RUN OF ")) {
            const int count = std::stoi(subgoal.substr(17));
            goal.reqs.push_back(makeRequirement(StickType::AltColorRun, count, !(noWilds || noWildsInRun)));
        } else if (startsWith(subgoal, "SET OF ")) {
            const int count = std::stoi(subgoal.substr(7));
            goal.reqs.push_back(makeRequirement(StickType::Set, count, defaultAllowWilds));
        } else if (startsWith(subgoal, "SETS OF ")) {
            const int count = std::stoi(subgoal.substr(8));
            for (int ii = 0; ii < leading; ++ii) {
                goal.reqs.push_back(makeRequirement(StickType::Set, count, defaultAllowWilds));
            }
        } else if (subgoal == "CONSECUTIVE PAIRS") {
            goal.reqs.push_back(makeRequirement(StickType::ConsecutivePairs, leading, false));
        } else if (subgoal == "CARDS IN RUNS") {
            goal.reqs.push_back(makeRequirement(StickType::MultiRun, leading, defaultAllowWilds));
        } else if (subgoal == "ODD CARDS" || subgoal == "EVEN CARDS") {
            Requirement req = makeRequirement(StickType::Parity, leading, defaultAllowWilds);
            req.parity = (subgoal == "ODD CARDS") ? 1 : 0;
            goal.reqs.push_back(req);
        } else if (subgoal == "FACE CARDS" || subgoal == "NUMBER CARDS") {
            Requirement req = makeRequirement(StickType::Bounded, leading, defaultAllowWilds);
            req.lowerBound = (subgoal == "FACE CARDS") ? 11 : 1;
            req.upperBound = (subgoal == "FACE CARDS") ? 13 : 10;
            goal.reqs.push_back(req);
        } else if (startsWith(subgoal, "CARDS ALL >= ")) {
            Requirement req = makeRequirement(StickType::Bounded, leading, defaultAllowWilds);
            req.lowerBound = std::stoi(subgoal.substr(13));
            req.upperBound = 14;
            goal.reqs.push_back(req);
        } else if (startsWith(subgoal, "CARDS ALL <= ")) {
            Requirement req = makeRequirement(StickType::Bounded, leading, defaultAllowWilds);
            req.lowerBound = 1;
            req.upperBound = std::stoi(subgoal.substr(13));
            goal.reqs.push_back(req);
        } else if (subgoal == "CLUBS" || subgoal == "DIAMONDS" || subgoal == "HEARTS" || subgoal == "SPADES") {
            Requirement req = makeRequirement(StickType::SameSuit, leading, defaultAllowWilds);
            if (subgoal == "CLUBS") req.values = {1};
            if (subgoal == "DIAMONDS") req.values = {2};
            if (subgoal == "HEARTS") req.values = {3};
            if (subgoal == "SPADES") req.values = {4};
            goal.reqs.push_back(req);
        } else if (subgoal == "SAME SUIT" || subgoal == "CARDS OF ONE SUIT") {
            Requirement req = makeRequirement(StickType::SameSuit, leading, defaultAllowWilds);
            req.values = {1, 2, 3, 4};
            goal.reqs.push_back(req);
        } else if (subgoal == "CARDS OF ANOTHER SUIT") {
            Requirement req = makeRequirement(StickType::AnotherSuit, leading, defaultAllowWilds);
            req.values = {1, 2, 3, 4};
            goal.reqs.push_back(req);
        } else if (subgoal == "CARDS EACH OF ALL 4 SUITS") {
            for (int suit = 1; suit <= 4; ++suit) {
                Requirement req = makeRequirement(StickType::AnotherSuit, leading, defaultAllowWilds);
                req.values = {suit};
                goal.reqs.push_back(req);
            }
        } else if (subgoal == "SAME COLOR" || subgoal == "RED CARDS" || subgoal == "BLACK CARDS") {
            Requirement req = makeRequirement(StickType::SameColor, leading, defaultAllowWilds);
            if (subgoal == "SAME COLOR") req.values = {1, 2};
            if (subgoal == "RED CARDS") req.values = {1};
            if (subgoal == "BLACK CARDS") req.values = {2};
            goal.reqs.push_back(req);
        } else {
            const std::vector<std::pair<std::string, int>> ranks = {
                {"ACES", 1}, {"THREES", 3}, {"FOURS", 4}, {"FIVES", 5},
                {"SIXES", 6}, {"SEVENS", 7}, {"EIGHTS", 8}, {"NINES", 9},
                {"TENS", 10}, {"JACKS", 11}, {"QUEENS", 12}, {"KINGS", 13}
            };
            bool matched = false;
            for (const auto& rank : ranks) {
                if (subgoal == rank.first) {
                    Requirement req = makeRequirement(StickType::Rank, leading, defaultAllowWilds);
                    req.rank = rank.second;
                    goal.reqs.push_back(req);
                    matched = true;
                    break;
                }
            }
            if (!matched) {
                goal.reqs.push_back(makeRequirement(StickType::Unsupported, 0, false));
            }
        }
    }

    return goal;
}

std::vector<Card> createDeck(int numDecks) {
    std::vector<Card> deck;
    deck.reserve(numDecks * 54);
    int id = 0;
    for (int deckIdx = 1; deckIdx <= numDecks; ++deckIdx) {
        for (int suit = 1; suit <= 4; ++suit) {
            for (int rank = 1; rank <= 13; ++rank) {
                deck.push_back(Card{id++, rank, suit, rank == 2});
            }
        }
        for (int joker = 1; joker <= 2; ++joker) {
            deck.push_back(Card{id++, 2, joker, true});
        }
    }
    return deck;
}

std::vector<int> filteredIndices(const std::vector<Card>& deck, int handSize, bool includeWilds,
                                 const std::function<bool(const Card&)>& predicate) {
    std::vector<int> out;
    for (int ii = 0; ii < handSize; ++ii) {
        const Card& card = deck[ii];
        if (!includeWilds && card.wild) {
            continue;
        }
        if (predicate(card)) {
            out.push_back(ii);
        }
    }
    return out;
}

std::vector<int> wildIndices(const std::vector<Card>& deck, int handSize, bool allowWilds) {
    if (!allowWilds) {
        return {};
    }
    return filteredIndices(deck, handSize, true, [](const Card& card) { return card.wild; });
}

void chooseCards(const std::vector<int>& cards, int count, size_t maxCombos,
                 std::vector<std::bitset<kMaxCards>>& combos) {
    if (combos.size() >= maxCombos) {
        return;
    }
    if (count == 0) {
        combos.emplace_back();
        return;
    }
    if (count > static_cast<int>(cards.size())) {
        return;
    }

    std::bitset<kMaxCards> partial;
    std::function<void(int, int, std::bitset<kMaxCards>&)> rec =
        [&](int start, int remaining, std::bitset<kMaxCards>& mask) {
            if (combos.size() >= maxCombos) {
                return;
            }
            if (remaining == 0) {
                combos.push_back(mask);
                return;
            }
            const int lastStart = static_cast<int>(cards.size()) - remaining;
            for (int idx = start; idx <= lastStart; ++idx) {
                mask.set(cards[idx]);
                rec(idx + 1, remaining - 1, mask);
                mask.reset(cards[idx]);
                if (combos.size() >= maxCombos) {
                    return;
                }
            }
        };
    rec(0, count, partial);
}

void appendCountMatches(const std::vector<int>& naturals, const std::vector<int>& wilds,
                        int count, int minNaturals, int suitGroup, int maxMatches,
                        std::vector<Match>& matches) {
    const int maxNaturals = std::min(static_cast<int>(naturals.size()), count);
    minNaturals = std::max(minNaturals, count - static_cast<int>(wilds.size()));
    for (int naturalCount = maxNaturals; naturalCount >= minNaturals; --naturalCount) {
        const int wildCount = count - naturalCount;
        std::vector<std::bitset<kMaxCards>> naturalCombos;
        chooseCards(naturals, naturalCount, maxMatches - matches.size(), naturalCombos);
        for (const auto& naturalMask : naturalCombos) {
            std::vector<std::bitset<kMaxCards>> wildCombos;
            chooseCards(wilds, wildCount, maxMatches - matches.size(), wildCombos);
            for (const auto& wildMask : wildCombos) {
                Match match;
                match.cards = naturalMask | wildMask;
                match.suitGroup = suitGroup;
                matches.push_back(match);
                if (static_cast<int>(matches.size()) >= maxMatches) {
                    return;
                }
            }
        }
    }
}

bool containsValue(const std::vector<int>& values, int value) {
    return std::find(values.begin(), values.end(), value) != values.end();
}

std::vector<int> filterRunCandidates(const std::vector<Card>& deck, const std::vector<int>& candidates,
                                     const std::string& mode, int fixedSuit, int startColor,
                                     int rankIndex, const std::vector<int>& usedRainbowSuits) {
    std::vector<int> out;
    for (int idx : candidates) {
        const Card& card = deck[idx];
        if (mode == "sameSuit" && card.suit != fixedSuit) {
            continue;
        }
        if (mode == "rainbow" && containsValue(usedRainbowSuits, card.suit)) {
            continue;
        }
        if (mode == "altColor") {
            const int requiredColor = 1 + ((startColor - 1 + rankIndex) % 2);
            if (cardColor(card) != requiredColor) {
                continue;
            }
        }
        out.push_back(idx);
    }
    return out;
}

void appendRunWindowMatches(const std::vector<Card>& deck, const std::vector<int>& naturals,
                            const std::vector<int>& wilds, const std::vector<int>& targetRanks,
                            const std::string& mode, int fixedSuit, int startColor,
                            int maxMatches, std::vector<Match>& matches) {
    std::bitset<kMaxCards> partial;
    std::vector<int> usedRainbowSuits;

    std::function<void(int, int, std::vector<int>&, std::bitset<kMaxCards>&)> rec =
        [&](int rankIdx, int naturalsFound, std::vector<int>& rainbowSuits,
            std::bitset<kMaxCards>& mask) {
            if (static_cast<int>(matches.size()) >= maxMatches) {
                return;
            }
            if (rankIdx == static_cast<int>(targetRanks.size())) {
                if (naturalsFound >= 2) {
                    matches.push_back(Match{mask, 0});
                }
                return;
            }

            std::vector<int> rankCandidates;
            for (int idx : naturals) {
                if (deck[idx].rank == targetRanks[rankIdx]) {
                    rankCandidates.push_back(idx);
                }
            }
            rankCandidates = filterRunCandidates(deck, rankCandidates, mode, fixedSuit, startColor,
                                                 rankIdx, rainbowSuits);

            for (int idx : rankCandidates) {
                if (mask.test(idx)) {
                    continue;
                }
                mask.set(idx);
                if (mode == "rainbow") rainbowSuits.push_back(deck[idx].suit);
                rec(rankIdx + 1, naturalsFound + 1, rainbowSuits, mask);
                if (mode == "rainbow") rainbowSuits.pop_back();
                mask.reset(idx);
                if (static_cast<int>(matches.size()) >= maxMatches) return;
            }

            for (int idx : wilds) {
                if (mask.test(idx)) {
                    continue;
                }
                mask.set(idx);
                if (mode == "rainbow") {
                    for (int suit = 1; suit <= 4; ++suit) {
                        if (containsValue(rainbowSuits, suit)) {
                            continue;
                        }
                        rainbowSuits.push_back(suit);
                        rec(rankIdx + 1, naturalsFound, rainbowSuits, mask);
                        rainbowSuits.pop_back();
                        if (static_cast<int>(matches.size()) >= maxMatches) break;
                    }
                } else {
                    rec(rankIdx + 1, naturalsFound, rainbowSuits, mask);
                }
                mask.reset(idx);
                if (static_cast<int>(matches.size()) >= maxMatches) return;
            }
        };

    rec(0, 0, usedRainbowSuits, partial);
}

void findRunMatches(const Requirement& req, const std::vector<Card>& deck, int handSize,
                    const std::string& mode, int maxMatches, std::vector<Match>& matches) {
    const bool includeWilds = req.allowWilds;
    std::vector<int> naturals = filteredIndices(deck, handSize, includeWilds,
        [](const Card& card) { return !card.wild; });
    std::vector<int> wilds = wildIndices(deck, handSize, req.allowWilds);
    const int maxStartRank = 13 - req.count + 1;
    for (int startRank = 1; startRank <= maxStartRank; ++startRank) {
        std::vector<int> targetRanks(req.count);
        std::iota(targetRanks.begin(), targetRanks.end(), startRank);
        if (mode == "sameSuit") {
            for (int suit = 1; suit <= 4; ++suit) {
                appendRunWindowMatches(deck, naturals, wilds, targetRanks, mode, suit, 0, maxMatches, matches);
                if (static_cast<int>(matches.size()) >= maxMatches) return;
            }
        } else if (mode == "altColor") {
            for (int startColor = 1; startColor <= 2; ++startColor) {
                appendRunWindowMatches(deck, naturals, wilds, targetRanks, mode, 0, startColor, maxMatches, matches);
                if (static_cast<int>(matches.size()) >= maxMatches) return;
            }
        } else {
            appendRunWindowMatches(deck, naturals, wilds, targetRanks, mode, 0, 0, maxMatches, matches);
            if (static_cast<int>(matches.size()) >= maxMatches) return;
        }
    }
}

void findRequirementMatches(const Requirement& req, const std::vector<Card>& deck, int handSize,
                            const std::vector<int>& usedSuitGroups, int maxMatches,
                            std::vector<Match>& matches) {
    matches.clear();
    switch (req.type) {
        case StickType::Run:
            findRunMatches(req, deck, handSize, "sameSuit", maxMatches, matches);
            break;
        case StickType::MixedSuitRun:
            findRunMatches(req, deck, handSize, "mixedSuit", maxMatches, matches);
            break;
        case StickType::RainbowRun:
            findRunMatches(req, deck, handSize, "rainbow", maxMatches, matches);
            break;
        case StickType::AltColorRun:
            findRunMatches(req, deck, handSize, "altColor", maxMatches, matches);
            break;
        case StickType::Set: {
            std::vector<int> wilds = wildIndices(deck, handSize, req.allowWilds);
            for (int rank = 1; rank <= 13; ++rank) {
                std::vector<int> naturals = filteredIndices(deck, handSize, req.allowWilds,
                    [&](const Card& card) { return !card.wild && card.rank == rank; });
                appendCountMatches(naturals, wilds, req.count, requiredNaturalCount(req.count), 0, maxMatches, matches);
                if (static_cast<int>(matches.size()) >= maxMatches) return;
            }
            break;
        }
        case StickType::ConsecutivePairs: {
            for (int startRank = 1; startRank <= 13 - req.count + 1; ++startRank) {
                std::vector<Match> partial{Match{}};
                for (int offset = 0; offset < req.count; ++offset) {
                    std::vector<Match> next;
                    const int rank = startRank + offset;
                    std::vector<int> naturals = filteredIndices(deck, handSize, false,
                        [&](const Card& card) { return !card.wild && card.rank == rank; });
                    std::vector<Match> pairMatches;
                    appendCountMatches(naturals, {}, 2, 2, 0, maxMatches, pairMatches);
                    for (const auto& p : partial) {
                        for (const auto& pair : pairMatches) {
                            if ((p.cards & pair.cards).any()) continue;
                            Match merged;
                            merged.cards = p.cards | pair.cards;
                            next.push_back(merged);
                            if (static_cast<int>(next.size()) >= maxMatches) break;
                        }
                        if (static_cast<int>(next.size()) >= maxMatches) break;
                    }
                    partial.swap(next);
                    if (partial.empty()) break;
                }
                matches.insert(matches.end(), partial.begin(), partial.end());
                if (static_cast<int>(matches.size()) >= maxMatches) {
                    matches.resize(maxMatches);
                    return;
                }
            }
            break;
        }
        case StickType::Rank: {
            std::vector<int> naturals = filteredIndices(deck, handSize, req.allowWilds,
                [&](const Card& card) { return !card.wild && card.rank == req.rank; });
            appendCountMatches(naturals, wildIndices(deck, handSize, req.allowWilds), req.count,
                               requiredNaturalCount(req.count), 0, maxMatches, matches);
            break;
        }
        case StickType::Parity: {
            std::vector<int> naturals = filteredIndices(deck, handSize, req.allowWilds,
                [&](const Card& card) { return !card.wild && (card.rank % 2) == req.parity; });
            appendCountMatches(naturals, wildIndices(deck, handSize, req.allowWilds), req.count,
                               requiredNaturalCount(req.count), 0, maxMatches, matches);
            break;
        }
        case StickType::Bounded: {
            std::vector<int> naturals = filteredIndices(deck, handSize, req.allowWilds,
                [&](const Card& card) { return !card.wild && card.rank >= req.lowerBound && card.rank <= req.upperBound; });
            appendCountMatches(naturals, wildIndices(deck, handSize, req.allowWilds), req.count,
                               requiredNaturalCount(req.count), 0, maxMatches, matches);
            break;
        }
        case StickType::SameSuit:
        case StickType::AnotherSuit: {
            std::vector<int> suits = req.values;
            if (req.type == StickType::AnotherSuit) {
                suits.erase(std::remove_if(suits.begin(), suits.end(),
                    [&](int suit) { return containsValue(usedSuitGroups, suit); }), suits.end());
            }
            for (int suit : suits) {
                std::vector<int> naturals = filteredIndices(deck, handSize, req.allowWilds,
                    [&](const Card& card) { return !card.wild && card.suit == suit; });
                appendCountMatches(naturals, wildIndices(deck, handSize, req.allowWilds), req.count,
                                   requiredNaturalCount(req.count), suit, maxMatches, matches);
                if (static_cast<int>(matches.size()) >= maxMatches) return;
            }
            break;
        }
        case StickType::SameColor:
            for (int color : req.values) {
                std::vector<int> naturals = filteredIndices(deck, handSize, req.allowWilds,
                    [&](const Card& card) { return !card.wild && cardColor(card) == color; });
                appendCountMatches(naturals, wildIndices(deck, handSize, req.allowWilds), req.count,
                                   requiredNaturalCount(req.count), 0, maxMatches, matches);
                if (static_cast<int>(matches.size()) >= maxMatches) return;
            }
            break;
        default:
            break;
    }
}

bool isSupported(const Requirement& req) {
    switch (req.type) {
        case StickType::Run:
        case StickType::Set:
        case StickType::RainbowRun:
        case StickType::MixedSuitRun:
        case StickType::AltColorRun:
        case StickType::Rank:
        case StickType::Parity:
        case StickType::Bounded:
        case StickType::SameSuit:
        case StickType::AnotherSuit:
        case StickType::SameColor:
        case StickType::ConsecutivePairs:
            return true;
        default:
            return false;
    }
}

std::string goalStatus(const Goal& goal) {
    std::vector<Requirement> reqs;
    for (const auto& req : goal.reqs) {
        if (req.type != StickType::Special) {
            reqs.push_back(req);
        }
    }
    if (reqs.empty()) {
        return "special";
    }
    for (const auto& req : reqs) {
        if (!isSupported(req)) {
            return "unsupported";
        }
    }
    return "ok";
}

bool canMeetRecursive(const std::vector<Requirement>& reqs, const std::vector<Card>& deck,
                      int handSize, const std::vector<int>& usedSuitGroups, int maxMatches) {
    if (reqs.empty()) {
        return true;
    }

    int bestIdx = 0;
    std::vector<Match> bestMatches;
    int bestCount = std::numeric_limits<int>::max();

    const bool preserveOrder = std::any_of(reqs.begin(), reqs.end(),
        [](const Requirement& req) { return req.type == StickType::AnotherSuit; });
    const int candidateEnd = preserveOrder ? 1 : static_cast<int>(reqs.size());

    for (int idx = 0; idx < candidateEnd; ++idx) {
        std::vector<Match> matches;
        findRequirementMatches(reqs[idx], deck, handSize, usedSuitGroups, maxMatches, matches);
        if (static_cast<int>(matches.size()) < bestCount) {
            bestIdx = idx;
            bestMatches.swap(matches);
            bestCount = static_cast<int>(bestMatches.size());
            if (bestCount == 0) {
                return false;
            }
        }
    }

    std::vector<Requirement> nextReqs = reqs;
    nextReqs.erase(nextReqs.begin() + bestIdx);
    for (const auto& match : bestMatches) {
        std::vector<int> nextSuitGroups = usedSuitGroups;
        if (match.suitGroup != 0) {
            nextSuitGroups.push_back(match.suitGroup);
        }

        std::vector<Card> reducedDeck = deck;
        for (int idx = 0; idx < handSize; ++idx) {
            if (match.cards.test(idx)) {
                reducedDeck[idx].id = -1;
            }
        }
        std::vector<Card> compactDeck;
        compactDeck.reserve(deck.size());
        for (int idx = 0; idx < handSize; ++idx) {
            if (!match.cards.test(idx)) {
                compactDeck.push_back(deck[idx]);
            }
        }
        for (size_t idx = handSize; idx < deck.size(); ++idx) {
            compactDeck.push_back(deck[idx]);
        }

        if (canMeetRecursive(nextReqs, compactDeck, handSize - static_cast<int>(match.cards.count()),
                             nextSuitGroups, maxMatches)) {
            return true;
        }
    }
    return false;
}

bool handAchievesGoal(const Goal& goal, const std::vector<Card>& deck, int handSize, int maxMatches) {
    std::vector<Requirement> reqs;
    int neededCards = 0;
    for (const auto& req : goal.reqs) {
        if (req.type == StickType::Special) {
            continue;
        }
        if (!isSupported(req)) {
            return false;
        }
        reqs.push_back(req);
        neededCards += requiredCardCount(req);
    }
    if (reqs.empty() || neededCards > handSize) {
        return false;
    }
    return canMeetRecursive(reqs, deck, handSize, {}, maxMatches);
}

double findMinimumHandSize(const Goal& goal, const std::vector<Card>& deck,
                           int initialHandSize, int maxMatches) {
    const int deckSize = static_cast<int>(deck.size());
    if (!handAchievesGoal(goal, deck, initialHandSize, maxMatches)) {
        if (!handAchievesGoal(goal, deck, deckSize, maxMatches)) {
            return mxGetNaN();
        }
    } else {
        return initialHandSize;
    }

    int low = initialHandSize + 1;
    int high = deckSize;
    while (low < high) {
        const int mid = (low + high) / 2;
        if (handAchievesGoal(goal, deck, mid, maxMatches)) {
            high = mid;
        } else {
            low = mid + 1;
        }
    }
    return static_cast<double>(low);
}

std::string mxToString(const mxArray* value) {
    if (mxIsChar(value)) {
        char* raw = mxArrayToString(value);
        if (!raw) {
            mexErrMsgIdAndTxt("run_stick_experiment_mex:InvalidString", "Could not read string option.");
        }
        std::string text(raw);
        mxFree(raw);
        return text;
    }
    mexErrMsgIdAndTxt("run_stick_experiment_mex:InvalidString", "Expected a string option name.");
    return "";
}

int scalarInt(const mxArray* value, const char* name) {
    if (!mxIsNumeric(value) || mxIsComplex(value) || mxGetNumberOfElements(value) != 1) {
        mexErrMsgIdAndTxt("run_stick_experiment_mex:InvalidScalar", "%s must be a numeric scalar.", name);
    }
    return static_cast<int>(mxGetScalar(value));
}

bool scalarBool(const mxArray* value, const char* name) {
    if (mxIsLogical(value) && mxGetNumberOfElements(value) == 1) {
        return mxIsLogicalScalarTrue(value);
    }
    if (mxIsNumeric(value) && mxGetNumberOfElements(value) == 1) {
        return mxGetScalar(value) != 0;
    }
    mexErrMsgIdAndTxt("run_stick_experiment_mex:InvalidBool", "%s must be a scalar logical.", name);
    return false;
}

Options parseOptions(int nrhs, const mxArray* prhs[]) {
    Options opts;
    int arg = 0;
    if (nrhs >= 1 && !mxIsChar(prhs[0])) {
        opts.M = scalarInt(prhs[0], "M");
        arg = 1;
    }
    for (; arg < nrhs; arg += 2) {
        if (arg + 1 >= nrhs) {
            mexErrMsgIdAndTxt("run_stick_experiment_mex:NameValue", "Name/value arguments must come in pairs.");
        }
        const std::string name = mxToString(prhs[arg]);
        const mxArray* value = prhs[arg + 1];
        if (name == "InitialHandSize") {
            opts.initialHandSize = scalarInt(value, name.c_str());
        } else if (name == "NumDecks") {
            opts.numDecks = scalarInt(value, name.c_str());
        } else if (name == "MaxMatches") {
            opts.maxMatches = scalarInt(value, name.c_str());
        } else if (name == "Verbose") {
            opts.verbose = scalarBool(value, name.c_str());
        } else if (name == "Seed") {
            opts.seed = static_cast<uint32_t>(scalarInt(value, name.c_str()));
        } else if (name == "GoalIndices") {
            const size_t n = mxGetNumberOfElements(value);
            const double* data = mxGetPr(value);
            opts.goalIndices.clear();
            for (size_t ii = 0; ii < n; ++ii) {
                opts.goalIndices.push_back(static_cast<int>(data[ii]));
            }
        } else {
            mexErrMsgIdAndTxt("run_stick_experiment_mex:UnknownOption", "Unknown option '%s'.", name.c_str());
        }
    }
    if (opts.M <= 0 || opts.initialHandSize <= 0 || opts.numDecks <= 0 || opts.maxMatches <= 0) {
        mexErrMsgIdAndTxt("run_stick_experiment_mex:InvalidOptions", "M and numeric options must be positive.");
    }
    return opts;
}

mxArray* makeCellStrings(const std::vector<std::string>& values) {
    mxArray* cell = mxCreateCellMatrix(values.size(), 1);
    for (size_t ii = 0; ii < values.size(); ++ii) {
        mxSetCell(cell, ii, mxCreateString(values[ii].c_str()));
    }
    return cell;
}

double omitNanMean(const std::vector<double>& values) {
    double sum = 0.0;
    int count = 0;
    for (double value : values) {
        if (!std::isnan(value)) {
            sum += value;
            ++count;
        }
    }
    return count == 0 ? mxGetNaN() : sum / count;
}

double omitNanMedian(std::vector<double> values) {
    values.erase(std::remove_if(values.begin(), values.end(),
        [](double value) { return std::isnan(value); }), values.end());
    if (values.empty()) {
        return mxGetNaN();
    }
    std::sort(values.begin(), values.end());
    const size_t mid = values.size() / 2;
    if (values.size() % 2 == 1) {
        return values[mid];
    }
    return 0.5 * (values[mid - 1] + values[mid]);
}

} // namespace

void mexFunction(int nlhs, mxArray* plhs[], int nrhs, const mxArray* prhs[]) {
    Options opts = parseOptions(nrhs, prhs);

    std::vector<std::string> goalTexts = allGoalTexts();
    if (!opts.goalIndices.empty()) {
        std::vector<std::string> selected;
        selected.reserve(opts.goalIndices.size());
        for (int idx : opts.goalIndices) {
            if (idx < 1 || idx > static_cast<int>(goalTexts.size())) {
                mexErrMsgIdAndTxt("run_stick_experiment_mex:GoalIndices", "GoalIndices must be valid 1-based goal indices.");
            }
            selected.push_back(goalTexts[idx - 1]);
        }
        goalTexts.swap(selected);
    }

    std::vector<Goal> goals;
    goals.reserve(goalTexts.size());
    std::vector<std::string> statuses;
    statuses.reserve(goalTexts.size());
    std::vector<bool> active;
    active.reserve(goalTexts.size());
    for (const auto& text : goalTexts) {
        goals.push_back(parseGoal(text));
        statuses.push_back(goalStatus(goals.back()));
        active.push_back(statuses.back() == "ok");
    }

    const mwSize M = static_cast<mwSize>(opts.M);
    const mwSize N = static_cast<mwSize>(goals.size());
    mxArray* minCardsArray = mxCreateDoubleMatrix(M, N, mxREAL);
    double* minCards = mxGetPr(minCardsArray);
    std::fill(minCards, minCards + M * N, mxGetNaN());

    std::mt19937 rng(opts.seed);
    for (int runIdx = 0; runIdx < opts.M; ++runIdx) {
        std::vector<Card> deck = createDeck(opts.numDecks);
        if (deck.size() > kMaxCards) {
            mexErrMsgIdAndTxt("run_stick_experiment_mex:DeckTooLarge", "The C++ MEX supports up to 256 cards.");
        }
        std::shuffle(deck.begin(), deck.end(), rng);
        const int initialHandSize = std::min(opts.initialHandSize, static_cast<int>(deck.size()));

        for (size_t goalIdx = 0; goalIdx < goals.size(); ++goalIdx) {
            if (!active[goalIdx]) {
                continue;
            }
            if (opts.verbose) {
                mexPrintf("Run %d of %d, goal %d of %d\n",
                          runIdx + 1, opts.M, static_cast<int>(goalIdx + 1), static_cast<int>(goals.size()));
                mexEvalString("drawnow;");
            }
            minCards[runIdx + goalIdx * opts.M] =
                findMinimumHandSize(goals[goalIdx], deck, initialHandSize, opts.maxMatches);
        }
        if (opts.verbose) {
            mexPrintf("Completed run %d of %d\n", runIdx + 1, opts.M);
            mexEvalString("drawnow;");
        }
    }

    const char* resultFields[] = {
        "goals", "status", "minCards", "summary", "initialHandSize",
        "numDecks", "maxMatches", "seed"
    };
    mxArray* result = mxCreateStructMatrix(1, 1, 8, resultFields);
    mxSetField(result, 0, "goals", makeCellStrings(goalTexts));
    mxSetField(result, 0, "status", makeCellStrings(statuses));
    mxSetField(result, 0, "minCards", minCardsArray);
    mxSetField(result, 0, "initialHandSize", mxCreateDoubleScalar(opts.initialHandSize));
    mxSetField(result, 0, "numDecks", mxCreateDoubleScalar(opts.numDecks));
    mxSetField(result, 0, "maxMatches", mxCreateDoubleScalar(opts.maxMatches));
    mxSetField(result, 0, "seed", mxCreateDoubleScalar(opts.seed));

    const char* summaryFields[] = {
        "Goal", "Status", "MeanCards", "MedianCards", "MinCards", "MaxCards", "RunsAchieved"
    };
    mxArray* summary = mxCreateStructMatrix(1, 1, 7, summaryFields);
    mxSetField(summary, 0, "Goal", makeCellStrings(goalTexts));
    mxSetField(summary, 0, "Status", makeCellStrings(statuses));

    mxArray* meanArray = mxCreateDoubleMatrix(N, 1, mxREAL);
    mxArray* medianArray = mxCreateDoubleMatrix(N, 1, mxREAL);
    mxArray* minArray = mxCreateDoubleMatrix(N, 1, mxREAL);
    mxArray* maxArray = mxCreateDoubleMatrix(N, 1, mxREAL);
    mxArray* achievedArray = mxCreateDoubleMatrix(N, 1, mxREAL);
    double* meanData = mxGetPr(meanArray);
    double* medianData = mxGetPr(medianArray);
    double* minData = mxGetPr(minArray);
    double* maxData = mxGetPr(maxArray);
    double* achievedData = mxGetPr(achievedArray);

    for (mwSize goalIdx = 0; goalIdx < N; ++goalIdx) {
        std::vector<double> values;
        values.reserve(M);
        for (mwSize runIdx = 0; runIdx < M; ++runIdx) {
            values.push_back(minCards[runIdx + goalIdx * M]);
        }
        meanData[goalIdx] = omitNanMean(values);
        medianData[goalIdx] = omitNanMedian(values);
        double minValue = std::numeric_limits<double>::infinity();
        double maxValue = -std::numeric_limits<double>::infinity();
        int achieved = 0;
        for (double value : values) {
            if (!std::isnan(value)) {
                minValue = std::min(minValue, value);
                maxValue = std::max(maxValue, value);
                ++achieved;
            }
        }
        minData[goalIdx] = achieved == 0 ? mxGetNaN() : minValue;
        maxData[goalIdx] = achieved == 0 ? mxGetNaN() : maxValue;
        achievedData[goalIdx] = achieved;
    }

    mxSetField(summary, 0, "MeanCards", meanArray);
    mxSetField(summary, 0, "MedianCards", medianArray);
    mxSetField(summary, 0, "MinCards", minArray);
    mxSetField(summary, 0, "MaxCards", maxArray);
    mxSetField(summary, 0, "RunsAchieved", achievedArray);
    mxSetField(result, 0, "summary", summary);

    plhs[0] = result;
}
