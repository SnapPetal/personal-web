package biz.thonbecker.personal.foosball.domain;

/** Immutable domain representation of a Foosball tenant. */
public record Tenant(Long id, String name, String slug) {}
