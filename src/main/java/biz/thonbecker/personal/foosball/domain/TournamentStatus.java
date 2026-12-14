package biz.thonbecker.personal.foosball.domain;

/** Lifecycle states for a foosball tournament. */
public enum TournamentStatus {
    DRAFT,
    REGISTRATION_OPEN,
    REGISTRATION_CLOSED,
    IN_PROGRESS,
    COMPLETED,
    CANCELLED
}
