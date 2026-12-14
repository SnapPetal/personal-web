package biz.thonbecker.personal.foosball.domain;

import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/** Configurable tournament settings. */
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class TournamentSettings {
    private Integer pointsForWin = 3;
    private Integer pointsForDraw = 1;
    private Integer pointsForLoss = 0;
    private Integer swissRounds = 5;
    private Boolean allowDraws = true;
    private Integer matchDuration = 30;
    private Boolean autoAdvancement = true;
    private Integer breakBetweenRounds = 10;
}
