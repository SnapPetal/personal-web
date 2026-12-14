package biz.thonbecker.personal.foosball.platform;

import biz.thonbecker.personal.foosball.platform.persistence.Tournament;
import biz.thonbecker.personal.foosball.platform.persistence.TournamentMatch;
import biz.thonbecker.personal.foosball.platform.persistence.TournamentRegistration;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentMatchResponse;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentRegistrationResponse;
import biz.thonbecker.personal.foosball.platform.web.model.TournamentResponse;
import java.util.Objects;

/** Maps tournament JPA entities to web response DTOs inside the platform layer. */
final class TournamentMapper {

    private TournamentMapper() {}

    static TournamentResponse toResponse(final Tournament tournament) {
        final var registrationResponses = tournament.getRegistrations().stream()
                .map(TournamentMapper::toRegistrationResponse)
                .toList();

        return new TournamentResponse(
                tournament.getId(),
                tournament.getName(),
                tournament.getDescription(),
                tournament.getTournamentType(),
                tournament.getStatus(),
                tournament.getMaxParticipants(),
                tournament.getRegistrationStart(),
                tournament.getRegistrationEnd(),
                tournament.getStartDate(),
                tournament.getEndDate(),
                tournament.getCreatedBy().getName(),
                tournament.getSettings(),
                tournament.getCreatedAt(),
                tournament.getUpdatedAt(),
                tournament.getRegistrations().size(),
                tournament.getActiveRegistrationsCount(),
                tournament.canRegister(),
                tournament.canStart(),
                registrationResponses);
    }

    static TournamentResponse toSummaryResponse(final Tournament tournament) {
        return new TournamentResponse(
                tournament.getId(),
                tournament.getName(),
                tournament.getDescription(),
                tournament.getTournamentType(),
                tournament.getStatus(),
                tournament.getMaxParticipants(),
                tournament.getRegistrationStart(),
                tournament.getRegistrationEnd(),
                tournament.getStartDate(),
                tournament.getEndDate(),
                tournament.getCreatedBy().getName(),
                tournament.getSettings(),
                tournament.getCreatedAt(),
                tournament.getUpdatedAt(),
                tournament.getRegistrations().size(),
                tournament.getActiveRegistrationsCount(),
                tournament.canRegister(),
                tournament.canStart(),
                null);
    }

    static TournamentRegistrationResponse toRegistrationResponse(final TournamentRegistration registration) {
        return new TournamentRegistrationResponse(
                registration.getId(),
                registration.getTournament().getId(),
                registration.getTournament().getName(),
                registration.getPlayer().getName(),
                Objects.nonNull(registration.getPartner())
                        ? registration.getPartner().getName()
                        : null,
                registration.getTeamName(),
                registration.getDisplayName(),
                registration.getRegistrationDate(),
                registration.getSeed(),
                registration.getStatus(),
                registration.isTeam(),
                registration.isActive());
    }

    static TournamentMatchResponse toMatchResponse(final TournamentMatch match) {
        return new TournamentMatchResponse(
                match.getId(),
                match.getTournament().getId(),
                match.getTournament().getName(),
                match.getRoundNumber(),
                match.getMatchNumber(),
                match.getBracketType(),
                Objects.nonNull(match.getTeam1()) ? match.getTeam1().getDisplayName() : null,
                Objects.nonNull(match.getTeam2()) ? match.getTeam2().getDisplayName() : null,
                Objects.nonNull(match.getWinner()) ? match.getWinner().getDisplayName() : null,
                Objects.nonNull(match.getGame()) ? match.getGame().getId() : null,
                match.getStatus(),
                match.getScheduledTime(),
                match.getCompletedAt(),
                match.getDisplayName(),
                match.getMatchDescription(),
                match.isReady(),
                match.isCompleted(),
                match.hasBye(),
                Objects.nonNull(match.getByeWinner()) ? match.getByeWinner().getDisplayName() : null);
    }
}
