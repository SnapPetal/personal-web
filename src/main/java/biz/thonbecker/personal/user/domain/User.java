package biz.thonbecker.personal.user.domain;

import java.time.Instant;
import org.jspecify.annotations.Nullable;

/**
 * User domain model representing a registered user in the system.
 */
public record User(
        String id,
        String username,
        String email,
        UserRole role,
        boolean enabled,
        Instant createdAt,
        @Nullable Instant lastLoginAt) {}
