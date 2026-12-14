package biz.thonbecker.personal.foosball.platform;

import static java.util.Objects.isNull;
import static java.util.Objects.nonNull;

import biz.thonbecker.personal.foosball.domain.BracketMatch;
import biz.thonbecker.personal.foosball.domain.RegistrationStatus;
import biz.thonbecker.personal.foosball.domain.TournamentStatus;
import biz.thonbecker.personal.foosball.domain.TournamentSummary;
import biz.thonbecker.personal.foosball.domain.TournamentType;
import biz.thonbecker.personal.foosball.platform.persistence.Game;
import biz.thonbecker.personal.foosball.platform.persistence.GameRepository;
import biz.thonbecker.personal.foosball.platform.persistence.PlayerRepository;
import biz.thonbecker.personal.foosball.platform.persistence.Tournament;
import biz.thonbecker.personal.foosball.platform.persistence.TournamentMatch;
import biz.thonbecker.personal.foosball.platform.persistence.TournamentMatchRepository;
import biz.thonbecker.personal.foosball.platform.persistence.TournamentRegistration;
import biz.thonbecker.personal.foosball.platform.persistence.TournamentRegistrationRepository;
import biz.thonbecker.personal.foosball.platform.persistence.TournamentRepository;
import biz.thonbecker.personal.foosball.platform.persistence.TournamentStanding;
import biz.thonbecker.personal.foosball.platform.persistence.TournamentStandingRepository;
import biz.thonbecker.personal.foosball.platform.tenant.TenantContext;
import biz.thonbecker.personal.foosball.platform.tournament.algorithm.DoubleEliminationAlgorithm;
import biz.thonbecker.personal.foosball.platform.tournament.algorithm.SingleEliminationAlgorithm;
import biz.thonbecker.personal.foosball.platform.tournament.algorithm.TournamentAlgorithm;
import biz.thonbecker.personal.foosball.platform.web.model.CreateTournamentRequest;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentMatchResponse;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentRegistrationRequest;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentRegistrationResponse;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentResponse;
import biz.thonbecker.personal.foosball.platform.web.model.UpdateTournamentRequest;
import biz.thonbecker.personal.foosball.platform.web.model.WalkoverRequest;
import jakarta.persistence.EntityNotFoundException;
import jakarta.transaction.Transactional;
import java.util.List;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;

@Slf4j
@Service
@RequiredArgsConstructor
@Transactional
public class TournamentService {

    private final TournamentRepository tournamentRepository;
    private final TournamentRegistrationRepository registrationRepository;
    private final TournamentMatchRepository matchRepository;
    private final TournamentStandingRepository standingRepository;
    private final PlayerRepository playerRepository;
    private final GameRepository gameRepository;

    private final SingleEliminationAlgorithm singleEliminationAlgorithm;
    private final DoubleEliminationAlgorithm doubleEliminationAlgorithm;

    public TournamentResponse createTournament(final CreateTournamentRequest request, final Long createdById) {
        log.info("Creating tournament: {} by player: {}", request.name(), createdById);

        final var creator = playerRepository
                .findByTenantIdAndId(TenantContext.requireTenantId(), createdById)
                .orElseThrow(() -> new EntityNotFoundException("Player not found with id: " + createdById));

        if (request.tournamentType() != TournamentType.SINGLE_ELIMINATION
                && request.tournamentType() != TournamentType.DOUBLE_ELIMINATION) {
            throw new UnsupportedOperationException(
                    "Currently only single and double elimination tournaments are supported");
        }

        final var tournament = new Tournament(request.name(), request.tournamentType(), creator);
        tournament.setDescription(request.description());
        tournament.setMaxParticipants(request.maxParticipants());
        tournament.setRegistrationStart(request.registrationStart());
        tournament.setRegistrationEnd(request.registrationEnd());
        tournament.setStartDate(request.startDate());
        tournament.setSettings(request.settings());

        return TournamentMapper.toResponse(tournamentRepository.save(tournament));
    }

    public TournamentResponse updateTournament(final Long tournamentId, final UpdateTournamentRequest request) {
        log.info("Updating tournament: {}", tournamentId);

        final var tournament = getTournamentEntityById(tournamentId);

        if (tournament.getStatus() != TournamentStatus.DRAFT
                && tournament.getStatus() != TournamentStatus.REGISTRATION_OPEN) {
            throw new IllegalStateException("Cannot update tournament that has started");
        }

        if (nonNull(request.name())) {
            tournament.setName(request.name());
        }
        if (nonNull(request.description())) {
            tournament.setDescription(request.description());
        }
        if (nonNull(request.tournamentType())) {
            if (request.tournamentType() != TournamentType.SINGLE_ELIMINATION
                    && request.tournamentType() != TournamentType.DOUBLE_ELIMINATION) {
                throw new UnsupportedOperationException(
                        "Currently only single and double elimination tournaments are supported");
            }
            tournament.setTournamentType(request.tournamentType());
        }
        if (nonNull(request.maxParticipants())) {
            tournament.setMaxParticipants(request.maxParticipants());
        }
        if (nonNull(request.registrationStart())) {
            tournament.setRegistrationStart(request.registrationStart());
        }
        if (nonNull(request.registrationEnd())) {
            tournament.setRegistrationEnd(request.registrationEnd());
        }
        if (nonNull(request.startDate())) {
            tournament.setStartDate(request.startDate());
        }
        if (nonNull(request.settings())) {
            tournament.setSettings(request.settings());
        }

        return TournamentMapper.toResponse(tournamentRepository.save(tournament));
    }

    public TournamentResponse getTournamentWithRegistrations(final Long tournamentId) {
        return TournamentMapper.toResponse(getTournamentEntityWithRegistrations(tournamentId));
    }

    public Page<TournamentSummary> getTournamentSummaries(final Pageable pageable) {
        return tournamentRepository.findTournamentSummaries(TenantContext.requireTenantId(), pageable);
    }

    public List<TournamentResponse> getActiveTournaments() {
        return tournamentRepository.findActiveTournaments(TenantContext.requireTenantId()).stream()
                .map(TournamentMapper::toSummaryResponse)
                .toList();
    }

    public List<TournamentResponse> getTournamentsForPlayer(final Long playerId) {
        return tournamentRepository.findTournamentsForPlayer(playerId, TenantContext.requireTenantId()).stream()
                .map(TournamentMapper::toSummaryResponse)
                .toList();
    }

    public void deleteTournament(final Long tournamentId) {
        final var tournament = getTournamentEntityById(tournamentId);

        if (tournament.getStatus() == TournamentStatus.IN_PROGRESS
                || tournament.getStatus() == TournamentStatus.COMPLETED) {
            throw new IllegalStateException("Cannot delete tournament that has started or completed");
        }

        log.info("Deleting tournament: {}", tournamentId);
        tournamentRepository.delete(tournament);
    }

    public TournamentResponse openRegistration(final Long tournamentId) {
        log.info("Opening registration for tournament: {}", tournamentId);

        final var tournament = getTournamentEntityById(tournamentId);
        tournament.openRegistration();

        return TournamentMapper.toSummaryResponse(tournamentRepository.save(tournament));
    }

    public TournamentResponse closeRegistration(final Long tournamentId) {
        log.info("Closing registration for tournament: {}", tournamentId);

        final var tournament = getTournamentEntityById(tournamentId);
        tournament.closeRegistration();

        return TournamentMapper.toSummaryResponse(tournamentRepository.save(tournament));
    }

    public TournamentResponse startTournament(final Long tournamentId) {
        log.info("Starting tournament: {}", tournamentId);

        final var tournament = getTournamentEntityWithRegistrations(tournamentId);

        if (!tournament.canStart()) {
            throw new IllegalStateException(
                    "Tournament cannot be started. Check registration status and participant count.");
        }

        generateBracket(tournament);

        tournament.start();
        return TournamentMapper.toSummaryResponse(tournamentRepository.save(tournament));
    }

    public TournamentResponse cancelTournament(final Long tournamentId) {
        log.info("Cancelling tournament: {}", tournamentId);

        final var tournament = getTournamentEntityById(tournamentId);
        tournament.cancel();

        return TournamentMapper.toSummaryResponse(tournamentRepository.save(tournament));
    }

    public TournamentRegistrationResponse registerForTournament(
            final Long tournamentId, final TournamentRegistrationRequest request) {
        log.info("Registering player {} for tournament {}", request.playerId(), tournamentId);

        final var tournament = getTournamentEntityById(tournamentId);

        if (!tournament.canRegister()) {
            throw new IllegalStateException("Registration is not open for this tournament");
        }

        if (registrationRepository.isPlayerRegistered(tournamentId, request.playerId())) {
            throw new IllegalStateException("Player is already registered for this tournament");
        }

        final var player = playerRepository
                .findByTenantIdAndId(TenantContext.requireTenantId(), request.playerId())
                .orElseThrow(() -> new EntityNotFoundException("Player not found with id: " + request.playerId()));

        final TournamentRegistration registration;
        if (request.isTeamRegistration()) {
            final var partner = playerRepository
                    .findByTenantIdAndId(TenantContext.requireTenantId(), request.partnerId())
                    .orElseThrow(
                            () -> new EntityNotFoundException("Partner not found with id: " + request.partnerId()));

            if (registrationRepository.isPlayerRegistered(tournamentId, request.partnerId())) {
                throw new IllegalStateException("Partner is already registered for this tournament");
            }

            registration = new TournamentRegistration(tournament, player, partner, request.teamName());
        } else {
            registration = new TournamentRegistration(tournament, player);
        }

        return TournamentMapper.toRegistrationResponse(registrationRepository.save(registration));
    }

    public void withdrawFromTournament(final Long tournamentId, final Long playerId) {
        log.info("Withdrawing player {} from tournament {}", playerId, tournamentId);

        final var tournament = getTournamentEntityById(tournamentId);

        final var registration = registrationRepository
                .findByTournamentIdAndPlayerId(tournamentId, playerId)
                .orElseThrow(() -> new EntityNotFoundException("Registration not found"));

        if (tournament.getStatus() == TournamentStatus.IN_PROGRESS
                || tournament.getStatus() == TournamentStatus.COMPLETED) {
            throw new IllegalStateException("Cannot withdraw from tournament that has started or completed");
        }

        registration.withdraw();
        registrationRepository.save(registration);
    }

    public List<TournamentRegistrationResponse> getTournamentRegistrations(final Long tournamentId) {
        getTournamentEntityById(tournamentId);
        return registrationRepository.findByTournamentIdOrderBySeedAscRegistrationDateAsc(tournamentId).stream()
                .map(TournamentMapper::toRegistrationResponse)
                .toList();
    }

    public List<TournamentMatchResponse> getTournamentMatches(final Long tournamentId) {
        getTournamentEntityById(tournamentId);
        return matchRepository.findByTournamentIdOrderByRoundNumberAscMatchNumberAsc(tournamentId).stream()
                .map(TournamentMapper::toMatchResponse)
                .toList();
    }

    public List<BracketMatch> getBracketView(final Long tournamentId) {
        log.info("Fetching bracket view for tournament: {}", tournamentId);
        getTournamentEntityById(tournamentId);
        final var bracket = matchRepository.findBracketView(tournamentId);
        log.info("Found {} matches in bracket for tournament {}", bracket.size(), tournamentId);
        return bracket;
    }

    public TournamentMatchResponse getMatchById(final Long matchId) {
        return TournamentMapper.toMatchResponse(getMatchEntityById(matchId));
    }

    public TournamentMatchResponse completeMatch(final Long matchId, final Long gameId) {
        return TournamentMapper.toMatchResponse(completeMatchEntity(matchId, gameId));
    }

    public TournamentMatchResponse recordWalkover(final Long matchId, final WalkoverRequest request) {
        log.info("Recording walkover for match {} with winner {}", matchId, request.winnerRegistrationId());

        final var match = getMatchEntityById(matchId);
        final var winner = registrationRepository
                .findByIdAndTournamentTenantId(request.winnerRegistrationId(), TenantContext.requireTenantId())
                .orElseThrow(() -> new EntityNotFoundException(
                        "Registration not found with id: " + request.winnerRegistrationId()));

        if (!winner.equals(match.getTeam1()) && !winner.equals(match.getTeam2())) {
            throw new IllegalArgumentException("Winner must be one of the teams in the match");
        }

        match.walkover(winner);
        matchRepository.save(match);

        final var algorithm = getTournamentAlgorithm(match.getTournament().getTournamentType());
        final var updatedMatches = algorithm.advanceWinner(match);
        matchRepository.saveAll(updatedMatches);

        return TournamentMapper.toMatchResponse(match);
    }

    public TournamentMatchResponse recordMatchScore(
            final Long matchId, final Integer team1Score, final Integer team2Score) {
        log.info("Recording score for match {}: {} - {}", matchId, team1Score, team2Score);

        final var match = getMatchEntityById(matchId);

        if (!match.canStart()) {
            throw new IllegalStateException("Match is not ready to have score recorded");
        }

        if (team1Score.equals(team2Score)) {
            throw new IllegalArgumentException("Tournament matches cannot end in a tie");
        }

        final var game = createGameFromMatch(match.getTeam1(), match.getTeam2(), team1Score, team2Score);
        gameRepository.save(game);

        log.info("Created game {} for match {}", game.getId(), matchId);

        return TournamentMapper.toMatchResponse(completeMatchEntity(matchId, game.getId()));
    }

    private Tournament getTournamentEntityById(final Long tournamentId) {
        return tournamentRepository
                .findByIdAndTenantId(tournamentId, TenantContext.requireTenantId())
                .orElseThrow(() -> new EntityNotFoundException("Tournament not found with id: " + tournamentId));
    }

    private Tournament getTournamentEntityWithRegistrations(final Long tournamentId) {
        return tournamentRepository
                .findByIdWithRegistrations(tournamentId, TenantContext.requireTenantId())
                .orElseThrow(() -> new EntityNotFoundException("Tournament not found with id: " + tournamentId));
    }

    private TournamentMatch getMatchEntityById(final Long matchId) {
        return matchRepository
                .findByIdWithDetails(matchId, TenantContext.requireTenantId())
                .orElseThrow(() -> new EntityNotFoundException("Match not found with id: " + matchId));
    }

    private TournamentMatch completeMatchEntity(final Long matchId, final Long gameId) {
        log.info("Completing match {} with game {}", matchId, gameId);

        final var match = getMatchEntityById(matchId);
        final var game = gameRepository
                .findByTenantIdAndId(TenantContext.requireTenantId(), gameId)
                .orElseThrow(() -> new EntityNotFoundException("Game not found with id: " + gameId));

        if (!match.canStart()) {
            throw new IllegalStateException("Match is not ready to be completed");
        }

        match.complete(game);
        matchRepository.save(match);

        updateStandingsForMatch(match);

        final var algorithm = getTournamentAlgorithm(match.getTournament().getTournamentType());
        final var updatedMatches = algorithm.advanceWinner(match);
        matchRepository.saveAll(updatedMatches);

        if (algorithm.isTournamentComplete(match.getTournament())) {
            final var tournament = match.getTournament();
            tournament.complete();
            tournamentRepository.save(tournament);
            log.info("Tournament {} completed", tournament.getId());
        }

        return match;
    }

    private void generateBracket(final Tournament tournament) {
        log.info("Generating bracket for tournament: {}", tournament.getId());

        final var activeRegistrations =
                registrationRepository.findByTournamentIdAndStatusOrderBySeedAscRegistrationDateAsc(
                        tournament.getId(), RegistrationStatus.ACTIVE);

        log.info("Found {} active registrations for tournament {}", activeRegistrations.size(), tournament.getId());
        for (final var reg : activeRegistrations) {
            log.info("  Registration: {} (ID: {}, Status: {})", reg.getDisplayName(), reg.getId(), reg.getStatus());
        }

        if (activeRegistrations.isEmpty()) {
            log.error("No active registrations found! Cannot generate bracket.");
            throw new IllegalStateException("No active registrations found for tournament");
        }

        final var algorithm = getTournamentAlgorithm(tournament.getTournamentType());
        final var matches = algorithm.generateBracket(tournament, activeRegistrations);

        log.info("Algorithm generated {} matches", matches.size());
        for (final var match : matches) {
            log.info(
                    "  Match {}-{}: {} vs {}",
                    match.getRoundNumber(),
                    match.getMatchNumber(),
                    match.getTeam1().getDisplayName(),
                    match.getTeam2().getDisplayName());
        }

        final var savedMatches = matchRepository.saveAll(matches);
        log.info("Saved {} matches to database", savedMatches.size());

        log.info("Generated {} matches for tournament {}", matches.size(), tournament.getId());
    }

    private TournamentAlgorithm getTournamentAlgorithm(final TournamentType type) {
        return switch (type) {
            case SINGLE_ELIMINATION -> singleEliminationAlgorithm;
            case DOUBLE_ELIMINATION -> doubleEliminationAlgorithm;
            default -> throw new UnsupportedOperationException("Tournament type not supported: " + type);
        };
    }

    private Game createGameFromMatch(
            final TournamentRegistration team1,
            final TournamentRegistration team2,
            final Integer team1Score,
            final Integer team2Score) {

        final var whitePlayer1 = team1.getPlayer();
        final var whitePlayer2 = isNull(team1.getPartner()) ? team1.getPlayer() : team1.getPartner();

        final var blackPlayer1 = team2.getPlayer();
        final var blackPlayer2 = isNull(team2.getPartner()) ? team2.getPlayer() : team2.getPartner();

        final var game = new Game(whitePlayer1, whitePlayer2, blackPlayer1, blackPlayer2);

        if (team1Score > team2Score) {
            game.setWinner(Game.TeamColor.WHITE);
        } else if (team2Score > team1Score) {
            game.setWinner(Game.TeamColor.BLACK);
        } else {
            throw new IllegalArgumentException("Tournament matches cannot end in a draw");
        }

        return game;
    }

    private void updateStandingsForMatch(final TournamentMatch match) {
        if (!match.isCompleted()) {
            log.debug("Match {} is not completed or has no game, skipping standings update", match.getId());
            return;
        }

        final var tournament = match.getTournament();
        final var team1 = match.getTeam1();
        final var team2 = match.getTeam2();

        log.info("Updating standings for match {} in tournament {}", match.getId(), tournament.getId());

        final var team1Standing = standingRepository
                .findByTournamentIdAndRegistrationId(tournament.getId(), team1.getId())
                .orElseGet(() -> {
                    final var standing = new TournamentStanding(tournament, team1);
                    return standingRepository.save(standing);
                });

        final var team2Standing = standingRepository
                .findByTournamentIdAndRegistrationId(tournament.getId(), team2.getId())
                .orElseGet(() -> {
                    final var standing = new TournamentStanding(tournament, team2);
                    return standingRepository.save(standing);
                });

        team1Standing.recordMatch(match);
        team2Standing.recordMatch(match);

        standingRepository.save(team1Standing);
        standingRepository.save(team2Standing);

        recalculateStandingPositions(tournament.getId());

        log.info("Successfully updated standings for match {}", match.getId());
    }

    private void recalculateStandingPositions(final Long tournamentId) {
        final var standings = standingRepository.findByTournamentIdOrderByPointsDesc(tournamentId);

        for (int i = 0; i < standings.size(); i++) {
            standings.get(i).setPosition(i + 1);
        }

        standingRepository.saveAll(standings);
    }
}
