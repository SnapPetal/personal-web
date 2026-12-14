package biz.thonbecker.personal.foosball.domain;

import java.time.Instant;
import org.jspecify.annotations.Nullable;

/** Immutable projection of a match within a tournament bracket. */
public record BracketMatch(
        Long matchId,
        Integer roundNumber,
        Integer matchNumber,
        BracketType bracketType,
        @Nullable String team1DisplayName,
        @Nullable String team2DisplayName,
        @Nullable String winnerDisplayName,
        MatchStatus status,
        @Nullable Instant scheduledTime,
        @Nullable Instant completedAt,
        @Nullable Long nextMatchId,
        @Nullable Long consolationMatchId) {}
