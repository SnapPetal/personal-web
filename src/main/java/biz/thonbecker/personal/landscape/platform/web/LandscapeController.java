package biz.thonbecker.personal.landscape.platform.web;

import biz.thonbecker.personal.landscape.domain.HardinessZone;
import biz.thonbecker.personal.landscape.domain.LandscapePlan;
import biz.thonbecker.personal.landscape.domain.LightRequirement;
import biz.thonbecker.personal.landscape.domain.SeasonalAnalysis;
import biz.thonbecker.personal.landscape.domain.WaterRequirement;
import biz.thonbecker.personal.landscape.platform.LandscapeService;
import biz.thonbecker.personal.landscape.platform.service.PlantImageProxyService;
import biz.thonbecker.personal.landscape.platform.web.model.AddPlantRequest;
import biz.thonbecker.personal.shared.api.FixedWindowRateLimiter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.List;
import java.util.Objects;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

/**
 * Web controller for landscape planning features.
 *
 * <p>Provides endpoints for plan creation, plant search, and plan management.
 */
@Controller
@RequestMapping("/landscape")
@RequiredArgsConstructor
@Slf4j
public class LandscapeController {

    private static final long MAX_PLAN_IMAGE_BYTES = 10L * 1024 * 1024;
    private static final int MAX_PLANS_PER_WINDOW = 5;
    private static final int MAX_SEASONAL_ANALYSES_PER_WINDOW = 3;
    private static final Duration AI_RATE_LIMIT_WINDOW = Duration.ofMinutes(10);

    private final LandscapeService landscapeService;
    private final PlantImageProxyService plantImageProxyService;
    private final FixedWindowRateLimiter planCreationRateLimiter =
            new FixedWindowRateLimiter(MAX_PLANS_PER_WINDOW, AI_RATE_LIMIT_WINDOW);
    private final FixedWindowRateLimiter seasonalAnalysisRateLimiter =
            new FixedWindowRateLimiter(MAX_SEASONAL_ANALYSES_PER_WINDOW, AI_RATE_LIMIT_WINDOW);

    /**
     * Main landscape planner page.
     *
     * @param model Spring MVC model
     * @param request HTTP request
     * @param response HTTP response
     * @return Thymeleaf template name
     */
    @GetMapping
    public String landscapePlanner(
            final Model model, final HttpServletRequest request, final HttpServletResponse response) {
        final var ownerId = findOwnerId(request).orElse(null);
        if (Objects.isNull(ownerId)) {
            return "redirect:/auth/login";
        }
        final var userPlans = landscapeService.getUserPlans(ownerId);
        model.addAttribute("userPlans", userPlans);
        model.addAttribute("hardinessZones", HardinessZone.values());
        return "landscape/planner";
    }

    /**
     * Creates a new landscape plan with uploaded image.
     *
     * @param image Uploaded image file
     * @param name Plan name
     * @param description Optional description
     * @param hardinessZone Hardiness zone
     * @param zipCode Optional zip code
     * @param request HTTP request
     * @param response HTTP response
     * @return Created plan
     */
    @PostMapping("/plans")
    @ResponseBody
    public ResponseEntity<LandscapePlan> createPlan(
            @RequestParam("image") final MultipartFile image,
            @RequestParam("name") final String name,
            @RequestParam(value = "description", required = false) final String description,
            @RequestParam("hardinessZone") final HardinessZone hardinessZone,
            @RequestParam(value = "zipCode", required = false) final String zipCode,
            final HttpServletRequest request,
            final HttpServletResponse response) {

        if (image.isEmpty()) {
            log.warn("Empty image uploaded for plan creation");
            return ResponseEntity.badRequest().build();
        }
        if (image.getSize() > MAX_PLAN_IMAGE_BYTES) {
            log.warn("Oversized image ({} bytes) rejected for plan creation", image.getSize());
            return ResponseEntity.status(HttpStatus.CONTENT_TOO_LARGE).build();
        }

        try {
            // CRITICAL: Copy bytes immediately before MultipartFile cleanup
            final var imageBytes = image.getBytes();
            if (!isSupportedImageBytes(imageBytes)) {
                log.warn("Unsupported image payload rejected for plan creation");
                return ResponseEntity.badRequest().build();
            }
            final var userId = requireOwnerId(request);
            if (planCreationRateLimiter.isLimited(userId)) {
                return ResponseEntity.status(HttpStatus.TOO_MANY_REQUESTS).build();
            }

            log.info("Creating landscape plan for user: {}, zone: {}", userId, hardinessZone);

            final var plan = landscapeService.createPlan(userId, name, description, imageBytes, hardinessZone, zipCode);

            log.info("Successfully created plan {} for user {}", plan.id(), userId);
            return ResponseEntity.ok(plan);

        } catch (final IOException e) {
            log.error("Failed to read uploaded image: {}", e.getMessage(), e);
            return ResponseEntity.internalServerError().build();
        } catch (final Exception e) {
            log.error("Failed to create landscape plan: {}", e.getMessage(), e);
            return ResponseEntity.internalServerError().build();
        }
    }

    /**
     * Retrieves a specific landscape plan.
     *
     * @param planId Plan identifier
     * @return Landscape plan
     */
    @GetMapping("/plans/{planId}")
    @ResponseBody
    public ResponseEntity<LandscapePlan> getPlan(
            @PathVariable final Long planId, final HttpServletRequest request, final HttpServletResponse response) {
        try {
            final var ownerId = requireOwnerId(request);
            final var plan = landscapeService.getPlan(planId, ownerId);
            return ResponseEntity.ok(plan);
        } catch (final Exception e) {
            log.error("Failed to retrieve plan {}: {}", planId, e.getMessage(), e);
            return ResponseEntity.notFound().build();
        }
    }

    /**
     * Lists all plans for the current browser owner.
     *
     * @param request HTTP request
     * @param response HTTP response
     * @return List of user's plans
     */
    @GetMapping("/plans")
    @ResponseBody
    public ResponseEntity<List<LandscapePlan>> getUserPlans(
            final HttpServletRequest request, final HttpServletResponse response) {
        final var ownerId = requireOwnerId(request);
        final var plans = landscapeService.getUserPlans(ownerId);
        return ResponseEntity.ok(plans);
    }

    /**
     * Searches for plants matching criteria (HTMX endpoint).
     *
     * @param query Search query
     * @param zone Hardiness zone
     * @param lightRequirement Optional light filter
     * @param waterRequirement Optional water filter
     * @param model Spring MVC model
     * @return Thymeleaf fragment with search results
     */
    @GetMapping("/plants/search")
    public String searchPlants(
            @RequestParam(value = "query", required = false) final String query,
            @RequestParam(value = "zone", required = false) final HardinessZone zone,
            @RequestParam(value = "lightRequirement", required = false) final LightRequirement lightRequirement,
            @RequestParam(value = "waterRequirement", required = false) final WaterRequirement waterRequirement,
            final Model model,
            final HttpServletResponse response) {

        if (query == null || query.isBlank() || zone == null) {
            model.addAttribute("plants", List.of());
            model.addAttribute("error", "Enter a plant name and select a hardiness zone.");
            response.setStatus(HttpStatus.UNPROCESSABLE_CONTENT.value());
            return "landscape/fragments :: search-results";
        }

        try {
            log.debug("Searching plants: query={}, zone={}", query, zone);
            final var plants = landscapeService.searchPlants(query, zone, lightRequirement, waterRequirement);
            model.addAttribute("plants", plants);
            log.info("Found {} plants matching search criteria", plants.size());
        } catch (final Exception e) {
            log.error("Plant search failed: {}", e.getMessage(), e);
            model.addAttribute("plants", List.of());
            model.addAttribute("error", "Failed to search plants. Please try again.");
            response.setStatus(HttpServletResponse.SC_BAD_GATEWAY);
        }

        return "landscape/fragments :: search-results";
    }

    /**
     * Retrieves AI recommendations for a plan (HTMX endpoint).
     *
     * @param planId Plan identifier
     * @param model Spring MVC model
     * @return Thymeleaf fragment with recommendations
     */
    @GetMapping("/plans/{planId}/recommendations")
    public String getRecommendations(
            @PathVariable final Long planId,
            final Model model,
            final HttpServletRequest request,
            final HttpServletResponse response) {
        try {
            final var ownerId = requireOwnerId(request);
            final var recommendations = landscapeService.getRecommendations(planId, ownerId);
            model.addAttribute("recommendations", recommendations);
            log.info("Retrieved {} recommendations for plan {}", recommendations.size(), planId);
        } catch (final Exception e) {
            log.error("Failed to get recommendations for plan {}: {}", planId, e.getMessage(), e);
            model.addAttribute("recommendations", List.of());
            model.addAttribute(
                    "error",
                    e.getMessage() != null && e.getMessage().contains("rate limit")
                            ? e.getMessage()
                            : "Failed to load recommendations.");
        }

        return "landscape/fragments :: recommendations";
    }

    /**
     * Adds a plant placement to a plan.
     *
     * @param planId Plan identifier
     * @param request Placement details
     * @return Success response
     */
    @PostMapping("/plans/{planId}/placements")
    @ResponseBody
    public ResponseEntity<java.util.Map<String, Long>> addPlantPlacement(
            @PathVariable final Long planId,
            @RequestBody final AddPlantRequest request,
            final HttpServletRequest httpRequest,
            final HttpServletResponse response) {

        try {
            log.info("Adding plant placement to plan {}: {}", planId, request.usdaSymbol());
            final var ownerId = requireOwnerId(httpRequest);
            final var placementId = landscapeService.addPlantPlacement(
                    planId,
                    ownerId,
                    request.usdaSymbol(),
                    request.plantName(),
                    request.commonName(),
                    request.xCoord(),
                    request.yCoord(),
                    request.notes());
            return ResponseEntity.ok(java.util.Map.of("id", placementId));
        } catch (final Exception e) {
            log.error("Failed to add plant placement to plan {}: {}", planId, e.getMessage(), e);
            return ResponseEntity.internalServerError().build();
        }
    }

    /**
     * Removes a plant placement from a plan.
     *
     * @param planId Plan identifier
     * @param placementId Placement identifier
     * @return Success response
     */
    @DeleteMapping("/plans/{planId}/placements/{placementId}")
    @ResponseBody
    public ResponseEntity<Void> removePlantPlacement(
            @PathVariable final Long planId,
            @PathVariable final Long placementId,
            final HttpServletRequest request,
            final HttpServletResponse response) {

        try {
            log.info("Removing plant placement {} from plan {}", placementId, planId);
            final var ownerId = requireOwnerId(request);
            landscapeService.removePlantPlacement(planId, placementId, ownerId);
            return ResponseEntity.ok().build();
        } catch (final Exception e) {
            log.error("Failed to remove plant placement {} from plan {}: {}", placementId, planId, e.getMessage(), e);
            return ResponseEntity.internalServerError().build();
        }
    }

    /**
     * Fetches a plant image URL from the plant data provider.
     *
     * @param symbol Plant symbol identifier
     * @param name Optional common name (used for Perenual search since USDA symbols don't work there)
     * @return JSON with imageUrl field pointing to the proxy endpoint
     */
    @GetMapping("/plants/image")
    @ResponseBody
    public ResponseEntity<java.util.Map<String, String>> getPlantImage(
            @RequestParam("symbol") final String symbol,
            @RequestParam(value = "name", required = false) final String name) {
        try {
            // Prefer searching by common name if available (Perenual doesn't understand USDA symbols)
            final var searchTerm = (Objects.nonNull(name) && !name.isBlank()) ? name : symbol;
            final var imageUrl = landscapeService.getPlantImageUrl(searchTerm);
            if (Objects.nonNull(imageUrl)) {
                final var proxyPath = new StringBuilder("/landscape/plants/image/proxy?symbol=")
                        .append(URLEncoder.encode(symbol, StandardCharsets.UTF_8));
                if (Objects.nonNull(name) && !name.isBlank()) {
                    proxyPath.append("&name=").append(URLEncoder.encode(name, StandardCharsets.UTF_8));
                }
                return ResponseEntity.ok(java.util.Map.of("imageUrl", proxyPath.toString()));
            }
            return ResponseEntity.notFound().build();
        } catch (final Exception e) {
            log.error(
                    "Failed to fetch plant image for '{}': {}", Objects.nonNull(name) ? name : symbol, e.getMessage());
            return ResponseEntity.internalServerError().build();
        }
    }

    /**
     * Proxies a plant image looked up server-side to avoid CORS issues when loading images onto
     * Fabric.js canvas without accepting arbitrary URLs from the client.
     *
     * @param symbol Plant symbol identifier
     * @param name Optional common name
     * @return Proxied image bytes with validated raster image content type
     */
    @GetMapping("/plants/image/proxy")
    public ResponseEntity<byte[]> proxyPlantImage(
            @RequestParam("symbol") final String symbol,
            @RequestParam(value = "name", required = false) final String name) {
        try {
            final var searchTerm = (Objects.nonNull(name) && !name.isBlank()) ? name : symbol;
            final var imageUrl = landscapeService.getPlantImageUrl(searchTerm);
            if (Objects.isNull(imageUrl)) {
                return ResponseEntity.notFound().build();
            }

            return plantImageProxyService
                    .fetchImage(imageUrl)
                    .map(image -> ResponseEntity.ok()
                            .header("Content-Type", image.contentType())
                            .header("X-Content-Type-Options", "nosniff")
                            .header("Cache-Control", "public, max-age=86400")
                            .body(image.body()))
                    .orElseGet(() -> ResponseEntity.notFound().build());
        } catch (final IllegalArgumentException e) {
            log.warn("Rejected plant image proxy request for '{}': {}", symbol, e.getMessage());
            return ResponseEntity.badRequest().build();
        } catch (final Exception e) {
            log.error("Failed to proxy plant image for '{}': {}", symbol, e.getMessage());
            return ResponseEntity.internalServerError().build();
        }
    }

    /**
     * Generates a seasonal analysis for a landscape plan.
     *
     * @param planId Plan identifier
     * @return Seasonal analysis with descriptions for each season
     */
    @PostMapping("/plans/{planId}/seasons")
    @ResponseBody
    public ResponseEntity<SeasonalAnalysis> getSeasonalAnalysis(
            @PathVariable final Long planId, final HttpServletRequest request, final HttpServletResponse response) {
        try {
            log.info("Generating seasonal analysis for plan {}", planId);
            final var ownerId = requireOwnerId(request);
            if (seasonalAnalysisRateLimiter.isLimited(ownerId)) {
                return ResponseEntity.status(HttpStatus.TOO_MANY_REQUESTS).build();
            }
            final var analysis = landscapeService.getSeasonalAnalysis(planId, ownerId);
            return ResponseEntity.ok(analysis);
        } catch (final Exception e) {
            log.error("Failed to generate seasonal analysis for plan {}: {}", planId, e.getMessage(), e);
            return ResponseEntity.internalServerError().build();
        }
    }

    /**
     * Deletes a landscape plan.
     *
     * @param planId Plan identifier
     * @return Success response
     */
    @DeleteMapping("/plans/{planId}")
    @ResponseBody
    public ResponseEntity<Void> deletePlan(
            @PathVariable final Long planId, final HttpServletRequest request, final HttpServletResponse response) {
        try {
            log.info("Deleting landscape plan {}", planId);
            final var ownerId = requireOwnerId(request);
            landscapeService.deletePlan(planId, ownerId);
            return ResponseEntity.ok().build();
        } catch (final Exception e) {
            log.error("Failed to delete plan {}: {}", planId, e.getMessage(), e);
            return ResponseEntity.internalServerError().build();
        }
    }

    private String requireOwnerId(final HttpServletRequest request) {
        return findOwnerId(request).orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED));
    }

    private java.util.Optional<String> findOwnerId(final HttpServletRequest request) {
        final var authentication = SecurityContextHolder.getContext().getAuthentication();
        if (Objects.isNull(authentication) || !authentication.isAuthenticated()) {
            return java.util.Optional.empty();
        }
        return java.util.Optional.of(authentication.getName());
    }

    static boolean isSupportedImageBytes(final byte[] bytes) {
        if (Objects.isNull(bytes) || bytes.length < 12) {
            return false;
        }
        // JPEG: FF D8 FF
        if ((bytes[0] & 0xFF) == 0xFF && (bytes[1] & 0xFF) == 0xD8 && (bytes[2] & 0xFF) == 0xFF) {
            return true;
        }
        // PNG: 89 50 4E 47 0D 0A 1A 0A
        if ((bytes[0] & 0xFF) == 0x89
                && bytes[1] == 0x50
                && bytes[2] == 0x4E
                && bytes[3] == 0x47
                && bytes[4] == 0x0D
                && bytes[5] == 0x0A
                && bytes[6] == 0x1A
                && bytes[7] == 0x0A) {
            return true;
        }
        // WebP: RIFF....WEBP
        return bytes[0] == 'R'
                && bytes[1] == 'I'
                && bytes[2] == 'F'
                && bytes[3] == 'F'
                && bytes[8] == 'W'
                && bytes[9] == 'E'
                && bytes[10] == 'B'
                && bytes[11] == 'P';
    }
}
