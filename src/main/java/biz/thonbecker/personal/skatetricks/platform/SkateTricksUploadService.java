package biz.thonbecker.personal.skatetricks.platform;

import java.time.Duration;
import java.util.Locale;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import software.amazon.awssdk.services.s3.model.PutObjectRequest;
import software.amazon.awssdk.services.s3.presigner.S3Presigner;
import software.amazon.awssdk.services.s3.presigner.model.PresignedPutObjectRequest;
import software.amazon.awssdk.services.s3.presigner.model.PutObjectPresignRequest;

@Service
public class SkateTricksUploadService {

    private static final Map<String, String> ALLOWED_VIDEO_CONTENT_TYPES = Map.of(
            ".mp4", "video/mp4",
            ".m4v", "video/mp4",
            ".mov", "video/quicktime",
            ".webm", "video/webm",
            ".mkv", "video/x-matroska",
            ".avi", "video/x-msvideo");

    private final S3Presigner s3Presigner;

    @Value("${skatetricks.transcoding.input-bucket:}")
    private String inputBucket;

    @Value("${skatetricks.transcoding.input-prefix:skatetricks/input/}")
    private String inputPrefix;

    @Value("${skatetricks.upload.presign-duration:15m}")
    private Duration presignDuration;

    public SkateTricksUploadService(final S3Presigner s3Presigner) {
        this.s3Presigner = s3Presigner;
    }

    public PresignedUpload createPresignedUpload(final String filename, final long contentLength) {
        if (contentLength <= 0) {
            throw new IllegalArgumentException("Upload size must be positive");
        }
        final var extension = getFileExtension(filename);
        final var normalizedContentType = ALLOWED_VIDEO_CONTENT_TYPES.get(extension);
        if (Objects.isNull(normalizedContentType)) {
            throw new IllegalArgumentException("Unsupported video file extension: " + extension);
        }

        final var key = normalizePrefix(inputPrefix) + UUID.randomUUID() + "/" + sanitizeBaseName(filename) + extension;

        final PresignedPutObjectRequest presignedRequest =
                s3Presigner.presignPutObject(PutObjectPresignRequest.builder()
                        .signatureDuration(presignDuration)
                        .putObjectRequest(PutObjectRequest.builder()
                                .bucket(inputBucket)
                                .key(key)
                                .contentType(normalizedContentType)
                                .contentLength(contentLength)
                                .build())
                        .build());

        return new PresignedUpload(key, presignedRequest.url().toString(), normalizedContentType);
    }

    public record PresignedUpload(String inputKey, String uploadUrl, String contentType) {}

    private static String normalizePrefix(final String prefix) {
        if (Objects.isNull(prefix) || prefix.isBlank()) {
            return "";
        }
        return prefix.endsWith("/") ? prefix : prefix + "/";
    }

    private static String getFileExtension(final String filename) {
        if (Objects.isNull(filename)) {
            return "";
        }
        final var idx = filename.lastIndexOf('.');
        return idx >= 0 ? filename.substring(idx).toLowerCase(Locale.ROOT) : "";
    }

    private static String sanitizeBaseName(final String filename) {
        if (Objects.isNull(filename) || filename.isBlank()) {
            return "upload";
        }
        final var withoutExtension = filename.replaceFirst("\\.[^.]+$", "");
        final var sanitized =
                withoutExtension.replaceAll("[^A-Za-z0-9-_]+", "-").replaceAll("-{2,}", "-");
        return sanitized.isBlank() ? "upload" : sanitized;
    }
}
