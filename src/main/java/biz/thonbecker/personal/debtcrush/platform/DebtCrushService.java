package biz.thonbecker.personal.debtcrush.platform;

import biz.thonbecker.personal.debtcrush.domain.DebtCrushLevelResult;
import biz.thonbecker.personal.debtcrush.domain.DebtCrushProgress;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class DebtCrushService {

    private static final int MAX_LEVEL_INDEX = 5;
    private static final int MAX_STARS = 3;

    private final DebtCrushProgressRepository progressRepository;
    private final DebtCrushLevelResultRepository levelResultRepository;

    @Transactional(readOnly = true)
    public DebtCrushProgress getProgress(final String userId) {
        final var now = OffsetDateTime.now(ZoneOffset.UTC);
        final var progress =
                progressRepository.findById(userId).orElseGet(() -> new DebtCrushProgressEntity(userId, 0, 0L, now));
        final var levels = levelResultRepository.findByUserIdOrderByLevelIndexAsc(userId).stream()
                .map(DebtCrushService::toDomain)
                .toList();
        return new DebtCrushProgress(
                progress.getUserId(),
                progress.getHighestUnlockedLevel(),
                progress.getTotalDebtCrushed(),
                levels,
                progress.getUpdatedAt());
    }

    @Transactional
    public DebtCrushProgress recordLevelCompletion(
            final String userId, final int levelIndex, final int debtPaid, final int stars, final boolean won) {
        if (levelIndex < 0 || levelIndex > MAX_LEVEL_INDEX) {
            throw new IllegalArgumentException("Invalid level index: " + levelIndex);
        }
        final var sanitizedDebtPaid = Math.max(0, debtPaid);
        final var sanitizedStars = Math.clamp(stars, 0, MAX_STARS);
        final var now = OffsetDateTime.now(ZoneOffset.UTC);

        final var progress =
                progressRepository.findById(userId).orElseGet(() -> new DebtCrushProgressEntity(userId, 0, 0L, now));
        progress.setTotalDebtCrushed(progress.getTotalDebtCrushed() + sanitizedDebtPaid);
        if (won) {
            final var nextUnlocked = Math.min(MAX_LEVEL_INDEX, levelIndex + 1);
            progress.setHighestUnlockedLevel(Math.max(progress.getHighestUnlockedLevel(), nextUnlocked));
        }
        progress.setUpdatedAt(now);
        progressRepository.save(progress);

        final var existingResult = levelResultRepository.findByUserIdAndLevelIndex(userId, levelIndex);
        if (existingResult.isPresent()) {
            final var entity = existingResult.get();
            entity.setBestDebtPaid(Math.max(entity.getBestDebtPaid(), sanitizedDebtPaid));
            entity.setBestStars(Math.max(entity.getBestStars(), sanitizedStars));
            entity.setAttempts(entity.getAttempts() + 1);
            entity.setCompletedAt(now);
            levelResultRepository.save(entity);
        } else {
            levelResultRepository.save(
                    new DebtCrushLevelResultEntity(userId, levelIndex, sanitizedDebtPaid, sanitizedStars, 1, now));
        }

        final List<DebtCrushLevelResult> levels =
                levelResultRepository.findByUserIdOrderByLevelIndexAsc(userId).stream()
                        .map(DebtCrushService::toDomain)
                        .toList();
        return new DebtCrushProgress(
                progress.getUserId(),
                progress.getHighestUnlockedLevel(),
                progress.getTotalDebtCrushed(),
                levels,
                progress.getUpdatedAt());
    }

    private static DebtCrushLevelResult toDomain(final DebtCrushLevelResultEntity entity) {
        return new DebtCrushLevelResult(
                entity.getLevelIndex(),
                entity.getBestDebtPaid(),
                entity.getBestStars(),
                entity.getAttempts(),
                entity.getCompletedAt());
    }
}
