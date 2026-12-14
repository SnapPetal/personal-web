package biz.thonbecker.personal.foosball.domain;

import java.time.Instant;
import java.util.Objects;
import org.jspecify.annotations.Nullable;

/** Immutable summary projection of a tournament. */
public record TournamentSummary(
        Long id,
        String name,
        @Nullable String description,
        TournamentType tournamentType,
        TournamentStatus status,
        @Nullable Integer maxParticipants,
        @Nullable Instant registrationStart,
        @Nullable Instant registrationEnd,
        @Nullable Instant startDate,
        @Nullable Instant endDate,
        @Nullable String createdByName,
        Instant createdAt,
        Long registrationsCount,
        Long activeRegistrationsCount) {

    public TournamentSummary {
        registrationsCount = Objects.nonNull(registrationsCount) ? registrationsCount : 0L;
        activeRegistrationsCount = Objects.nonNull(activeRegistrationsCount) ? activeRegistrationsCount : 0L;
    }
}
