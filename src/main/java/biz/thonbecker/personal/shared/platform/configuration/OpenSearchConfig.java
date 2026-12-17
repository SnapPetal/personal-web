package biz.thonbecker.personal.shared.platform.configuration;

import java.nio.charset.StandardCharsets;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.io.ClassPathResource;
import org.springframework.http.MediaType;
import org.springframework.web.servlet.function.RouterFunction;
import org.springframework.web.servlet.function.RouterFunctions;
import org.springframework.web.servlet.function.ServerResponse;

@Configuration
class OpenSearchConfig {

    static final MediaType OPENSEARCH_DESCRIPTION_XML =
            new MediaType("application", "opensearchdescription+xml", StandardCharsets.UTF_8);

    @Bean
    RouterFunction<ServerResponse> openSearchRoute() {
        final var descriptor = new ClassPathResource("static/opensearch.xml");
        return RouterFunctions.route()
                .GET(
                        "/opensearch.xml",
                        request -> ServerResponse.ok()
                                .contentType(OPENSEARCH_DESCRIPTION_XML)
                                .body(descriptor))
                .build();
    }
}
