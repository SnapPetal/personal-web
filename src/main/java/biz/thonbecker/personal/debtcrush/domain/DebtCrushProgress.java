package biz.thonbecker.personal.debtcrush.domain;

import java.time.OffsetDateTime;
import java.util.List;

public record DebtCrushProgress(
        String userId,
        int highestUnlockedLevel,
        long totalDebtCrushed,
        List<DebtCrushLevelResult> levels,
        OffsetDateTime updatedAt) {}
