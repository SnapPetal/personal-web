package biz.thonbecker.personal.foosball.platform.web.model;

import biz.thonbecker.personal.foosball.domain.BracketType;
import biz.thonbecker.personal.foosball.domain.MatchStatus;
import java.time.Instant;
import org.jspecify.annotations.Nullable;

public record TournamentMatchResponse(
        Long id,
        Long tournamentId,
        String tournamentName,
        Integer roundNumber,
        Integer matchNumber,
        BracketType bracketType,
        @Nullable String team1DisplayName,
        @Nullable String team2DisplayName,
        @Nullable String winnerDisplayName,
        @Nullable Long gameId,
        MatchStatus status,
        @Nullable Instant scheduledTime,
        @Nullable Instant completedAt,
        String displayName,
        String matchDescription,
        boolean isReady,
        boolean isCompleted,
        boolean hasBye,
        @Nullable String byeWinnerName) {}
