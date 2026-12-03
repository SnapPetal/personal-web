package biz.thonbecker.personal.landscape.platform.service;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.Inet4Address;
import java.net.Inet6Address;
import java.net.InetAddress;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Locale;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

/**
 * Fetches verified plant thumbnails from the Perenual CDN with SSRF, content-type, and size
 * protections.
 */
@Service
@Slf4j
public class PlantImageProxyService {

    static final int MAX_IMAGE_BYTES = 5 * 1024 * 1024;
    private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(5);
    private static final Duration REQUEST_TIMEOUT = Duration.ofSeconds(10);
    private static final Set<String> ALLOWED_CONTENT_TYPES =
            Set.of("image/jpeg", "image/png", "image/webp", "image/gif");

    private final HttpClient httpClient;

    public PlantImageProxyService() {
        this(HttpClient.newBuilder()
                .followRedirects(HttpClient.Redirect.NEVER)
                .connectTimeout(CONNECT_TIMEOUT)
                .build());
    }

    PlantImageProxyService(final HttpClient httpClient) {
        this.httpClient = httpClient;
    }

    public Optional<ProxiedPlantImage> fetchImage(final String imageUrl) {
        final var uri = validateAllowedUri(imageUrl);
        try {
            final var request = HttpRequest.newBuilder()
                    .uri(uri)
                    .timeout(REQUEST_TIMEOUT)
                    .GET()
                    .build();
            final var response = httpClient.send(request, HttpResponse.BodyHandlers.ofInputStream());
            try (var bodyStream = response.body()) {
                if (response.statusCode() != 200) {
                    return Optional.empty();
                }

                final var contentType = normalizeContentType(
                        response.headers().firstValue("Content-Type").orElse(""));
                if (!ALLOWED_CONTENT_TYPES.contains(contentType)) {
                    log.warn("Rejected proxied plant image with disallowed content type: {}", contentType);
                    return Optional.empty();
                }

                final var bytes = readBounded(bodyStream, MAX_IMAGE_BYTES);
                if (Objects.isNull(bytes)) {
                    log.warn("Rejected proxied plant image exceeding {} bytes", MAX_IMAGE_BYTES);
                    return Optional.empty();
                }

                return Optional.of(new ProxiedPlantImage(bytes, contentType));
            }
        } catch (final InterruptedException exception) {
            Thread.currentThread().interrupt();
            log.warn("Interrupted while proxying plant image from {}", uri.getHost());
            return Optional.empty();
        } catch (final IOException exception) {
            log.warn("Failed to proxy plant image from {}: {}", uri.getHost(), exception.getMessage());
            return Optional.empty();
        }
    }

    static URI validateAllowedUri(final String imageUrl) {
        if (Objects.isNull(imageUrl) || imageUrl.isBlank()) {
            throw new IllegalArgumentException("Image URL must not be blank");
        }

        final var uri = URI.create(imageUrl.trim());
        if (!"https".equalsIgnoreCase(uri.getScheme())) {
            throw new IllegalArgumentException("Only HTTPS image URLs are allowed");
        }
        if (Objects.nonNull(uri.getUserInfo())) {
            throw new IllegalArgumentException("User info is not permitted in image URLs");
        }
        final var port = uri.getPort();
        if (port != -1 && port != 443) {
            throw new IllegalArgumentException("Non-standard HTTPS port is not permitted");
        }

        final var host = uri.getHost();
        if (!isAllowedHost(host)) {
            throw new IllegalArgumentException("Image host is not allowlisted");
        }

        validatePublicAddresses(host);
        return uri;
    }

    static boolean isAllowedHost(final String host) {
        if (Objects.isNull(host) || host.isBlank()) {
            return false;
        }
        final var normalized = host.toLowerCase(Locale.ROOT);
        return "perenual.com".equals(normalized) || normalized.endsWith(".perenual.com");
    }

    static boolean isPublicAddress(final InetAddress address) {
        if (Objects.isNull(address)
                || address.isAnyLocalAddress()
                || address.isLoopbackAddress()
                || address.isLinkLocalAddress()
                || address.isSiteLocalAddress()
                || address.isMulticastAddress()) {
            return false;
        }

        if (address instanceof Inet4Address ipv4) {
            final var bytes = ipv4.getAddress();
            final var first = bytes[0] & 0xFF;
            final var second = bytes[1] & 0xFF;
            // Block 0.0.0.0/8, 100.64.0.0/10 (CGNAT), 192.0.0.0/24, 198.18.0.0/15, 240.0.0.0/4
            if (first == 0
                    || (first == 100 && second >= 64 && second <= 127)
                    || (first == 198 && (second == 18 || second == 19))
                    || first >= 240) {
                return false;
            }
        } else if (address instanceof Inet6Address ipv6) {
            final var first = ipv6.getAddress()[0] & 0xFF;
            // Block unique-local fc00::/7
            if ((first & 0xFE) == 0xFC) {
                return false;
            }
        }

        return true;
    }

    private static void validatePublicAddresses(final String host) {
        try {
            final var addresses = InetAddress.getAllByName(host);
            if (addresses.length == 0) {
                throw new IllegalArgumentException("Could not resolve image host");
            }
            for (final var address : addresses) {
                if (!isPublicAddress(address)) {
                    throw new IllegalArgumentException("Image host resolved to a non-public address");
                }
            }
        } catch (final IOException exception) {
            throw new IllegalArgumentException("Could not resolve image host", exception);
        }
    }

    private static String normalizeContentType(final String headerValue) {
        final var semicolon = headerValue.indexOf(';');
        final var mediaType = semicolon >= 0 ? headerValue.substring(0, semicolon) : headerValue;
        return mediaType.trim().toLowerCase(Locale.ROOT);
    }

    private static byte[] readBounded(final InputStream stream, final int maxBytes) throws IOException {
        final var output = new ByteArrayOutputStream();
        final var buffer = new byte[8192];
        var totalRead = 0;
        int read;
        while ((read = stream.read(buffer)) != -1) {
            totalRead += read;
            if (totalRead > maxBytes) {
                return null;
            }
            output.write(buffer, 0, read);
        }
        return output.toByteArray();
    }
}
