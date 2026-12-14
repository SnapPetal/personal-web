package biz.thonbecker.personal.foosball.platform.web.model;

import biz.thonbecker.personal.foosball.domain.TournamentSettings;
import biz.thonbecker.personal.foosball.domain.TournamentType;
import jakarta.validation.constraints.Future;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import java.time.Instant;
import java.util.Objects;

public record CreateTournamentRequest(
        @NotBlank(message = "Tournament name is required") String name,
        String description,
        @NotNull(message = "Tournament type is required") TournamentType tournamentType,

        @Positive(message = "Maximum participants must be positive")
        Integer maxParticipants,

        @Future(message = "Registration start must be in the future")
        Instant registrationStart,

        @Future(message = "Registration end must be in the future")
        Instant registrationEnd,

        @Future(message = "Start date must be in the future")
        Instant startDate,

        TournamentSettings settings) {
    public CreateTournamentRequest {
        if (Objects.nonNull(registrationStart)
                && Objects.nonNull(registrationEnd)
                && !registrationEnd.isAfter(registrationStart)) {
            throw new IllegalArgumentException("Registration end must be after registration start");
        }

        if (Objects.nonNull(registrationEnd) && Objects.nonNull(startDate) && !startDate.isAfter(registrationEnd)) {
            throw new IllegalArgumentException("Tournament start must be after registration end");
        }

        if (Objects.isNull(settings)) {
            settings = new TournamentSettings();
        }
    }
}
