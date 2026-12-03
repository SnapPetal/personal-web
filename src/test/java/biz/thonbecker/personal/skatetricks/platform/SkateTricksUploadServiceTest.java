package biz.thonbecker.personal.skatetricks.platform;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.net.URI;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.test.util.ReflectionTestUtils;
import software.amazon.awssdk.services.s3.presigner.S3Presigner;
import software.amazon.awssdk.services.s3.presigner.model.PresignedPutObjectRequest;
import software.amazon.awssdk.services.s3.presigner.model.PutObjectPresignRequest;

class SkateTricksUploadServiceTest {

    private S3Presigner presigner;
    private SkateTricksUploadService uploadService;

    @BeforeEach
    void setUp() throws Exception {
        presigner = mock(S3Presigner.class);
        final var presigned = mock(PresignedPutObjectRequest.class);
        when(presigned.url())
                .thenReturn(URI.create("https://s3.example.test/upload").toURL());
        when(presigner.presignPutObject(any(PutObjectPresignRequest.class))).thenReturn(presigned);

        uploadService = new SkateTricksUploadService(presigner);
        ReflectionTestUtils.setField(uploadService, "inputBucket", "test-bucket");
        ReflectionTestUtils.setField(uploadService, "inputPrefix", "skatetricks/input/");
        ReflectionTestUtils.setField(uploadService, "presignDuration", java.time.Duration.ofMinutes(15));
    }

    @Test
    void bindsContentLengthAndDerivesVideoContentTypeFromExtension() {
        final var result = uploadService.createPresignedUpload("kickflip.MOV", 12_345L);

        assertThat(result.contentType()).isEqualTo("video/quicktime");
        assertThat(result.inputKey()).startsWith("skatetricks/input/").endsWith(".mov");

        final var captor = ArgumentCaptor.forClass(PutObjectPresignRequest.class);
        verify(presigner).presignPutObject(captor.capture());
        final var putRequest = captor.getValue().putObjectRequest();
        assertThat(putRequest.contentLength()).isEqualTo(12_345L);
        assertThat(putRequest.contentType()).isEqualTo("video/quicktime");
    }

    @Test
    void rejectsNonVideoExtensionsAndNonPositiveSizes() {
        assertThatThrownBy(() -> uploadService.createPresignedUpload("payload.html", 100L))
                .isInstanceOf(IllegalArgumentException.class);
        assertThatThrownBy(() -> uploadService.createPresignedUpload("vector.svg", 100L))
                .isInstanceOf(IllegalArgumentException.class);
        assertThatThrownBy(() -> uploadService.createPresignedUpload("clip.mp4", 0L))
                .isInstanceOf(IllegalArgumentException.class);
    }
}
