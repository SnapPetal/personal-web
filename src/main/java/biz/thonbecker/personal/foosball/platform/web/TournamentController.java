package biz.thonbecker.personal.foosball.platform.web;

import biz.thonbecker.personal.foosball.domain.BracketMatch;
import biz.thonbecker.personal.foosball.domain.TournamentSummary;
import biz.thonbecker.personal.foosball.platform.TournamentService;
import biz.thonbecker.personal.foosball.platform.web.model.CreateTournamentRequest;
import biz.thonbecker.personal.foosball.platform.web.model.MatchScoreRequest;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentMatchResponse;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentRegistrationRequest;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentRegistrationResponse;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentResponse;
import biz.thonbecker.personal.foosball.platform.web.model.UpdateTournamentRequest;
import biz.thonbecker.personal.foosball.platform.web.model.WalkoverRequest;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@Slf4j
@RestController
@RequestMapping("/api/tournaments/{tenantSlug}")
@RequiredArgsConstructor
public class TournamentController {

    private final TournamentService tournamentService;

    // Tournament CRUD Operations
    @PostMapping
    public ResponseEntity<TournamentResponse> createTournament(
            @Valid @RequestBody final CreateTournamentRequest request, @RequestParam final Long createdById) {
        log.info("Creating tournament: {} by player: {}", request.name(), createdById);
        return ResponseEntity.status(HttpStatus.CREATED).body(tournamentService.createTournament(request, createdById));
    }

    @GetMapping
    public ResponseEntity<List<TournamentSummary>> getAllTournaments(final Pageable pageable) {
        return ResponseEntity.ok(
                tournamentService.getTournamentSummaries(pageable).getContent());
    }

    @GetMapping("/active")
    public ResponseEntity<List<TournamentResponse>> getActiveTournaments() {
        return ResponseEntity.ok(tournamentService.getActiveTournaments());
    }

    @GetMapping("/player/{playerId}")
    public ResponseEntity<List<TournamentResponse>> getTournamentsForPlayer(@PathVariable final Long playerId) {
        return ResponseEntity.ok(tournamentService.getTournamentsForPlayer(playerId));
    }

    @GetMapping("/{id}")
    public ResponseEntity<TournamentResponse> getTournamentById(@PathVariable final Long id) {
        return ResponseEntity.ok(tournamentService.getTournamentWithRegistrations(id));
    }

    @PutMapping("/{id}")
    public ResponseEntity<TournamentResponse> updateTournament(
            @PathVariable final Long id, @Valid @RequestBody final UpdateTournamentRequest request) {
        log.info("Updating tournament: {}", id);
        return ResponseEntity.ok(tournamentService.updateTournament(id, request));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteTournament(@PathVariable final Long id) {
        log.info("Deleting tournament: {}", id);
        tournamentService.deleteTournament(id);
        return ResponseEntity.noContent().build();
    }

    // Tournament Status Management
    @PostMapping("/{id}/registration/open")
    public ResponseEntity<TournamentResponse> openRegistration(@PathVariable final Long id) {
        log.info("Opening registration for tournament: {}", id);
        return ResponseEntity.ok(tournamentService.openRegistration(id));
    }

    @PostMapping("/{id}/registration/close")
    public ResponseEntity<TournamentResponse> closeRegistration(@PathVariable final Long id) {
        log.info("Closing registration for tournament: {}", id);
        return ResponseEntity.ok(tournamentService.closeRegistration(id));
    }

    @PostMapping("/{id}/start")
    public ResponseEntity<TournamentResponse> startTournament(@PathVariable final Long id) {
        log.info("Starting tournament: {}", id);
        return ResponseEntity.ok(tournamentService.startTournament(id));
    }

    @PostMapping("/{id}/cancel")
    public ResponseEntity<TournamentResponse> cancelTournament(@PathVariable final Long id) {
        log.info("Cancelling tournament: {}", id);
        return ResponseEntity.ok(tournamentService.cancelTournament(id));
    }

    // Registration Management
    @PostMapping("/{id}/register")
    public ResponseEntity<TournamentRegistrationResponse> registerForTournament(
            @PathVariable final Long id, @Valid @RequestBody final TournamentRegistrationRequest request) {
        log.info("Registering player {} for tournament {}", request.playerId(), id);
        return ResponseEntity.status(HttpStatus.CREATED).body(tournamentService.registerForTournament(id, request));
    }

    @DeleteMapping("/{id}/register/{playerId}")
    public ResponseEntity<Void> withdrawFromTournament(@PathVariable final Long id, @PathVariable final Long playerId) {
        log.info("Withdrawing player {} from tournament {}", playerId, id);
        tournamentService.withdrawFromTournament(id, playerId);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/{id}/registrations")
    public ResponseEntity<List<TournamentRegistrationResponse>> getTournamentRegistrations(
            @PathVariable final Long id) {
        return ResponseEntity.ok(tournamentService.getTournamentRegistrations(id));
    }

    // Bracket and Match Management
    @GetMapping("/{id}/bracket")
    public ResponseEntity<List<BracketMatch>> getBracket(@PathVariable final Long id) {
        return ResponseEntity.ok(tournamentService.getBracketView(id));
    }

    @GetMapping("/{id}/matches")
    public ResponseEntity<List<TournamentMatchResponse>> getTournamentMatches(@PathVariable final Long id) {
        return ResponseEntity.ok(tournamentService.getTournamentMatches(id));
    }

    @GetMapping("/matches/{matchId}")
    public ResponseEntity<TournamentMatchResponse> getMatchById(@PathVariable final Long matchId) {
        return ResponseEntity.ok(tournamentService.getMatchById(matchId));
    }

    @PostMapping("/matches/{matchId}/complete")
    public ResponseEntity<TournamentMatchResponse> completeMatch(
            @PathVariable final Long matchId, @RequestParam final Long gameId) {
        log.info("Completing match {} with game {}", matchId, gameId);
        return ResponseEntity.ok(tournamentService.completeMatch(matchId, gameId));
    }

    @PostMapping("/matches/{matchId}/walkover")
    public ResponseEntity<TournamentMatchResponse> recordWalkover(
            @PathVariable final Long matchId, @Valid @RequestBody final WalkoverRequest request) {
        log.info("Recording walkover for match {} with winner {}", matchId, request.winnerRegistrationId());
        return ResponseEntity.ok(tournamentService.recordWalkover(matchId, request));
    }

    @PostMapping("/matches/{matchId}/score")
    public ResponseEntity<TournamentMatchResponse> recordScore(
            @PathVariable final Long matchId, @Valid @RequestBody final MatchScoreRequest request) {
        log.info("Recording score for match {}: {} - {}", matchId, request.team1Score(), request.team2Score());
        return ResponseEntity.ok(
                tournamentService.recordMatchScore(matchId, request.team1Score(), request.team2Score()));
    }
}
