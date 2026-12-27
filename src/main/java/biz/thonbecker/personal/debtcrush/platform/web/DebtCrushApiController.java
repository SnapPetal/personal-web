package biz.thonbecker.personal.debtcrush.platform.web;

import biz.thonbecker.personal.debtcrush.domain.DebtCrushProgress;
import biz.thonbecker.personal.debtcrush.platform.DebtCrushService;
import java.util.Objects;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/debtcrush")
@RequiredArgsConstructor
public class DebtCrushApiController {

    private final DebtCrushService debtCrushService;

    @GetMapping("/progress")
    public ResponseEntity<DebtCrushProgress> getProgress(final Authentication authentication) {
        if (Objects.isNull(authentication) || !authentication.isAuthenticated()) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).build();
        }
        return ResponseEntity.ok(debtCrushService.getProgress(authentication.getName()));
    }

    @PutMapping("/progress/levels/{levelIndex}")
    public ResponseEntity<DebtCrushProgress> saveLevelResult(
            @PathVariable final int levelIndex,
            @RequestBody final DebtCrushLevelSaveRequest request,
            final Authentication authentication) {
        if (Objects.isNull(authentication) || !authentication.isAuthenticated()) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).build();
        }
        try {
            final var updated = debtCrushService.recordLevelCompletion(
                    authentication.getName(), levelIndex, request.debtPaid(), request.stars(), request.won());
            return ResponseEntity.ok(updated);
        } catch (final IllegalArgumentException exception) {
            return ResponseEntity.badRequest().build();
        }
    }
}
