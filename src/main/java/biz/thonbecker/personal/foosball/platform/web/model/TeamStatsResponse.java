package biz.thonbecker.personal.foosball.platform.web.model;

/** REST response representation of a team's aggregated statistics. */
public record TeamStatsResponse(
        Long player1Id,
        String player1Name,
        Long player2Id,
        String player2Name,
        String teamName,
        Long gamesPlayedTogether,
        Long wins,
        Long losses,
        Double winPercentage,
        Double averageTeamScore,
        String formattedWinPercentage,
        String performanceRating) {}
