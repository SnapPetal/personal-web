package biz.thonbecker.personal.landscape.platform.service;

/** Validated image payload returned by {@link PlantImageProxyService}. */
public record ProxiedPlantImage(byte[] body, String contentType) {}
