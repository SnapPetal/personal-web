package biz.thonbecker.personal.landscape.platform.service;

import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.util.Base64;
import java.util.List;
import java.util.Objects;
import javax.imageio.ImageIO;
import lombok.extern.slf4j.Slf4j;
import org.jspecify.annotations.Nullable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import software.amazon.awssdk.core.SdkBytes;
import software.amazon.awssdk.services.bedrockruntime.BedrockRuntimeClient;
import software.amazon.awssdk.services.bedrockruntime.model.ContentBlock;
import software.amazon.awssdk.services.bedrockruntime.model.ConversationRole;
import software.amazon.awssdk.services.bedrockruntime.model.ConverseRequest;
import software.amazon.awssdk.services.bedrockruntime.model.ImageBlock;
import software.amazon.awssdk.services.bedrockruntime.model.ImageFormat;
import software.amazon.awssdk.services.bedrockruntime.model.ImageSource;
import software.amazon.awssdk.services.bedrockruntime.model.InferenceConfiguration;
import software.amazon.awssdk.services.bedrockruntime.model.Message;
import software.amazon.awssdk.services.bedrockruntime.model.StopReason;

/**
 * Service for generating seasonal landscape images using Amazon Nova 2 Omni via the AWS Bedrock Converse API.
 */
@Service
@Slf4j
public class LandscapeImageGenerationService {

    private static final String DEFAULT_MODEL_ID = "us.amazon.nova-2-omni-v1:0";
    private static final int MAX_PIXELS = 4_194_304;
    private static final int MAX_TOKENS = 4096;

    private final BedrockRuntimeClient bedrockRuntimeClient;
    private final String modelId;

    @Autowired
    public LandscapeImageGenerationService(
            @Nullable final BedrockRuntimeClient bedrockRuntimeClient,
            @Value("${landscape.image-generation.model:" + DEFAULT_MODEL_ID + "}") final String modelId) {
        this.bedrockRuntimeClient = bedrockRuntimeClient;
        this.modelId = modelId;
    }

    /**
     * Generates a seasonal variation by editing the original landscape image while preserving its structure.
     *
     * @param landscapeImageData Original landscape image bytes
     * @param season Season name (Spring, Summer, Fall, Winter)
     * @param placements Plant placement instructions with normalized image coordinates
     * @return Base64-encoded generated PNG image, or null if generation fails
     */
    public String generateSeasonalImage(
            final byte[] landscapeImageData, final String season, final List<PlantPlacementPrompt> placements) {

        try {
            if (Objects.isNull(bedrockRuntimeClient)) {
                log.warn(
                        "Skipping {} landscape image generation because BedrockRuntimeClient is not configured",
                        season);
                return null;
            }

            log.info("Generating {} landscape image with Amazon Nova 2 Omni ({})", season, modelId);

            final var resizedData = resizeIfNeeded(landscapeImageData);
            final var imageFormat = detectImageFormat(resizedData);
            final var prompt = buildSeasonalEditPrompt(season, placements);

            final var imageBlock = ContentBlock.fromImage(ImageBlock.builder()
                    .format(imageFormat)
                    .source(ImageSource.fromBytes(SdkBytes.fromByteArray(resizedData)))
                    .build());
            final var textBlock = ContentBlock.fromText(prompt);
            final var userMessage = Message.builder()
                    .role(ConversationRole.USER)
                    .content(imageBlock, textBlock)
                    .build();

            final var request = ConverseRequest.builder()
                    .modelId(modelId)
                    .messages(userMessage)
                    .inferenceConfig(InferenceConfiguration.builder()
                            .maxTokens(MAX_TOKENS)
                            .build())
                    .build();

            final var response = bedrockRuntimeClient.converse(request);
            if (Objects.isNull(response)) {
                log.warn("Amazon Nova 2 Omni returned null response for {}", season);
                return null;
            }

            final var stopReason = response.stopReason();
            if (StopReason.CONTENT_FILTERED.equals(stopReason) || StopReason.GUARDRAIL_INTERVENED.equals(stopReason)) {
                log.warn("Amazon Nova 2 Omni stopped {} image generation: {}", season, stopReason);
                return null;
            }

            if (Objects.isNull(response.output())
                    || Objects.isNull(response.output().message())) {
                log.warn("Amazon Nova 2 Omni returned no output message for {}", season);
                return null;
            }

            for (final var block : response.output().message().content()) {
                final var generatedImage = block.image();
                if (Objects.nonNull(generatedImage)
                        && Objects.nonNull(generatedImage.source())
                        && Objects.nonNull(generatedImage.source().bytes())) {
                    final var generatedBytes = generatedImage.source().bytes().asByteArray();
                    if (generatedBytes.length > 0) {
                        final var pngBytes = toPngBytes(generatedBytes, generatedImage.format());
                        log.info("Successfully generated {} landscape image", season);
                        return Base64.getEncoder().encodeToString(pngBytes);
                    }
                }
            }

            log.warn("Amazon Nova 2 Omni returned no image content block for {}", season);
            return null;

        } catch (final Exception e) {
            log.error("Failed to generate {} landscape image: {}", season, e.getMessage(), e);
            return null;
        }
    }

    /**
     * Resizes input images to stay within the generation model's supported image size.
     */
    private byte[] resizeIfNeeded(final byte[] imageData) {
        try {
            final var original = ImageIO.read(new ByteArrayInputStream(imageData));
            if (Objects.isNull(original)) {
                return imageData;
            }

            final long pixels = (long) original.getWidth() * original.getHeight();
            if (pixels <= MAX_PIXELS) {
                return imageData;
            }

            final var scaleFactor = Math.sqrt((double) MAX_PIXELS / pixels);
            final var newWidth = (int) (original.getWidth() * scaleFactor);
            final var newHeight = (int) (original.getHeight() * scaleFactor);

            log.info(
                    "Resizing image from {}x{} ({} pixels) to {}x{} for Amazon Nova 2 Omni",
                    original.getWidth(),
                    original.getHeight(),
                    pixels,
                    newWidth,
                    newHeight);

            final var resized = new BufferedImage(newWidth, newHeight, BufferedImage.TYPE_INT_RGB);
            final var g = resized.createGraphics();
            g.drawImage(original, 0, 0, newWidth, newHeight, null);
            g.dispose();

            final var baos = new ByteArrayOutputStream();
            ImageIO.write(resized, "jpg", baos);
            return baos.toByteArray();

        } catch (final Exception e) {
            log.warn("Failed to resize image, sending original: {}", e.getMessage());
            return imageData;
        }
    }

    private ImageFormat detectImageFormat(final byte[] imageData) {
        if (Objects.nonNull(imageData)) {
            if (imageData.length >= 4
                    && imageData[0] == (byte) 0x89
                    && imageData[1] == 0x50
                    && imageData[2] == 0x4E
                    && imageData[3] == 0x47) {
                return ImageFormat.PNG;
            }
            if (imageData.length >= 3
                    && imageData[0] == (byte) 0xFF
                    && imageData[1] == (byte) 0xD8
                    && imageData[2] == (byte) 0xFF) {
                return ImageFormat.JPEG;
            }
            if (imageData.length >= 4
                    && imageData[0] == 0x47
                    && imageData[1] == 0x49
                    && imageData[2] == 0x46
                    && imageData[3] == 0x38) {
                return ImageFormat.GIF;
            }
            if (imageData.length >= 12
                    && imageData[0] == 0x52
                    && imageData[1] == 0x49
                    && imageData[2] == 0x46
                    && imageData[3] == 0x46
                    && imageData[8] == 0x57
                    && imageData[9] == 0x45
                    && imageData[10] == 0x42
                    && imageData[11] == 0x50) {
                return ImageFormat.WEBP;
            }
        }
        return ImageFormat.JPEG;
    }

    private byte[] toPngBytes(final byte[] imageBytes, @Nullable final ImageFormat format) {
        if (Objects.isNull(format) || ImageFormat.PNG.equals(format)) {
            return imageBytes;
        }
        try {
            final var image = ImageIO.read(new ByteArrayInputStream(imageBytes));
            if (Objects.isNull(image)) {
                return imageBytes;
            }
            final var baos = new ByteArrayOutputStream();
            ImageIO.write(image, "png", baos);
            return baos.toByteArray();
        } catch (final Exception e) {
            log.warn(
                    "Failed to convert generated {} image to PNG, returning original bytes: {}",
                    format,
                    e.getMessage());
            return imageBytes;
        }
    }

    private String buildSeasonalEditPrompt(final String season, final List<PlantPlacementPrompt> placements) {
        final var plantInstructions = placements.isEmpty()
                ? "- No new plants are placed; only adjust the existing yard for the season."
                : placements.stream()
                        .map(placement -> String.format(
                                "- Add %s (%s) at x=%.1f%% from the left edge and y=%.1f%% from the top edge. "
                                        + "Treat this coordinate as the trunk/root base location where the plant "
                                        + "emerges from the ground. Render the entire plant from ground contact to "
                                        + "full canopy or top growth, scaled and lit as if it is planted in this yard.",
                                placement.displayName(),
                                placement.usdaSymbol(),
                                placement.xPercent(),
                                placement.yPercent()))
                        .reduce((left, right) -> left + "\n" + right)
                        .orElse("");

        return """
                Edit this exact uploaded residential yard photo into a single realistic %s landscape preview image.

                Preserve the original house, roofline, driveway, windows, street, camera angle, perspective, image
                composition, and property layout. Do not invent a different house or a different yard. Keep unchanged
                areas visually consistent with the input photo.

                Add the planned plants at these precise normalized image locations. For trees, the coordinate is the
                trunk base/root flare where the tree enters the ground, not the center of the canopy:
                %s

                Seasonal appearance instructions:
                %s

                Generate one cohesive image containing all of the listed plant placements together in the same yard.
                Make the result photorealistic. Render each newly added tree or plant as a full-size landscape element
                planted in the ground of the house/yard: visible trunk or stems, complete canopy/top growth, natural
                root contact, realistic scale, perspective, shadows, occlusion, and lighting. Do not render thumbnails,
                icons, stickers, circular plant photos, floating cutouts, labels, map pins, diagram markers, text, or
                UI elements. Return only the edited seasonal landscape image.
                """.formatted(season, plantInstructions, seasonalStyle(season));
    }

    private String seasonalStyle(final String season) {
        return switch (season.toLowerCase()) {
            case "spring" ->
                "Early spring: fresh green grass, budding trees, soft new leaves, emerging flowers, clear natural "
                        + "daylight, and lightly refreshed planting beds.";
            case "summer" ->
                "Summer: full green lawn, mature full foliage, strong healthy leaves, flowering plants in bloom, and "
                        + "bright warm daylight.";
            case "fall" ->
                "Autumn: orange, gold, and red deciduous foliage where appropriate, some fallen leaves, slightly "
                        + "warmer afternoon light, and seasonal but tidy planting beds.";
            case "winter" ->
                "Winter: dormant grass, bare deciduous branches where appropriate, evergreens still green, subtle "
                        + "cold overcast light, and no heavy snow unless already present in the input image.";
            default -> "Natural realistic seasonal residential landscaping.";
        };
    }

    public record PlantPlacementPrompt(String usdaSymbol, String displayName, double xPercent, double yPercent) {}
}
