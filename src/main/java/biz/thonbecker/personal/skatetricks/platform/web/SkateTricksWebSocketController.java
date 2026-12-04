package biz.thonbecker.personal.skatetricks.platform.web;

import biz.thonbecker.personal.shared.api.FixedWindowRateLimiter;
import biz.thonbecker.personal.skatetricks.api.TrickAnalysisResult;
import biz.thonbecker.personal.skatetricks.platform.SkateTricksService;
import java.security.Principal;
import java.time.Duration;
import java.util.List;
import java.util.Objects;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.messaging.handler.annotation.MessageMapping;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.stereotype.Controller;

@Controller
@Slf4j
class SkateTricksWebSocketController {

    private static final int DEFAULT_MAX_FRAMES = 24;
    private static final int MAX_REQUESTS_PER_WINDOW = 10;
    private static final Duration RATE_LIMIT_WINDOW = Duration.ofMinutes(10);

    private final SkateTricksService skateTricksService;
    private final SimpMessagingTemplate messagingTemplate;
    private final FixedWindowRateLimiter rateLimiter =
            new FixedWindowRateLimiter(MAX_REQUESTS_PER_WINDOW, RATE_LIMIT_WINDOW);

    @Value("${skatetricks.analysis.max-frames:" + DEFAULT_MAX_FRAMES + "}")
    private int maxFrames = DEFAULT_MAX_FRAMES;

    SkateTricksWebSocketController(SkateTricksService skateTricksService, SimpMessagingTemplate messagingTemplate) {
        this.skateTricksService = skateTricksService;
        this.messagingTemplate = messagingTemplate;
    }

    @MessageMapping("/skatetricks/analyze")
    public void analyzeFrames(final FrameAnalysisRequest request, final Principal principal) {
        if (Objects.isNull(principal)
                || Objects.isNull(principal.getName())
                || principal.getName().isBlank()) {
            return;
        }
        if (Objects.isNull(request)
                || Objects.isNull(request.sessionId())
                || request.sessionId().isBlank()
                || Objects.isNull(request.frames())
                || request.frames().isEmpty()) {
            return;
        }
        if (request.frames().size() > maxFrames) {
            messagingTemplate.convertAndSend(
                    "/topic/skatetricks/error/" + request.sessionId(),
                    "Too many frames submitted (maximum " + maxFrames + ").");
            return;
        }
        if (rateLimiter.isLimited(principal.getName())) {
            messagingTemplate.convertAndSend(
                    "/topic/skatetricks/error/" + request.sessionId(),
                    "Too many analysis requests. Please wait a few minutes and try again.");
            return;
        }

        log.info("Received {} frames for session {}", request.frames().size(), request.sessionId());

        try {
            final TrickAnalysisResult result = skateTricksService.analyzeFrames(request.sessionId(), request.frames());
            messagingTemplate.convertAndSend("/topic/skatetricks/result/" + request.sessionId(), result);
        } catch (final Exception e) {
            log.error("Error analyzing frames for session {}", request.sessionId(), e);
            messagingTemplate.convertAndSend(
                    "/topic/skatetricks/error/" + request.sessionId(), "Analysis failed. Please try again.");
        }
    }

    record FrameAnalysisRequest(String sessionId, List<String> frames) {}
}
