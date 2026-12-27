package biz.thonbecker.personal.debtcrush;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import biz.thonbecker.personal.IntegrationTest;
import biz.thonbecker.personal.debtcrush.platform.DebtCrushService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

@IntegrationTest
class DebtCrushModuleTest {

    @Autowired
    private DebtCrushService debtCrushService;

    @Test
    void persistsAndMergesPlayerProgressAndBestLevelResults() {
        final var userId = "player@example.com";

        final var initial = debtCrushService.getProgress(userId);
        assertThat(initial.highestUnlockedLevel()).isZero();
        assertThat(initial.totalDebtCrushed()).isZero();
        assertThat(initial.levels()).isEmpty();

        final var afterWin = debtCrushService.recordLevelCompletion(userId, 0, 5200, 1, true);
        assertThat(afterWin.highestUnlockedLevel()).isEqualTo(1);
        assertThat(afterWin.totalDebtCrushed()).isEqualTo(5200L);
        assertThat(afterWin.levels()).hasSize(1);
        assertThat(afterWin.levels().getFirst().bestDebtPaid()).isEqualTo(5200);
        assertThat(afterWin.levels().getFirst().bestStars()).isEqualTo(1);
        assertThat(afterWin.levels().getFirst().attempts()).isEqualTo(1);

        final var afterHigherReplay = debtCrushService.recordLevelCompletion(userId, 0, 9400, 3, true);
        assertThat(afterHigherReplay.highestUnlockedLevel()).isEqualTo(1);
        assertThat(afterHigherReplay.totalDebtCrushed()).isEqualTo(14600L);
        assertThat(afterHigherReplay.levels().getFirst().bestDebtPaid()).isEqualTo(9400);
        assertThat(afterHigherReplay.levels().getFirst().bestStars()).isEqualTo(3);
        assertThat(afterHigherReplay.levels().getFirst().attempts()).isEqualTo(2);

        final var afterLowerReplay = debtCrushService.recordLevelCompletion(userId, 0, 3000, 0, false);
        assertThat(afterLowerReplay.levels().getFirst().bestDebtPaid()).isEqualTo(9400);
        assertThat(afterLowerReplay.levels().getFirst().bestStars()).isEqualTo(3);
        assertThat(afterLowerReplay.levels().getFirst().attempts()).isEqualTo(3);
    }

    @Test
    void rejectsOutOfRangeLevelIndex() {
        assertThatThrownBy(() -> debtCrushService.recordLevelCompletion("player@example.com", 99, 5000, 2, true))
                .isInstanceOf(IllegalArgumentException.class);
    }
}
