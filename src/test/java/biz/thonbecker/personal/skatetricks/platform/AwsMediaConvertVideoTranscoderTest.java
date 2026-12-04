package biz.thonbecker.personal.skatetricks.platform;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.mock;

import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;
import software.amazon.awssdk.services.mediaconvert.MediaConvertClient;
import software.amazon.awssdk.services.mediaconvert.model.H264CodecLevel;
import software.amazon.awssdk.services.mediaconvert.model.H264CodecProfile;
import software.amazon.awssdk.services.mediaconvert.model.H264RateControlMode;
import software.amazon.awssdk.services.s3.S3Client;

class AwsMediaConvertVideoTranscoderTest {

    @Test
    void h264SettingsIncludeRequiredQvbrBitrateFields() {
        final var settings = AwsMediaConvertVideoTranscoder.buildH264Settings();

        assertEquals(H264RateControlMode.QVBR, settings.rateControlMode());
        assertEquals(H264CodecProfile.MAIN, settings.codecProfile());
        assertEquals(H264CodecLevel.AUTO, settings.codecLevel());
        assertEquals(5_000_000, settings.maxBitrate());
        assertEquals(7, settings.qvbrSettings().qvbrQualityLevel());
    }

    @Test
    void validatesOutputKeyPrefixAndExtension() {
        final var transcoder = new AwsMediaConvertVideoTranscoder(
                mock(S3Client.class), mock(MediaConvertClient.class), mock(SkatetricksObservability.class));
        ReflectionTestUtils.setField(transcoder, "outputPrefix", "skatetricks/output/");

        assertThat(transcoder.isValidOutputKey("skatetricks/output/job-1/clip.mp4"))
                .isTrue();
        assertThat(transcoder.isValidOutputKey("landscape-plans/user-1/yard.jpg"))
                .isFalse();
        assertThat(transcoder.isValidOutputKey("skatetricks/output/../secret.mp4"))
                .isFalse();
        assertThat(transcoder.isValidOutputKey("skatetricks/output/job-1/file.html"))
                .isFalse();
    }

    @Test
    void validatesMp4FtypMagicHeader() {
        final var validMp4 = new byte[] {0x00, 0x00, 0x00, 0x18, 'f', 't', 'y', 'p', 'i', 's', 'o', 'm'};
        final var htmlPayload = "<html><body>bad</body></html>".getBytes();

        assertThat(AwsMediaConvertVideoTranscoder.isValidMp4Header(validMp4)).isTrue();
        assertThat(AwsMediaConvertVideoTranscoder.isValidMp4Header(htmlPayload)).isFalse();
        assertThat(AwsMediaConvertVideoTranscoder.isValidMp4Header(new byte[] {1, 2, 3}))
                .isFalse();
    }
}
