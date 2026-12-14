package biz.thonbecker.personal.foosball.platform.web;

import biz.thonbecker.personal.foosball.platform.FoosballService;
import biz.thonbecker.personal.foosball.platform.web.model.CreatePlayerRequest;
import biz.thonbecker.personal.foosball.platform.web.model.FoosballGameResponse;
import biz.thonbecker.personal.foosball.platform.web.model.FoosballPlayerResponse;
import biz.thonbecker.personal.foosball.platform.web.model.GameRequest;
import biz.thonbecker.personal.foosball.platform.web.model.PlayerStatsResponse;
import biz.thonbecker.personal.foosball.platform.web.model.TeamStatsResponse;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/foosball/{tenantSlug}")
public class FoosballRestController {

    private final FoosballService foosballService;

    @Autowired
    public FoosballRestController(final FoosballService foosballService) {
        this.foosballService = foosballService;
    }

    @PostMapping("/players")
    public ResponseEntity<FoosballPlayerResponse> createPlayer(@RequestBody final CreatePlayerRequest request) {
        return ResponseEntity.ok(foosballService.createPlayerResponse(request.name()));
    }

    @GetMapping("/players")
    public ResponseEntity<List<FoosballPlayerResponse>> getAllPlayers() {
        return ResponseEntity.ok(foosballService.getAllPlayerResponses());
    }

    @GetMapping("/players/{id}")
    public ResponseEntity<FoosballPlayerResponse> getPlayerById(@PathVariable final Long id) {
        return foosballService
                .findPlayerResponseById(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @GetMapping("/players/search")
    public ResponseEntity<List<FoosballPlayerResponse>> searchPlayers(@RequestParam final String name) {
        return ResponseEntity.ok(foosballService.searchPlayerResponses(name));
    }

    @PostMapping("/games")
    public ResponseEntity<FoosballGameResponse> recordGame(@RequestBody final GameRequest request) {
        return foosballService
                .recordGameResponse(request)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.badRequest().build());
    }

    @GetMapping("/games")
    public ResponseEntity<List<FoosballGameResponse>> getAllGames() {
        return ResponseEntity.ok(foosballService.getAllGameResponses());
    }

    @GetMapping("/games/{id}")
    public ResponseEntity<FoosballGameResponse> getGameById(@PathVariable final Long id) {
        return foosballService
                .getGameResponseById(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @GetMapping("/games/recent")
    public ResponseEntity<List<FoosballGameResponse>> getRecentGames() {
        return ResponseEntity.ok(foosballService.getRecentGameResponses());
    }

    @GetMapping("/stats/players/top-win-percentage")
    public ResponseEntity<List<PlayerStatsResponse>> getTopPlayersByWinPercentage(
            @RequestParam(defaultValue = "5") final int minGames) {
        return ResponseEntity.ok(foosballService.getTopPlayerStatsByWinPercentage(minGames));
    }

    @GetMapping("/stats/players/top-total-games")
    public ResponseEntity<List<PlayerStatsResponse>> getTopPlayersByTotalGames(
            @RequestParam(defaultValue = "5") final int minGames) {
        return ResponseEntity.ok(foosballService.getTopPlayerStatsByTotalGames(minGames));
    }

    @GetMapping("/stats/players/top-wins")
    public ResponseEntity<List<PlayerStatsResponse>> getTopPlayersByWins(
            @RequestParam(defaultValue = "5") final int minGames) {
        return ResponseEntity.ok(foosballService.getTopPlayerStatsByWins(minGames));
    }

    @GetMapping("/stats/players/all")
    public ResponseEntity<List<PlayerStatsResponse>> getAllPlayerStats() {
        return ResponseEntity.ok(foosballService.getAllPlayerStatsResponses());
    }

    @GetMapping("/players/leaderboard")
    public ResponseEntity<List<FoosballPlayerResponse>> getLeaderboard() {
        return ResponseEntity.ok(foosballService.getLeaderboardResponses());
    }

    @GetMapping("/stats/teams/top-win-percentage")
    public ResponseEntity<List<TeamStatsResponse>> getTopTeamsByWinPercentage(
            @RequestParam(defaultValue = "5") final int minGames) {
        return ResponseEntity.ok(foosballService.getTopTeamStatsByWinPercentage(minGames));
    }

    @GetMapping("/stats/teams/top-average-score")
    public ResponseEntity<List<TeamStatsResponse>> getTopTeamsByAverageScore(
            @RequestParam(defaultValue = "5") final int minGames) {
        return ResponseEntity.ok(foosballService.getTopTeamStatsByAverageScore(minGames));
    }

    @GetMapping("/stats/teams/all")
    public ResponseEntity<List<TeamStatsResponse>> getAllTeamStats() {
        return ResponseEntity.ok(foosballService.getAllTeamStatsResponses());
    }

    @GetMapping("/stats/overview")
    public ResponseEntity<Map<String, Object>> getGameStatsOverview() {
        return ResponseEntity.ok(foosballService.getGameStatsOverview());
    }
}
