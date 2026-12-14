package biz.thonbecker.personal.foosball.platform.web.model;

import biz.thonbecker.personal.foosball.domain.RankTier;

/** REST response representation of a player's aggregated statistics. */
public record PlayerStatsResponse(
        Long id,
        String name,
        Integer rating,
        Integer peakRating,
        Integer currentStreak,
        Integer bestStreak,
        Integer gamesPlayed,
        Long totalGames,
        Long wins,
        Long losses,
        Double winPercentage,
        String formattedWinPercentage,
        RankTier rankTier) {}
