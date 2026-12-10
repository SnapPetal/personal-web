package biz.thonbecker.personal.landscape.platform.service;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.util.Base64;
import java.util.List;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import software.amazon.awssdk.core.SdkBytes;
import software.amazon.awssdk.services.bedrockruntime.BedrockRuntimeClient;
import software.amazon.awssdk.services.bedrockruntime.model.ContentBlock;
import software.amazon.awssdk.services.bedrockruntime.model.ConversationRole;
import software.amazon.awssdk.services.bedrockruntime.model.ConverseOutput;
import software.amazon.awssdk.services.bedrockruntime.model.ConverseRequest;
import software.amazon.awssdk.services.bedrockruntime.model.ConverseResponse;
import software.amazon.awssdk.services.bedrockruntime.model.ImageBlock;
import software.amazon.awssdk.services.bedrockruntime.model.ImageFormat;
import software.amazon.awssdk.services.bedrockruntime.model.ImageSource;
import software.amazon.awssdk.services.bedrockruntime.model.Message;
import software.amazon.awssdk.services.bedrockruntime.model.StopReason;

class LandscapeImageGenerationServiceTest {

    private static final String MODEL_ID = "us.amazon.nova-2-omni-v1:0";
    private static final byte[] PNG_IMAGE = {(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00};

    private BedrockRuntimeClient bedrockRuntimeClient;
    private LandscapeImageGenerationService service;

    @BeforeEach
    void setUp() {
        bedrockRuntimeClient = mock(BedrockRuntimeClient.class);
        service = new LandscapeImageGenerationService(bedrockRuntimeClient, MODEL_ID);
    }

    @Test
    void sendsNova2OmniConverseRequestAndExtractsGeneratedImage() {
        final var generatedBytes = new byte[] {(byte) 0x89, 0x50, 0x4E, 0x47, 0x01, 0x02, 0x03};
        final var response = ConverseResponse.builder()
                .stopReason(StopReason.END_TURN)
                .output(ConverseOutput.fromMessage(Message.builder()
                        .role(ConversationRole.ASSISTANT)
                        .content(
                                ContentBlock.fromText("Edited seasonal preview"),
                                ContentBlock.fromImage(ImageBlock.builder()
                                        .format(ImageFormat.PNG)
                                        .source(ImageSource.fromBytes(SdkBytes.fromByteArray(generatedBytes)))
                                        .build()))
                        .build()))
                .build();
        when(bedrockRuntimeClient.converse(any(ConverseRequest.class))).thenReturn(response);

        final var result = service.generateSeasonalImage(
                PNG_IMAGE,
                "Spring",
                List.of(new LandscapeImageGenerationService.PlantPlacementPrompt("ACRU", "Red maple", 34.5, 62.0)));

        assertEquals(Base64.getEncoder().encodeToString(generatedBytes), result);

        final var captor = ArgumentCaptor.forClass(ConverseRequest.class);
        verify(bedrockRuntimeClient).converse(captor.capture());

        final var request = captor.getValue();
        assertEquals(MODEL_ID, request.modelId());
        assertEquals(4096, request.inferenceConfig().maxTokens());
        assertEquals(1, request.messages().size());

        final var message = request.messages().get(0);
        assertEquals(ConversationRole.USER, message.role());
        assertEquals(2, message.content().size());

        final var imageBlock = message.content().get(0).image();
        assertNotNull(imageBlock);
        assertEquals(ImageFormat.PNG, imageBlock.format());
        assertArrayEquals(PNG_IMAGE, imageBlock.source().bytes().asByteArray());

        final var prompt = message.content().get(1).text();
        assertTrue(prompt.contains("Add Red maple (ACRU)"));
        assertTrue(prompt.contains("x=34.5%"));
        assertTrue(prompt.contains("y=62.0%"));
    }

    @Test
    void convertsNonPngGeneratedImageToPngBase64() throws Exception {
        final var bufferedImage = new BufferedImage(4, 4, BufferedImage.TYPE_INT_RGB);
        final var jpegOut = new ByteArrayOutputStream();
        ImageIO.write(bufferedImage, "jpg", jpegOut);

        final var response = ConverseResponse.builder()
                .stopReason(StopReason.END_TURN)
                .output(ConverseOutput.fromMessage(Message.builder()
                        .role(ConversationRole.ASSISTANT)
                        .content(ContentBlock.fromImage(ImageBlock.builder()
                                .format(ImageFormat.JPEG)
                                .source(ImageSource.fromBytes(SdkBytes.fromByteArray(jpegOut.toByteArray())))
                                .build()))
                        .build()))
                .build();
        when(bedrockRuntimeClient.converse(any(ConverseRequest.class))).thenReturn(response);

        final var result = service.generateSeasonalImage(PNG_IMAGE, "Fall", List.of());

        assertNotNull(result);
        final var decoded = Base64.getDecoder().decode(result);
        assertEquals((byte) 0x89, decoded[0]);
        assertEquals((byte) 0x50, decoded[1]);
        assertEquals((byte) 0x4E, decoded[2]);
        assertEquals((byte) 0x47, decoded[3]);
        assertNotNull(ImageIO.read(new ByteArrayInputStream(decoded)));
    }

    @Test
    void skipsRequestWhenBedrockClientIsNull() {
        final var serviceWithoutClient = new LandscapeImageGenerationService(null, MODEL_ID);

        final var result = serviceWithoutClient.generateSeasonalImage(PNG_IMAGE, "Spring", List.of());

        assertNull(result);
    }

    @Test
    void returnsNullWhenResponseContainsNoImageBlocks() {
        final var response = ConverseResponse.builder()
                .stopReason(StopReason.END_TURN)
                .output(ConverseOutput.fromMessage(Message.builder()
                        .role(ConversationRole.ASSISTANT)
                        .content(ContentBlock.fromText("No image generated"))
                        .build()))
                .build();
        when(bedrockRuntimeClient.converse(any(ConverseRequest.class))).thenReturn(response);

        final var result = service.generateSeasonalImage(PNG_IMAGE, "Summer", List.of());

        assertNull(result);
    }

    @Test
    void returnsNullWhenGenerationIsFiltered() {
        final var response = ConverseResponse.builder()
                .stopReason(StopReason.CONTENT_FILTERED)
                .output(ConverseOutput.fromMessage(Message.builder()
                        .role(ConversationRole.ASSISTANT)
                        .content(ContentBlock.fromImage(ImageBlock.builder()
                                .format(ImageFormat.PNG)
                                .source(ImageSource.fromBytes(SdkBytes.fromByteArray(PNG_IMAGE)))
                                .build()))
                        .build()))
                .build();
        when(bedrockRuntimeClient.converse(any(ConverseRequest.class))).thenReturn(response);

        final var result = service.generateSeasonalImage(PNG_IMAGE, "Winter", List.of());

        assertNull(result);
    }

    @Test
    void handlesExceptionGracefully() {
        when(bedrockRuntimeClient.converse(any(ConverseRequest.class)))
                .thenThrow(new RuntimeException("Bedrock unavailable"));

        final var result = service.generateSeasonalImage(PNG_IMAGE, "Winter", List.of());

        assertNull(result);
    }
}
