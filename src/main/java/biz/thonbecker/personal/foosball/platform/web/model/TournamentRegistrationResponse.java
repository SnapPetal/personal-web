package biz.thonbecker.personal.foosball.platform.web.model;

import biz.thonbecker.personal.foosball.domain.RegistrationStatus;
import java.time.Instant;
import org.jspecify.annotations.Nullable;

public record TournamentRegistrationResponse(
        Long id,
        Long tournamentId,
        String tournamentName,
        String playerName,
        @Nullable String partnerName,
        @Nullable String teamName,
        String displayName,
        Instant registrationDate,
        @Nullable Integer seed,
        RegistrationStatus status,
        boolean isTeam,
        boolean isActive) {

    public String getDisplayName() {
        return displayName;
    }
}
