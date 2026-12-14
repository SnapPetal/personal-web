package biz.thonbecker.personal.foosball.platform.web.model;

import java.time.Instant;
import org.jspecify.annotations.Nullable;

/** REST response representation of a Foosball player. */
public record FoosballPlayerResponse(
        Long id,
        String name,
        Integer rating,
        Integer peakRating,
        Integer gamesPlayed,
        Integer currentStreak,
        Integer bestStreak,
        @Nullable Instant createdAt) {}
