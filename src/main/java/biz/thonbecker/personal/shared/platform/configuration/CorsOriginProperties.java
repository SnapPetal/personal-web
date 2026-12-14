package biz.thonbecker.personal.shared.platform.configuration;

import biz.thonbecker.personal.shared.api.AllowedCorsOrigins;
import java.util.ArrayList;
import java.util.List;
import lombok.Getter;
import lombok.Setter;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

/** Trusted browser origins permitted for CORS and WebSocket handshakes. */
@Component
@Getter
@Setter
@ConfigurationProperties(prefix = "personal.cors")
public class CorsOriginProperties implements AllowedCorsOrigins {

    private List<String> allowedOrigins = new ArrayList<>(List.of(
            "https://thonbecker.biz",
            "https://www.thonbecker.biz",
            "https://booking.thonbecker.biz",
            "https://app.thonbecker.biz"));
}
