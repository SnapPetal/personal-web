package biz.thonbecker.personal.user.domain;

/**
 * User preferences for notifications and UI settings.
 */
public record UserPreferences(
        boolean emailNotifications, boolean pushNotifications, String timezone, String language) {}
