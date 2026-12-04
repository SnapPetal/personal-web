package biz.thonbecker.personal.shared.api;

import java.time.Clock;
import java.time.Duration;
import java.util.Objects;
import java.util.concurrent.ConcurrentHashMap;

/** Thread-safe fixed-window rate limiter with bounded in-memory state. */
public final class FixedWindowRateLimiter {

    private static final int CLEANUP_THRESHOLD = 1024;

    private final int maxRequests;
    private final Duration window;
    private final Clock clock;
    private final ConcurrentHashMap<String, Window> windows = new ConcurrentHashMap<>();

    public FixedWindowRateLimiter(final int maxRequests, final Duration window) {
        this(maxRequests, window, Clock.systemUTC());
    }

    public FixedWindowRateLimiter(final int maxRequests, final Duration window, final Clock clock) {
        if (maxRequests <= 0) {
            throw new IllegalArgumentException("maxRequests must be positive");
        }
        if (Objects.isNull(window) || window.isNegative() || window.isZero()) {
            throw new IllegalArgumentException("window must be positive");
        }
        this.maxRequests = maxRequests;
        this.window = window;
        this.clock = Objects.requireNonNull(clock, "clock must not be null");
    }

    public boolean isLimited(final String key) {
        final var resolvedKey = Objects.isNull(key) || key.isBlank() ? "anonymous" : key;
        final var now = clock.millis();
        final var state = windows.compute(resolvedKey, (ignored, current) -> {
            if (Objects.isNull(current) || current.resetAt() <= now) {
                return new Window(1, now + window.toMillis());
            }
            return new Window(current.count() + 1, current.resetAt());
        });
        if (windows.size() >= CLEANUP_THRESHOLD) {
            windows.entrySet().removeIf(entry -> entry.getValue().resetAt() <= now);
        }
        return state.count() > maxRequests;
    }

    private record Window(int count, long resetAt) {}
}
