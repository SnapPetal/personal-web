package biz.thonbecker.personal.debtcrush.platform;

import org.springframework.data.jpa.repository.JpaRepository;

public interface DebtCrushProgressRepository extends JpaRepository<DebtCrushProgressEntity, String> {}
