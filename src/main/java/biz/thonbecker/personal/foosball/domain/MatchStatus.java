package biz.thonbecker.personal.foosball.domain;

/** Lifecycle states for a tournament match. */
public enum MatchStatus {
    PENDING,
    READY,
    IN_PROGRESS,
    COMPLETED,
    WALKOVER,
    CANCELLED
}
