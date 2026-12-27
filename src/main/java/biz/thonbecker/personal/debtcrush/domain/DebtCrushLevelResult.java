package biz.thonbecker.personal.debtcrush.domain;

import java.time.OffsetDateTime;

public record DebtCrushLevelResult(
        int levelIndex, int bestDebtPaid, int bestStars, int attempts, OffsetDateTime completedAt) {}
