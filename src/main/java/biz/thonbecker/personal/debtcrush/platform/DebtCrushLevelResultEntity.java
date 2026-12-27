package biz.thonbecker.personal.debtcrush.platform;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.OffsetDateTime;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "level_results", schema = "debtcrush")
@Getter
@Setter
@NoArgsConstructor
public class DebtCrushLevelResultEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id", nullable = false)
    private String userId;

    @Column(name = "level_index", nullable = false)
    private int levelIndex;

    @Column(name = "best_debt_paid", nullable = false)
    private int bestDebtPaid;

    @Column(name = "best_stars", nullable = false)
    private int bestStars;

    @Column(name = "attempts", nullable = false)
    private int attempts;

    @Column(name = "completed_at", nullable = false)
    private OffsetDateTime completedAt;

    public DebtCrushLevelResultEntity(
            final String userId,
            final int levelIndex,
            final int bestDebtPaid,
            final int bestStars,
            final int attempts,
            final OffsetDateTime completedAt) {
        this.userId = userId;
        this.levelIndex = levelIndex;
        this.bestDebtPaid = bestDebtPaid;
        this.bestStars = bestStars;
        this.attempts = attempts;
        this.completedAt = completedAt;
    }
}
