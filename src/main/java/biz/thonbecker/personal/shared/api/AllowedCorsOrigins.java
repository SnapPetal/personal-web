package biz.thonbecker.personal.shared.api;

import java.util.List;

/** Provides trusted browser origins permitted for CORS and WebSocket handshakes. */
public interface AllowedCorsOrigins {

    List<String> getAllowedOrigins();
}
