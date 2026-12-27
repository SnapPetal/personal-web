package biz.thonbecker.personal.debtcrush.platform;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DebtCrushLevelResultRepository extends JpaRepository<DebtCrushLevelResultEntity, Long> {

    List<DebtCrushLevelResultEntity> findByUserIdOrderByLevelIndexAsc(String userId);

    Optional<DebtCrushLevelResultEntity> findByUserIdAndLevelIndex(String userId, int levelIndex);
}
