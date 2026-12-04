package biz.thonbecker.personal.skatetricks.platform.web;

import biz.thonbecker.personal.shared.api.FixedWindowRateLimiter;
import biz.thonbecker.personal.skatetricks.api.TrickAnalysisResult;
import biz.thonbecker.personal.skatetricks.platform.SkateTricksService;
import biz.thonbecker.personal.skatetricks.platform.SkateTricksUploadService;
import biz.thonbecker.personal.skatetricks.platform.SkatetricksObservability;
import jakarta.annotation.PreDestroy;
import java.security.Principal;
import java.time.Duration;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.RejectedExecutionException;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.ThreadPoolExecutor;
import java.util.concurrent.TimeUnit;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.stereotype.Controller;
import org.springframework.util.unit.DataSize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;

@Controller
@Slf4j
class SkateTricksController {

    private static final int STATUS_TTL_MINUTES = 10;
    private static final int WORKER_THREADS = 2;
    private static final int MAX_QUEUE_DEPTH = 20;
    private static final int MAX_CACHED_VIDEOS = 4;
    private static final long MAX_CACHED_VIDEO_BYTES = 25L * 1024 * 1024;
    private static final int MAX_REQUESTS_PER_WINDOW = 10;
    private static final Duration RATE_LIMIT_WINDOW = Duration.ofMinutes(10);

    private final SkateTricksService skateTricksService;
    private final SkateTricksUploadService uploadService;
    private final SimpMessagingTemplate messagingTemplate;
    private final SkatetricksObservability observability;
    private final FixedWindowRateLimiter uploadRateLimiter =
            new FixedWindowRateLimiter(MAX_REQUESTS_PER_WINDOW, RATE_LIMIT_WINDOW);
    private final FixedWindowRateLimiter analysisRateLimiter =
            new FixedWindowRateLimiter(MAX_REQUESTS_PER_WINDOW, RATE_LIMIT_WINDOW);

    @Value("${skatetricks.upload.max-file-size:500MB}")
    private DataSize maxUploadSize;

    // Small converted videos stay in memory briefly for fast follow-up analysis; playback comes from the CDN URL.
    private final Map<String, byte[]> convertedVideos = new ConcurrentHashMap<>();
    private final Map<String, UploadReservation> uploadReservations = new ConcurrentHashMap<>();
    private final Map<String, ConversionStatus> conversionStatuses = new ConcurrentHashMap<>();
    private final Map<String, AnalysisStatus> analysisStatuses = new ConcurrentHashMap<>();
    private final Map<Long, String> attemptOwners = new ConcurrentHashMap<>();
    private final ScheduledExecutorService cleanupExecutor = Executors.newSingleThreadScheduledExecutor();
    private final ExecutorService conversionExecutor = new ThreadPoolExecutor(
            WORKER_THREADS,
            WORKER_THREADS,
            0L,
            TimeUnit.MILLISECONDS,
            new ArrayBlockingQueue<>(MAX_QUEUE_DEPTH),
            new ThreadPoolExecutor.AbortPolicy());
    private final ExecutorService analysisExecutor = new ThreadPoolExecutor(
            WORKER_THREADS,
            WORKER_THREADS,
            0L,
            TimeUnit.MILLISECONDS,
            new ArrayBlockingQueue<>(MAX_QUEUE_DEPTH),
            new ThreadPoolExecutor.AbortPolicy());

    SkateTricksController(
            SkateTricksService skateTricksService,
            SkateTricksUploadService uploadService,
            SimpMessagingTemplate messagingTemplate,
            SkatetricksObservability observability) {
        this.skateTricksService = skateTricksService;
        this.uploadService = uploadService;
        this.messagingTemplate = messagingTemplate;
        this.observability = observability;
    }

    @GetMapping("/skatetricks")
    public String skateTricksPage() {
        return "skatetricks";
    }

    @Value("${skatetricks.transcoding.output-prefix:skatetricks/output/}")
    private String outputPrefix = "skatetricks/output/";

    @PostMapping("/skatetricks/upload-url")
    public ResponseEntity<UploadUrlResponse> createUploadUrl(
            @RequestBody final UploadUrlRequest request, final Principal principal) {
        final var ownerId = requireOwnerId(principal);
        if (Objects.isNull(ownerId)) {
            return ResponseEntity.status(401).build();
        }
        if (uploadRateLimiter.isLimited(ownerId)) {
            return ResponseEntity.status(429).build();
        }
        if (request == null || isBlank(request.filename()) || request.size() == null || request.size() <= 0) {
            return ResponseEntity.badRequest().build();
        }
        if (request.size() > maxUploadSize.toBytes()) {
            return ResponseEntity.status(413).build();
        }

        final var videoId = UUID.randomUUID().toString();
        final SkateTricksUploadService.PresignedUpload upload;
        try {
            upload = uploadService.createPresignedUpload(request.filename(), request.size());
        } catch (final IllegalArgumentException e) {
            return ResponseEntity.badRequest().build();
        }
        uploadReservations.put(
                videoId, new UploadReservation(ownerId, upload.inputKey(), request.filename(), request.size()));
        scheduleUploadReservationCleanup(videoId);

        return ResponseEntity.ok(
                new UploadUrlResponse(videoId, upload.inputKey(), upload.uploadUrl(), upload.contentType()));
    }

    @PostMapping("/skatetricks/convert")
    public ResponseEntity<ConvertResponse> startConversion(
            @RequestBody final ConvertStartRequest request, final Principal principal) {
        final var ownerId = requireOwnerId(principal);
        if (Objects.isNull(ownerId)) {
            return ResponseEntity.status(401).build();
        }
        if (request == null
                || isBlank(request.videoId())
                || isBlank(request.inputKey())
                || isBlank(request.filename())
                || isBlank(request.sessionId())) {
            return ResponseEntity.badRequest().build();
        }

        final var reservation = uploadReservations.get(request.videoId());
        if (Objects.isNull(reservation)
                || !Objects.equals(reservation.ownerId(), ownerId)
                || !reservation.inputKey().equals(request.inputKey())) {
            return ResponseEntity.notFound().build();
        }

        conversionStatuses.put(
                request.videoId(), new ConversionStatus(ownerId, "pending", 0, null, null, null, null));

        try {
            conversionExecutor.submit(() -> processVideoConversion(
                    ownerId, request.videoId(), request.sessionId(), request.inputKey(), request.filename()));
        } catch (RejectedExecutionException e) {
            conversionStatuses.remove(request.videoId());
            return ResponseEntity.status(429).build();
        }

        return ResponseEntity.accepted().body(new ConvertResponse(request.videoId(), 0, "pending"));
    }

    private void processVideoConversion(
            final String ownerId, String videoId, String sessionId, String inputKey, String filename) {
        final var scope = observability.start("controller.upload_conversion");
        try {
            updateConversionStatus(ownerId, videoId, sessionId, "converting", 10, null, null, null);

            log.info(
                    "event=upload_conversion_started videoId={} sessionId={} inputKey={}",
                    videoId,
                    sessionId,
                    inputKey);
            var transcodedVideo = skateTricksService.transcodeUploadedVideo(inputKey, filename);
            byte[] mp4Data = transcodedVideo.mp4Data();
            observability.recordPayloadSize("converted_video", mp4Data.length, "source", "upload");

            if (mp4Data.length <= MAX_CACHED_VIDEO_BYTES && convertedVideos.size() < MAX_CACHED_VIDEOS) {
                convertedVideos.put(videoId, mp4Data);
            }
            uploadReservations.remove(videoId);

            cleanupExecutor.schedule(
                    () -> {
                        convertedVideos.remove(videoId);
                        conversionStatuses.remove(videoId);
                        log.debug("Cleaned up converted video: {}", videoId);
                    },
                    STATUS_TTL_MINUTES,
                    TimeUnit.MINUTES);

            updateConversionStatus(
                    ownerId,
                    videoId,
                    sessionId,
                    "complete",
                    100,
                    (long) mp4Data.length,
                    transcodedVideo.videoUrl(),
                    transcodedVideo.outputKey());
            observability.incrementStage("upload_conversion", "success");
            observability.success(scope, "source", "upload");
        } catch (Exception e) {
            log.error("event=upload_conversion_failed videoId={} sessionId={}", videoId, sessionId, e);
            String error = buildConversionErrorMessage(e);
            conversionStatuses.put(videoId, new ConversionStatus(ownerId, "error", 0, null, error, null, null));
            updateConversionStatus(ownerId, videoId, sessionId, "error", 0, null, null, null, error);
            scheduleConversionStatusCleanup(videoId);
            observability.incrementStage("upload_conversion", "failure");
            observability.failure(scope, e, "source", "upload");
        }
    }

    private void scheduleUploadReservationCleanup(String videoId) {
        cleanupExecutor.schedule(
                () -> {
                    uploadReservations.remove(videoId);
                    log.debug("Cleaned up upload reservation: {}", videoId);
                },
                STATUS_TTL_MINUTES,
                TimeUnit.MINUTES);
    }

    private void scheduleConversionStatusCleanup(String videoId) {
        cleanupExecutor.schedule(
                () -> {
                    conversionStatuses.remove(videoId);
                    log.debug("Cleaned up conversion status: {}", videoId);
                },
                STATUS_TTL_MINUTES,
                TimeUnit.MINUTES);
    }

    private void updateConversionStatus(
            final String ownerId,
            String videoId,
            String sessionId,
            String status,
            int progress,
            Long size,
            String videoUrl,
            String outputKey) {
        updateConversionStatus(ownerId, videoId, sessionId, status, progress, size, videoUrl, outputKey, null);
    }

    private void updateConversionStatus(
            final String ownerId,
            String videoId,
            String sessionId,
            String status,
            int progress,
            Long size,
            String videoUrl,
            String outputKey,
            String error) {
        ConversionStatus convStatus = new ConversionStatus(ownerId, status, progress, size, error, videoUrl, outputKey);
        conversionStatuses.put(videoId, convStatus);

        ConversionStatusUpdate update =
                new ConversionStatusUpdate(videoId, status, progress, size, videoUrl, outputKey, error);
        messagingTemplate.convertAndSend("/topic/skatetricks/conversion/" + sessionId, update);
    }

    @GetMapping("/skatetricks/convert/{videoId}/status")
    public ResponseEntity<ConversionStatusUpdate> getConversionStatus(
            @PathVariable final String videoId, final Principal principal) {
        final var ownerId = requireOwnerId(principal);
        if (Objects.isNull(ownerId)) {
            return ResponseEntity.status(401).build();
        }
        final var status = conversionStatuses.get(videoId);
        if (Objects.isNull(status) || !Objects.equals(status.ownerId(), ownerId)) {
            return ResponseEntity.notFound().build();
        }
        return ResponseEntity.ok(new ConversionStatusUpdate(
                videoId,
                status.status(),
                status.progress(),
                status.size(),
                status.videoUrl(),
                status.outputKey(),
                status.error()));
    }

    @PostMapping("/skatetricks/analyze/{videoId}")
    public ResponseEntity<AnalysisResponse> analyzeVideo(
            @PathVariable final String videoId, @RequestBody final AnalyzeRequest request, final Principal principal) {
        final var enrichedRequest =
                new AnalyzeRequest(request != null ? request.sessionId() : null, videoId, null, null);
        return analyzeVideo(enrichedRequest, principal);
    }

    @PostMapping("/skatetricks/analyze")
    public ResponseEntity<AnalysisResponse> analyzeVideo(
            @RequestBody final AnalyzeRequest request, final Principal principal) {
        final var ownerId = requireOwnerId(principal);
        if (Objects.isNull(ownerId)) {
            return ResponseEntity.status(401).build();
        }
        if (analysisRateLimiter.isLimited(ownerId)) {
            return ResponseEntity.status(429).build();
        }
        if (request == null || isBlank(request.sessionId())) {
            return ResponseEntity.badRequest().build();
        }

        final var analysisSource = resolveAnalysisSource(request, ownerId);
        if (Objects.isNull(analysisSource)) {
            return ResponseEntity.notFound().build();
        }

        final var analysisId = UUID.randomUUID().toString();
        analysisStatuses.put(analysisId, new AnalysisStatus(ownerId, "pending", null, null));

        try {
            analysisExecutor.submit(() -> processAnalysis(
                    ownerId, analysisId, request.sessionId(), analysisSource.videoData(), analysisSource.outputKey()));
        } catch (RejectedExecutionException e) {
            analysisStatuses.remove(analysisId);
            return ResponseEntity.status(429).build();
        }

        return ResponseEntity.accepted().body(new AnalysisResponse(analysisId, "pending"));
    }

    private void processAnalysis(
            final String ownerId, String analysisId, String sessionId, byte[] videoData, String outputKey) {
        final var scope = observability.start("controller.analysis");
        try {
            analysisStatuses.put(analysisId, new AnalysisStatus(ownerId, "processing", null, null));
            log.info(
                    "event=analysis_started analysisId={} sessionId={} mode={} outputKey={}",
                    analysisId,
                    sessionId,
                    videoData != null ? "memory" : "cdn",
                    outputKey);
            TrickAnalysisResult result = videoData != null
                    ? skateTricksService.analyzeConvertedVideo(sessionId, videoData)
                    : skateTricksService.analyzeConvertedVideo(sessionId, outputKey);
            if (Objects.nonNull(result.attemptId())) {
                attemptOwners.put(result.attemptId(), ownerId);
                cleanupExecutor.schedule(
                        () -> attemptOwners.remove(result.attemptId()), STATUS_TTL_MINUTES, TimeUnit.MINUTES);
            }
            analysisStatuses.put(analysisId, new AnalysisStatus(ownerId, "complete", result, null));
            observability.incrementStage(
                    "analysis", "success", "trick", result.trick().name());
            observability.success(scope, "mode", videoData != null ? "memory" : "cdn");

            cleanupExecutor.schedule(
                    () -> {
                        analysisStatuses.remove(analysisId);
                        log.debug("Cleaned up analysis result: {}", analysisId);
                    },
                    STATUS_TTL_MINUTES,
                    TimeUnit.MINUTES);
        } catch (Exception e) {
            log.error(
                    "event=analysis_failed analysisId={} sessionId={} outputKey={}",
                    analysisId,
                    sessionId,
                    outputKey,
                    e);
            analysisStatuses.put(analysisId, new AnalysisStatus(ownerId, "error", null, "Video analysis failed."));
            scheduleAnalysisStatusCleanup(analysisId);
            observability.incrementStage("analysis", "failure");
            observability.failure(scope, e, "mode", videoData != null ? "memory" : "cdn");
        }
    }

    private AnalysisSource resolveAnalysisSource(final AnalyzeRequest request, final String ownerId) {
        if (isBlank(request.videoId())) {
            return null;
        }
        final var conversionStatus = conversionStatuses.get(request.videoId());
        if (Objects.isNull(conversionStatus) || !Objects.equals(conversionStatus.ownerId(), ownerId)) {
            return null;
        }
        final var videoData = convertedVideos.get(request.videoId());
        final var outputKey = conversionStatus.outputKey();
        if (Objects.isNull(videoData) && !isValidOutputKey(outputKey)) {
            return null;
        }
        return new AnalysisSource(videoData, isValidOutputKey(outputKey) ? outputKey : null);
    }

    private boolean isValidOutputKey(final String outputKey) {
        if (isBlank(outputKey) || outputKey.contains("..") || outputKey.contains("\\")) {
            return false;
        }
        final var normalizedPrefix = outputPrefix.endsWith("/") ? outputPrefix : outputPrefix + "/";
        return outputKey.startsWith(normalizedPrefix)
                && outputKey.toLowerCase(java.util.Locale.ROOT).endsWith(".mp4");
    }

    private static String buildConversionErrorMessage(Exception e) {
        Throwable root = rootCause(e);
        String message = root.getMessage();
        if (message != null && message.contains("MediaConvert")) {
            return "Video transcoding failed while converting the uploaded clip.";
        }
        if (message != null && message.contains("Video conversion failed:")) {
            return "Video conversion failed while preparing the clip for analysis.";
        }
        return "Video upload failed while preparing the clip for analysis.";
    }

    private static Throwable rootCause(Throwable throwable) {
        Throwable current = throwable;
        while (current.getCause() != null && current.getCause() != current) {
            current = current.getCause();
        }
        return current;
    }

    private void scheduleAnalysisStatusCleanup(String analysisId) {
        cleanupExecutor.schedule(
                () -> {
                    analysisStatuses.remove(analysisId);
                    log.debug("Cleaned up analysis status: {}", analysisId);
                },
                STATUS_TTL_MINUTES,
                TimeUnit.MINUTES);
    }

    @GetMapping("/skatetricks/analyze/{analysisId}/status")
    public ResponseEntity<AnalysisStatusResponse> getAnalysisStatus(
            @PathVariable final String analysisId, final Principal principal) {
        final var ownerId = requireOwnerId(principal);
        if (Objects.isNull(ownerId)) {
            return ResponseEntity.status(401).build();
        }
        final var status = analysisStatuses.get(analysisId);
        if (Objects.isNull(status) || !Objects.equals(status.ownerId(), ownerId)) {
            return ResponseEntity.notFound().build();
        }
        return ResponseEntity.ok(new AnalysisStatusResponse(status.status(), status.result(), status.error()));
    }

    @PostMapping("/skatetricks/attempts/{id}/verify")
    public ResponseEntity<?> verifyAttempt(
            @PathVariable final Long id,
            @RequestBody(required = false) final VerifyRequest request,
            final Principal principal) {
        final var ownerId = requireOwnerId(principal);
        if (Objects.isNull(ownerId)) {
            return ResponseEntity.status(401).build();
        }
        final var recordedOwner = attemptOwners.get(id);
        if (Objects.nonNull(recordedOwner) && !Objects.equals(recordedOwner, ownerId)) {
            return ResponseEntity.status(403).body(Map.of("error", "Not authorized to verify this attempt"));
        }
        try {
            final var corrected = Objects.nonNull(request) ? request.correctedTrickName() : null;
            skateTricksService.verifyAttempt(id, corrected);
            return ResponseEntity.ok().build();
        } catch (final IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        } catch (final Exception e) {
            log.error("Failed to verify attempt {}", id, e);
            return ResponseEntity.status(500).body(Map.of("error", "Failed to verify attempt"));
        }
    }

    record UploadUrlRequest(String filename, String contentType, Long size) {}

    record UploadUrlResponse(String videoId, String inputKey, String uploadUrl, String contentType) {}

    record ConvertStartRequest(String videoId, String sessionId, String inputKey, String filename) {}

    record AnalyzeRequest(String sessionId, String videoId, String outputKey, String videoUrl) {}

    record ConvertResponse(String videoId, long size, String status) {}

    record UploadReservation(String ownerId, String inputKey, String filename, long size) {}

    record ConversionStatus(
            String ownerId, String status, int progress, Long size, String error, String videoUrl, String outputKey) {}

    record ConversionStatusUpdate(
            String videoId, String status, int progress, Long size, String videoUrl, String outputKey, String error) {}

    record AnalysisResponse(String analysisId, String status) {}

    record AnalysisStatus(String ownerId, String status, TrickAnalysisResult result, String error) {}

    record AnalysisStatusResponse(String status, TrickAnalysisResult result, String error) {}

    record AnalysisSource(byte[] videoData, String outputKey) {}

    record VerifyRequest(String correctedTrickName) {}

    @PreDestroy
    void shutdownExecutors() {
        conversionExecutor.shutdown();
        analysisExecutor.shutdown();
        cleanupExecutor.shutdown();
    }

    private static String requireOwnerId(final Principal principal) {
        if (Objects.isNull(principal) || isBlank(principal.getName())) {
            return null;
        }
        return principal.getName();
    }

    private static boolean isBlank(String value) {
        return value == null || value.isBlank();
    }
}
