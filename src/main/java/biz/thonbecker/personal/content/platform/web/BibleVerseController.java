package biz.thonbecker.personal.content.platform.web;

import biz.thonbecker.personal.content.domain.BibleVerse;
import biz.thonbecker.personal.content.platform.client.BibleVerseHttpClient;
import biz.thonbecker.personal.content.platform.client.BibleVerseResponse;
import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import java.time.LocalDate;
import java.util.Map;
import java.util.Objects;
import java.util.concurrent.TimeUnit;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.retry.annotation.Backoff;
import org.springframework.retry.annotation.Retryable;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.util.HtmlUtils;
import tools.jackson.databind.ObjectMapper;

@RestController
@RequestMapping("/api/bible")
@Slf4j
public class BibleVerseController {
    private static final String DEFAULT_PREFERRED_VERSION = "BSB";
    private static final String GREEK_VERSION = "Greek";
    private static final String FETCH_ERROR_MESSAGE = "Failed to fetch bible verse";

    private final BibleVerseHttpClient bibleVerseHttpClient;
    private final Cache<LocalDate, BibleVerse> verseCache;
    private final int cacheDurationHours;
    private final String preferredVersion;

    public BibleVerseController(
            final BibleVerseHttpClient bibleVerseHttpClient,
            @Value("${bible.verse.cache.duration:24}") final int cacheDurationHours,
            @Value("${bible.verse.preferred-version:" + DEFAULT_PREFERRED_VERSION + "}")
                    final String preferredVersion) {
        this.bibleVerseHttpClient = bibleVerseHttpClient;
        this.cacheDurationHours = cacheDurationHours;
        this.preferredVersion = Objects.isNull(preferredVersion) || preferredVersion.isBlank()
                ? DEFAULT_PREFERRED_VERSION
                : preferredVersion;
        this.verseCache = createVerseCache();
    }

    @GetMapping(value = "/verse-of-day", produces = MediaType.APPLICATION_JSON_VALUE)
    @Retryable(backoff = @Backoff(delay = 1000))
    public ResponseEntity<BibleVerse> getVerseOfTheDay() {
        final var today = LocalDate.now();
        final var verse = verseCache.get(today, _ -> fetchDailyBibleVerse());
        return ResponseEntity.ok(verse);
    }

    @GetMapping(value = "/verse-of-day/fragment", produces = MediaType.TEXT_HTML_VALUE)
    public String getVerseFragment() {
        final var verse = getVerseOfTheDay().getBody();
        if (Objects.isNull(verse)) {
            return "<p class=\"muted\">The verse is unavailable right now.</p>";
        }
        final var greek = verse.greekText();
        final var toggle = Objects.isNull(greek)
                ? ""
                : "<button class=\"verse-toggle\" type=\"button\" data-english=\""
                        + HtmlUtils.htmlEscape(verse.text()) + "\" data-greek=\"" + HtmlUtils.htmlEscape(greek)
                        + "\">Show Greek</button>";
        return "<p class=\"verse-text\">" + HtmlUtils.htmlEscape(verse.text()) + "</p>"
                + "<p class=\"verse-reference\">" + HtmlUtils.htmlEscape(verse.translation()) + "</p>" + toggle;
    }

    private Cache<LocalDate, BibleVerse> createVerseCache() {
        return Caffeine.newBuilder()
                .expireAfterWrite(cacheDurationHours, TimeUnit.HOURS)
                .build();
    }

    private BibleVerse fetchDailyBibleVerse() {
        try {
            final var responseBody = bibleVerseHttpClient
                    .getDailyVerse(MediaType.APPLICATION_JSON_VALUE)
                    .trim();

            // Check if the response looks like JSON
            if (responseBody.startsWith("{") && responseBody.endsWith("}")) {
                final var objectMapper = new ObjectMapper();
                final var bibleVerseResponse = objectMapper.readValue(responseBody, BibleVerseResponse.class);
                return formatBibleVerse(bibleVerseResponse);
            } else {
                throw new BibleVerseFetchException("API returned non-JSON response");
            }
        } catch (Exception e) {
            log.error("Error fetching bible verse: ", e);
            throw new BibleVerseFetchException(FETCH_ERROR_MESSAGE, e);
        }
    }

    private BibleVerse formatBibleVerse(final BibleVerseResponse response) {
        final var textMap = response.text();
        if (Objects.isNull(textMap) || textMap.isEmpty()) {
            throw new BibleVerseFetchException("API response did not contain any verse text");
        }
        final var version = resolvePreferredVersion(textMap);
        final var text = textMap.get(version);
        final var reference = String.format("(%s %s:%s)", response.book(), response.chapter(), response.verse());
        final var formattedText = String.format("%s %s", text, reference);
        final var greekText = !GREEK_VERSION.equals(version) && textMap.containsKey(GREEK_VERSION)
                ? String.format("%s %s", textMap.get(GREEK_VERSION), reference)
                : null;
        return new BibleVerse(formattedText, version, greekText);
    }

    private String resolvePreferredVersion(final Map<String, String> textMap) {
        if (textMap.containsKey(preferredVersion)) {
            return preferredVersion;
        }
        return textMap.keySet().stream()
                .filter(key -> !GREEK_VERSION.equals(key))
                .findFirst()
                .orElseGet(() -> textMap.keySet().iterator().next());
    }

    private static class BibleVerseFetchException extends RuntimeException {
        public BibleVerseFetchException(String message) {
            super(message);
        }

        public BibleVerseFetchException(String message, Throwable cause) {
            super(message, cause);
        }
    }
}
