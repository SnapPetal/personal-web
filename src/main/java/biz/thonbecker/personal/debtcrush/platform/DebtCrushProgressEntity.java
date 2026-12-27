package biz.thonbecker.personal.debtcrush.platform;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.OffsetDateTime;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "player_progress", schema = "debtcrush")
@Getter
@Setter
@NoArgsConstructor
public class DebtCrushProgressEntity {

    @Id
    @Column(name = "user_id", nullable = false)
    private String userId;

    @Column(name = "highest_unlocked_level", nullable = false)
    private int highestUnlockedLevel;

    @Column(name = "total_debt_crushed", nullable = false)
    private long totalDebtCrushed;

    @Column(name = "updated_at", nullable = false)
    private OffsetDateTime updatedAt;

    public DebtCrushProgressEntity(
            final String userId,
            final int highestUnlockedLevel,
            final long totalDebtCrushed,
            final OffsetDateTime updatedAt) {
        this.userId = userId;
        this.highestUnlockedLevel = highestUnlockedLevel;
        this.totalDebtCrushed = totalDebtCrushed;
        this.updatedAt = updatedAt;
    }
}
