package biz.thonbecker.personal.foosball.platform.web.model;

import java.time.Instant;
import org.jspecify.annotations.Nullable;

/** REST response representation of a recorded Foosball game. */
public record FoosballGameResponse(
        Long id,
        String winner,
        @Nullable Instant playedAt,
        String whiteTeamPlayer1Name,
        String whiteTeamPlayer2Name,
        String blackTeamPlayer1Name,
        String blackTeamPlayer2Name) {}
