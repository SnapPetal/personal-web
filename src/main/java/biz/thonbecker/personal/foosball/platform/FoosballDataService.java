package biz.thonbecker.personal.foosball.platform;

import biz.thonbecker.personal.foosball.platform.persistence.Game;
import biz.thonbecker.personal.foosball.platform.persistence.GameRepository;
import biz.thonbecker.personal.foosball.platform.persistence.GameWithPlayers;
import biz.thonbecker.personal.foosball.platform.persistence.Player;
import biz.thonbecker.personal.foosball.platform.persistence.PlayerRepository;
import biz.thonbecker.personal.foosball.platform.persistence.PlayerStats;
import biz.thonbecker.personal.foosball.platform.persistence.PlayerStatsRepository;
import biz.thonbecker.personal.foosball.platform.persistence.TeamStats;
import biz.thonbecker.personal.foosball.platform.persistence.TeamStatsRepository;
import biz.thonbecker.personal.foosball.platform.persistence.Tenant;
import biz.thonbecker.personal.foosball.platform.persistence.TenantRepository;
import biz.thonbecker.personal.foosball.platform.tenant.TenantContext;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional
@Slf4j
public class FoosballDataService {

    private final PlayerRepository playerRepository;
    private final GameRepository gameRepository;
    private final PlayerStatsRepository playerStatsRepository;
    private final TeamStatsRepository teamStatsRepository;
    private final TenantRepository tenantRepository;
    private final RatingService ratingService;

    @Autowired
    public FoosballDataService(
            final PlayerRepository playerRepository,
            final GameRepository gameRepository,
            final PlayerStatsRepository playerStatsRepository,
            final TeamStatsRepository teamStatsRepository,
            final TenantRepository tenantRepository,
            final RatingService ratingService) {
        this.playerRepository = playerRepository;
        this.gameRepository = gameRepository;
        this.playerStatsRepository = playerStatsRepository;
        this.teamStatsRepository = teamStatsRepository;
        this.tenantRepository = tenantRepository;
        this.ratingService = ratingService;
    }

    public List<Tenant> getAllTenants() {
        return tenantRepository.findAll();
    }

    // Player management
    public Player createPlayer(String name) {
        final var player = new Player(name);
        return playerRepository.save(player);
    }

    public Optional<Player> findPlayerByName(String name) {
        return playerRepository.findByTenantIdAndName(TenantContext.requireTenantId(), name);
    }

    public Optional<Player> findPlayerById(Long id) {
        return playerRepository.findByTenantIdAndId(TenantContext.requireTenantId(), id);
    }

    public List<Player> getAllPlayers() {
        return playerRepository.findAllByTenantIdOrderByNameAsc(TenantContext.requireTenantId());
    }

    // Game management
    public Game recordGame(
            Player whiteTeamPlayer1,
            Player whiteTeamPlayer2,
            Player blackTeamPlayer1,
            Player blackTeamPlayer2,
            Game.TeamColor winner) {
        final var game = new Game(whiteTeamPlayer1, whiteTeamPlayer2, blackTeamPlayer1, blackTeamPlayer2);
        game.setWinner(winner);
        final var savedGame = gameRepository.save(game);

        // Update player ratings based on a game result
        ratingService.updateRatingsAfterGame(savedGame);
        log.info("Updated ratings for game {}", savedGame.getId());

        return savedGame;
    }

    public List<Game> getAllGames() {
        final var games = new ArrayList<Game>();
        gameRepository.findAllByTenantId(TenantContext.requireTenantId()).forEach(games::add);
        return games;
    }

    public Optional<Game> getGameById(Long id) {
        return gameRepository.findByTenantIdAndId(TenantContext.requireTenantId(), id);
    }

    public List<GameWithPlayers> getRecentGames() {
        return gameRepository.findRecentGames(TenantContext.requireTenantId());
    }

    public List<GameWithPlayers> getLastGame() {
        final var result = gameRepository.findLastGame(TenantContext.requireTenantId());
        if (!result.isEmpty()) {
            final var game = result.getFirst();
            log.info(
                    "Repository returned GameWithPlayers: id={}, wp1={}, wp2={}, bp1={}, bp2={}",
                    game.getId(),
                    game.getWhiteTeamPlayer1Name(),
                    game.getWhiteTeamPlayer2Name(),
                    game.getBlackTeamPlayer1Name(),
                    game.getBlackTeamPlayer2Name());
        }
        return result;
    }

    // Player statistics
    public List<PlayerStats> getTopPlayersByWinPercentage(int minGames) {
        return playerStatsRepository.findTopPlayersByWinPercentage(TenantContext.requireTenantId(), minGames);
    }

    public List<PlayerStats> getTopPlayersByTotalGames(int minGames) {
        return playerStatsRepository.findTopPlayersByTotalGames(TenantContext.requireTenantId(), minGames);
    }

    public List<PlayerStats> getTopPlayersByWins(int minGames) {
        return playerStatsRepository.findTopPlayersByWins(TenantContext.requireTenantId(), minGames);
    }

    public List<PlayerStats> getAllPlayerStatsOrderedByWinPercentage() {
        return playerStatsRepository.findAllPlayerStatsOrderedByWinPercentage(TenantContext.requireTenantId());
    }

    /**
     * Get leaderboard (top 10 players by rating)
     */
    public List<Player> getLeaderboard() {
        return playerRepository.findTop10ByTenantIdOrderByRatingDesc(TenantContext.requireTenantId());
    }

    // Team performance statistics
    public List<TeamStats> getTopTeamsByWinPercentage(int minGames) {
        return teamStatsRepository.findTopTeamsByWinPercentage(TenantContext.requireTenantId(), minGames);
    }

    public List<TeamStats> getTopTeamsByAverageScore(int minGames) {
        return teamStatsRepository.findTopTeamsByAverageScore(TenantContext.requireTenantId(), minGames);
    }

    public List<TeamStats> getAllTeamStatsOrderedByWinPercentage() {
        return teamStatsRepository.findAllTeamStatsOrderedByWinPercentage(TenantContext.requireTenantId());
    }

    // Overall statistics
    public Long getTotalGames() {
        return gameRepository.countByTenantId(TenantContext.requireTenantId());
    }

    public Long getTotalPlayers() {
        return playerRepository.countByTenantId(TenantContext.requireTenantId());
    }

    public Long getGamesWithWinner() {
        return gameRepository.countGamesWithWinner(TenantContext.requireTenantId());
    }

    public Double getAverageTotalScore() {
        return gameRepository.getAverageTotalScore();
    }

    public Integer getHighestTotalScore() {
        return gameRepository.getHighestTotalScore();
    }

    public Integer getLowestTotalScore() {
        return gameRepository.getLowestTotalScore();
    }
}
