package biz.thonbecker.personal.foosball.platform;

import biz.thonbecker.personal.foosball.domain.Game;
import biz.thonbecker.personal.foosball.domain.Player;
import biz.thonbecker.personal.foosball.domain.PlayerStats;
import biz.thonbecker.personal.foosball.domain.Team;
import biz.thonbecker.personal.foosball.domain.TeamStats;
import biz.thonbecker.personal.foosball.domain.Tenant;
import biz.thonbecker.personal.foosball.platform.persistence.GameWithPlayers;
import biz.thonbecker.personal.foosball.platform.web.model.FoosballGameResponse;
import biz.thonbecker.personal.foosball.platform.web.model.FoosballPlayerResponse;
import biz.thonbecker.personal.foosball.platform.web.model.GameRequest;
import biz.thonbecker.personal.foosball.platform.web.model.PlayerStatsResponse;
import biz.thonbecker.personal.foosball.platform.web.model.TeamStatsResponse;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Foosball service providing game recording, player management, and statistics.
 */
@Service
@Slf4j
@RequiredArgsConstructor
public class FoosballService {

    private final FoosballDataService foosballDataService;
    private final ApplicationEventPublisher eventPublisher;

    public List<Player> getAllPlayers() {
        log.debug("Retrieving all players");
        return foosballDataService.getAllPlayers().stream()
                .map(this::toPlayerDomain)
                .collect(Collectors.toList());
    }

    public java.util.Optional<Player> findPlayerById(Long id) {
        return foosballDataService.findPlayerById(id).map(this::toPlayerDomain);
    }

    public java.util.Optional<Player> findPlayerByName(String name) {
        return foosballDataService.findPlayerByName(name).map(this::toPlayerDomain);
    }

    @Transactional
    public void createPlayer(Player player) {
        if (player == null) {
            throw new IllegalArgumentException("Player cannot be null");
        }
        if (player.getName() == null || player.getName().trim().isEmpty()) {
            throw new IllegalArgumentException("Player name cannot be null or empty");
        }

        log.info("Creating player: {}", player.getName());
        final var createdPlayer = foosballDataService.createPlayer(player.getName());

        // Publish event
        eventPublisher.publishEvent(new biz.thonbecker.personal.foosball.api.PlayerCreatedEvent(
                createdPlayer.getId().toString(), createdPlayer.getName(), Instant.now()));
    }

    public List<TeamStats> getTeamStats() {
        log.debug("Retrieving team statistics");
        return foosballDataService.getAllTeamStatsOrderedByWinPercentage().stream()
                .map(this::toTeamStatsDomain)
                .collect(Collectors.toList());
    }

    @Transactional
    public Game createGame(Game game) {
        if (game == null) {
            throw new IllegalArgumentException("Game cannot be null");
        }
        if (game.getWhiteTeam() == null || game.getBlackTeam() == null) {
            throw new IllegalArgumentException("Both teams must be specified");
        }
        if (game.getResult() == null) {
            throw new IllegalArgumentException("Game result must be specified - draws are not allowed");
        }

        log.info(
                "Creating game: {} vs {}",
                game.getWhiteTeam().getPlayer1() + "&" + game.getWhiteTeam().getPlayer2(),
                game.getBlackTeam().getPlayer1() + "&" + game.getBlackTeam().getPlayer2());

        // Look up or create players
        final var whitePlayer1 = foosballDataService
                .findPlayerByName(game.getWhiteTeam().getPlayer1())
                .orElseGet(() ->
                        foosballDataService.createPlayer(game.getWhiteTeam().getPlayer1()));
        final var whitePlayer2 = foosballDataService
                .findPlayerByName(game.getWhiteTeam().getPlayer2())
                .orElseGet(() ->
                        foosballDataService.createPlayer(game.getWhiteTeam().getPlayer2()));
        final var blackPlayer1 = foosballDataService
                .findPlayerByName(game.getBlackTeam().getPlayer1())
                .orElseGet(() ->
                        foosballDataService.createPlayer(game.getBlackTeam().getPlayer1()));
        final var blackPlayer2 = foosballDataService
                .findPlayerByName(game.getBlackTeam().getPlayer2())
                .orElseGet(() ->
                        foosballDataService.createPlayer(game.getBlackTeam().getPlayer2()));

        // Convert GameResult to TeamColor
        final var winner = switch (game.getResult()) {
            case WHITE_TEAM_WIN -> biz.thonbecker.personal.foosball.platform.persistence.Game.TeamColor.WHITE;
            case BLACK_TEAM_WIN -> biz.thonbecker.personal.foosball.platform.persistence.Game.TeamColor.BLACK;
        };

        final var createdGame =
                foosballDataService.recordGame(whitePlayer1, whitePlayer2, blackPlayer1, blackPlayer2, winner);

        final var gameDomain = toGameDomainFromEntity(createdGame, game.getWhiteTeam(), game.getBlackTeam());

        // Publish event
        String winnerTeamName = determineWinnerTeamName(gameDomain);
        eventPublisher.publishEvent(new biz.thonbecker.personal.foosball.api.GameRecordedEvent(
                gameDomain.getId(),
                gameDomain.getWhiteTeam().getPlayer1() + " & "
                        + gameDomain.getWhiteTeam().getPlayer2(),
                0, // Scores not tracked anymore
                gameDomain.getBlackTeam().getPlayer1() + " & "
                        + gameDomain.getBlackTeam().getPlayer2(),
                0, // Scores not tracked anymore
                gameDomain.getResult().name(),
                winnerTeamName,
                Instant.now()));

        return gameDomain;
    }

    private String determineWinnerTeamName(Game game) {
        return switch (game.getResult()) {
            case WHITE_TEAM_WIN ->
                game.getWhiteTeam().getPlayer1() + " & " + game.getWhiteTeam().getPlayer2();
            case BLACK_TEAM_WIN ->
                game.getBlackTeam().getPlayer1() + " & " + game.getBlackTeam().getPlayer2();
        };
    }

    public List<PlayerStats> getPlayerStats() {
        log.debug("Retrieving player statistics");
        // Use win percentage ordering (ELO ratings are tracked separately via Player.rating)
        // Filter to only include players with at least 5 games
        return foosballDataService.getAllPlayerStatsOrderedByWinPercentage().stream()
                .map(this::toPlayerStatsDomain)
                .filter(stats -> stats.getTotalGames() >= 5)
                .collect(Collectors.toList());
    }

    public List<Game> getRecentGames() {
        log.debug("Retrieving recent games");
        return foosballDataService.getRecentGames().stream()
                .map(this::toGameDomain)
                .collect(Collectors.toList());
    }

    public Game getLastGame() {
        log.debug("Retrieving last game");
        final var lastGames = foosballDataService.getLastGame();
        if (!lastGames.isEmpty()) {
            final var gameWithPlayers = lastGames.getFirst();
            log.info(
                    "GameWithPlayers raw data - WP1: {}, WP2: {}, BP1: {}, BP2: {}",
                    gameWithPlayers.getWhiteTeamPlayer1Name(),
                    gameWithPlayers.getWhiteTeamPlayer2Name(),
                    gameWithPlayers.getBlackTeamPlayer1Name(),
                    gameWithPlayers.getBlackTeamPlayer2Name());
            return toGameDomain(gameWithPlayers);
        }
        return null;
    }

    public boolean isServiceAvailable() {
        return true; // Local service is always available
    }

    public List<Tenant> getAllTenants() {
        return foosballDataService.getAllTenants().stream()
                .map(tenant -> new Tenant(tenant.getId(), tenant.getName(), tenant.getSlug()))
                .toList();
    }

    @Transactional
    public FoosballPlayerResponse createPlayerResponse(final String name) {
        final var created = foosballDataService.createPlayer(name);
        eventPublisher.publishEvent(new biz.thonbecker.personal.foosball.api.PlayerCreatedEvent(
                created.getId().toString(), created.getName(), Instant.now()));
        return toPlayerResponse(created);
    }

    public List<FoosballPlayerResponse> getAllPlayerResponses() {
        return foosballDataService.getAllPlayers().stream()
                .map(this::toPlayerResponse)
                .toList();
    }

    public Optional<FoosballPlayerResponse> findPlayerResponseById(final Long id) {
        return foosballDataService.findPlayerById(id).map(this::toPlayerResponse);
    }

    public List<FoosballPlayerResponse> searchPlayerResponses(final String name) {
        final var query = name.toLowerCase();
        return foosballDataService.getAllPlayers().stream()
                .filter(player -> player.getName().toLowerCase().contains(query))
                .map(this::toPlayerResponse)
                .toList();
    }

    public List<FoosballPlayerResponse> getLeaderboardResponses() {
        return foosballDataService.getLeaderboard().stream()
                .map(this::toPlayerResponse)
                .toList();
    }

    @Transactional
    public Optional<FoosballGameResponse> recordGameResponse(final GameRequest request) {
        final var whiteTeamPlayer1 =
                foosballDataService.findPlayerById(request.whiteTeamPlayer1Id()).orElse(null);
        final var whiteTeamPlayer2 =
                foosballDataService.findPlayerById(request.whiteTeamPlayer2Id()).orElse(null);
        final var blackTeamPlayer1 =
                foosballDataService.findPlayerById(request.blackTeamPlayer1Id()).orElse(null);
        final var blackTeamPlayer2 =
                foosballDataService.findPlayerById(request.blackTeamPlayer2Id()).orElse(null);

        if (Objects.isNull(whiteTeamPlayer1)
                || Objects.isNull(whiteTeamPlayer2)
                || Objects.isNull(blackTeamPlayer1)
                || Objects.isNull(blackTeamPlayer2)) {
            return Optional.empty();
        }

        final biz.thonbecker.personal.foosball.platform.persistence.Game.TeamColor winner;
        if (request.whiteTeamScore() > request.blackTeamScore()) {
            winner = biz.thonbecker.personal.foosball.platform.persistence.Game.TeamColor.WHITE;
        } else if (request.blackTeamScore() > request.whiteTeamScore()) {
            winner = biz.thonbecker.personal.foosball.platform.persistence.Game.TeamColor.BLACK;
        } else {
            winner = null;
        }

        final var recorded = foosballDataService.recordGame(
                whiteTeamPlayer1, whiteTeamPlayer2, blackTeamPlayer1, blackTeamPlayer2, winner);
        final var whiteTeam = new Team(whiteTeamPlayer1.getName(), whiteTeamPlayer2.getName());
        final var blackTeam = new Team(blackTeamPlayer1.getName(), blackTeamPlayer2.getName());
        final var gameDomain = toGameDomainFromEntity(recorded, whiteTeam, blackTeam);
        eventPublisher.publishEvent(new biz.thonbecker.personal.foosball.api.GameRecordedEvent(
                gameDomain.getId(),
                whiteTeam.getPlayer1() + " & " + whiteTeam.getPlayer2(),
                request.whiteTeamScore(),
                blackTeam.getPlayer1() + " & " + blackTeam.getPlayer2(),
                request.blackTeamScore(),
                gameDomain.getResult().name(),
                determineWinnerTeamName(gameDomain),
                Instant.now()));
        return Optional.of(toGameResponse(recorded));
    }

    @Transactional(readOnly = true)
    public List<FoosballGameResponse> getAllGameResponses() {
        return foosballDataService.getAllGames().stream()
                .map(this::toGameResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public Optional<FoosballGameResponse> getGameResponseById(final Long id) {
        return foosballDataService.getGameById(id).map(this::toGameResponse);
    }

    public List<FoosballGameResponse> getRecentGameResponses() {
        return foosballDataService.getRecentGames().stream()
                .map(this::toGameResponse)
                .toList();
    }

    public List<PlayerStatsResponse> getTopPlayerStatsByWinPercentage(final int minGames) {
        return foosballDataService.getTopPlayersByWinPercentage(minGames).stream()
                .map(this::toPlayerStatsResponse)
                .toList();
    }

    public List<PlayerStatsResponse> getTopPlayerStatsByTotalGames(final int minGames) {
        return foosballDataService.getTopPlayersByTotalGames(minGames).stream()
                .map(this::toPlayerStatsResponse)
                .toList();
    }

    public List<PlayerStatsResponse> getTopPlayerStatsByWins(final int minGames) {
        return foosballDataService.getTopPlayersByWins(minGames).stream()
                .map(this::toPlayerStatsResponse)
                .toList();
    }

    public List<PlayerStatsResponse> getAllPlayerStatsResponses() {
        return foosballDataService.getAllPlayerStatsOrderedByWinPercentage().stream()
                .map(this::toPlayerStatsResponse)
                .toList();
    }

    public List<TeamStatsResponse> getTopTeamStatsByWinPercentage(final int minGames) {
        return foosballDataService.getTopTeamsByWinPercentage(minGames).stream()
                .map(this::toTeamStatsResponse)
                .toList();
    }

    public List<TeamStatsResponse> getTopTeamStatsByAverageScore(final int minGames) {
        return foosballDataService.getTopTeamsByAverageScore(minGames).stream()
                .map(this::toTeamStatsResponse)
                .toList();
    }

    public List<TeamStatsResponse> getAllTeamStatsResponses() {
        return foosballDataService.getAllTeamStatsOrderedByWinPercentage().stream()
                .map(this::toTeamStatsResponse)
                .toList();
    }

    public Map<String, Object> getGameStatsOverview() {
        return Map.ofEntries(
                Map.entry("totalGames", foosballDataService.getTotalGames()),
                Map.entry("totalPlayers", foosballDataService.getTotalPlayers()),
                Map.entry("gamesWithWinner", foosballDataService.getGamesWithWinner()),
                Map.entry("averageTotalScore", foosballDataService.getAverageTotalScore()),
                Map.entry("highestTotalScore", foosballDataService.getHighestTotalScore()),
                Map.entry("lowestTotalScore", foosballDataService.getLowestTotalScore()));
    }

    private FoosballPlayerResponse toPlayerResponse(
            final biz.thonbecker.personal.foosball.platform.persistence.Player entity) {
        return new FoosballPlayerResponse(
                entity.getId(),
                entity.getName(),
                entity.getRating(),
                entity.getPeakRating(),
                entity.getGamesPlayed(),
                entity.getCurrentStreak(),
                entity.getBestStreak(),
                entity.getCreatedAt());
    }

    private FoosballGameResponse toGameResponse(
            final biz.thonbecker.personal.foosball.platform.persistence.Game entity) {
        return new FoosballGameResponse(
                entity.getId(),
                Objects.nonNull(entity.getWinner()) ? entity.getWinner().name() : null,
                entity.getPlayedAt(),
                entity.getWhiteTeamPlayer1().getName(),
                entity.getWhiteTeamPlayer2().getName(),
                entity.getBlackTeamPlayer1().getName(),
                entity.getBlackTeamPlayer2().getName());
    }

    private FoosballGameResponse toGameResponse(final GameWithPlayers projection) {
        return new FoosballGameResponse(
                projection.getId(),
                Objects.nonNull(projection.getWinner()) ? projection.getWinner().name() : null,
                projection.getPlayedAt(),
                projection.getWhiteTeamPlayer1Name(),
                projection.getWhiteTeamPlayer2Name(),
                projection.getBlackTeamPlayer1Name(),
                projection.getBlackTeamPlayer2Name());
    }

    private PlayerStatsResponse toPlayerStatsResponse(
            final biz.thonbecker.personal.foosball.platform.persistence.PlayerStats projection) {
        return new PlayerStatsResponse(
                projection.getId(),
                projection.getName(),
                projection.getRating(),
                projection.getPeakRating(),
                projection.getCurrentStreak(),
                projection.getBestStreak(),
                projection.getGamesPlayed(),
                projection.getTotalGames(),
                projection.getWins(),
                projection.getLosses(),
                projection.getWinPercentage(),
                projection.getFormattedWinPercentage(),
                projection.getRankTier());
    }

    private TeamStatsResponse toTeamStatsResponse(
            final biz.thonbecker.personal.foosball.platform.persistence.TeamStats projection) {
        return new TeamStatsResponse(
                projection.getPlayer1Id(),
                projection.getPlayer1Name(),
                projection.getPlayer2Id(),
                projection.getPlayer2Name(),
                projection.getTeamName(),
                projection.getGamesPlayedTogether(),
                projection.getWins(),
                projection.getLosses(),
                projection.getWinPercentage(),
                projection.getAverageTeamScore(),
                projection.getFormattedWinPercentage(),
                projection.getPerformanceRating());
    }

    // Mapper methods
    private Player toPlayerDomain(biz.thonbecker.personal.foosball.platform.persistence.Player entity) {
        return new Player(entity.getId().toString(), entity.getName());
    }

    private PlayerStats toPlayerStatsDomain(
            biz.thonbecker.personal.foosball.platform.persistence.PlayerStats projection) {
        return new PlayerStats(
                projection.getName(),
                projection.getRating(),
                projection.getPeakRating(),
                projection.getCurrentStreak(),
                projection.getBestStreak(),
                projection.getGamesPlayed(),
                projection.getTotalGames().intValue(),
                projection.getWins().intValue(),
                projection.getTotalGames().intValue() - projection.getWins().intValue(),
                0,
                0,
                0);
    }

    private TeamStats toTeamStatsDomain(biz.thonbecker.personal.foosball.platform.persistence.TeamStats projection) {
        return new TeamStats(
                projection.getPlayer1Name(),
                projection.getPlayer2Name(),
                projection.getGamesPlayedTogether().intValue(),
                projection.getWins().intValue(),
                projection.getGamesPlayedTogether().intValue()
                        - projection.getWins().intValue(),
                0, // draws not tracked
                0, // goals scored not tracked
                0); // goals against not tracked
    }

    private Game toGameDomain(GameWithPlayers gameWithPlayers) {
        Team whiteTeam = new Team(gameWithPlayers.getWhiteTeamPlayer1Name(), gameWithPlayers.getWhiteTeamPlayer2Name());
        Team blackTeam = new Team(gameWithPlayers.getBlackTeamPlayer1Name(), gameWithPlayers.getBlackTeamPlayer2Name());

        final var result = convertTeamColorToGameResult(gameWithPlayers.getWinner());
        final var gameDomain = new Game(whiteTeam, blackTeam, result);
        gameDomain.setId(gameWithPlayers.getId());
        gameDomain.setPlayedAt(gameWithPlayers.getPlayedAt());

        return gameDomain;
    }

    private Game toGameDomainFromEntity(
            biz.thonbecker.personal.foosball.platform.persistence.Game entity, Team whiteTeam, Team blackTeam) {
        final var result = convertTeamColorToGameResult(entity.getWinner());
        final var gameDomain = new Game(whiteTeam, blackTeam, result);
        gameDomain.setId(entity.getId());
        gameDomain.setPlayedAt(entity.getPlayedAt());

        return gameDomain;
    }

    private biz.thonbecker.personal.foosball.domain.GameResult convertTeamColorToGameResult(
            biz.thonbecker.personal.foosball.platform.persistence.Game.TeamColor winner) {
        return switch (winner) {
            case WHITE -> biz.thonbecker.personal.foosball.domain.GameResult.WHITE_TEAM_WIN;
            case BLACK -> biz.thonbecker.personal.foosball.domain.GameResult.BLACK_TEAM_WIN;
        };
    }
}
