package biz.thonbecker.personal.foosball.platform.persistence;

import biz.thonbecker.personal.foosball.domain.BracketType;
import biz.thonbecker.personal.foosball.domain.MatchStatus;
import java.time.Instant;

/**
 * Projection for tournament bracket information
 */
public interface BracketView {
    Long getMatchId();

    Integer getRoundNumber();

    Integer getMatchNumber();

    BracketType getBracketType();

    String getTeam1DisplayName();

    String getTeam2DisplayName();

    String getWinnerDisplayName();

    MatchStatus getStatus();

    Instant getScheduledTime();

    Instant getCompletedAt();

    Long getNextMatchId();

    Long getConsolationMatchId();
}
