package biz.thonbecker.personal.foosball.platform.web.model;

import biz.thonbecker.personal.foosball.domain.TournamentSettings;
import biz.thonbecker.personal.foosball.domain.TournamentStatus;
import biz.thonbecker.personal.foosball.domain.TournamentType;
import java.time.Instant;
import java.util.List;
import org.jspecify.annotations.Nullable;

public record TournamentResponse(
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
        String createdBy,
        @Nullable TournamentSettings settings,
        Instant createdAt,
        @Nullable Instant updatedAt,
        int registrationsCount,
        int activeRegistrationsCount,
        boolean canRegister,
        boolean canStart,
        @Nullable List<TournamentRegistrationResponse> registrations) {}
