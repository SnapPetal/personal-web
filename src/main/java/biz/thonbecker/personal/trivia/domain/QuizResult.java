package biz.thonbecker.personal.trivia.domain;

import java.time.Instant;

/**
 * Immutable representation of a completed quiz result.
 */
public record QuizResult(
        Long id,
        String quizTitle,
        Long quizId,
        String playerName,
        String playerId,
        int score,
        int totalQuestions,
        int correctAnswers,
        Instant completedAt,
        boolean isWinner,
        String difficulty) {}
