package biz.thonbecker.personal.user.domain;

import org.jspecify.annotations.Nullable;

/**
 * User profile containing additional information about a user.
 */
public record UserProfile(
        String userId,
        String displayName,
        @Nullable String avatarUrl,
        @Nullable String bio,
        @Nullable UserPreferences preferences) {}
