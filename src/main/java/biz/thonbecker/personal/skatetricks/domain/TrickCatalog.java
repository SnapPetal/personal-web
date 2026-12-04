package biz.thonbecker.personal.skatetricks.domain;

import biz.thonbecker.personal.skatetricks.api.SupportedTrick;
import java.util.Optional;
import java.util.stream.Collectors;
import java.util.stream.Stream;

public final class TrickCatalog {

    private TrickCatalog() {}

    public static String buildTrickDescriptions() {
        return Stream.of(SupportedTrick.values())
                .filter(t -> t != SupportedTrick.UNKNOWN)
                .map(t -> "- " + t.getDisplayName() + ": " + t.getDescription())
                .collect(Collectors.joining("\n"));
    }

    public static SupportedTrick fromName(String name) {
        return parseExact(name).orElse(SupportedTrick.UNKNOWN);
    }

    public static Optional<SupportedTrick> parseExact(final String name) {
        if (name == null || name.isBlank()) {
            return Optional.empty();
        }
        final var normalized = name.trim().toUpperCase().replace(" ", "_").replace("-", "_");
        try {
            return Optional.of(SupportedTrick.valueOf(normalized));
        } catch (final IllegalArgumentException e) {
            for (final var trick : SupportedTrick.values()) {
                if (trick.getDisplayName().equalsIgnoreCase(name.trim())) {
                    return Optional.of(trick);
                }
            }
            return Optional.empty();
        }
    }
}
