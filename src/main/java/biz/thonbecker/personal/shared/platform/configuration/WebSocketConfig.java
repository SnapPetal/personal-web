package biz.thonbecker.personal.shared.platform.configuration;

import biz.thonbecker.personal.shared.api.CorsOriginProperties;
import java.util.List;
import org.springframework.context.annotation.Configuration;
import org.springframework.messaging.simp.config.ChannelRegistration;
import org.springframework.messaging.simp.config.MessageBrokerRegistry;
import org.springframework.messaging.support.ChannelInterceptor;
import org.springframework.web.socket.config.annotation.EnableWebSocketMessageBroker;
import org.springframework.web.socket.config.annotation.StompEndpointRegistry;
import org.springframework.web.socket.config.annotation.WebSocketMessageBrokerConfigurer;
import org.springframework.web.socket.config.annotation.WebSocketTransportRegistration;

@Configuration
@EnableWebSocketMessageBroker
public class WebSocketConfig implements WebSocketMessageBrokerConfigurer {

    private final List<ChannelInterceptor> channelInterceptors;
    private final CorsOriginProperties corsOriginProperties;

    public WebSocketConfig(
            final List<ChannelInterceptor> channelInterceptors, final CorsOriginProperties corsOriginProperties) {
        this.channelInterceptors = channelInterceptors;
        this.corsOriginProperties = corsOriginProperties;
    }

    @Override
    public void configureMessageBroker(final MessageBrokerRegistry config) {
        // Enable a simple in-memory message broker to send messages to clients
        config.enableSimpleBroker("/topic");
        // Messages with /app prefix will be routed to @MessageMapping methods
        config.setApplicationDestinationPrefixes("/app");
    }

    @Override
    public void configureClientInboundChannel(final ChannelRegistration registration) {
        registration.interceptors(channelInterceptors.toArray(ChannelInterceptor[]::new));
    }

    @Override
    public void configureWebSocketTransport(final WebSocketTransportRegistration registration) {
        registration.setMessageSizeLimit(5 * 1024 * 1024); // 5MB for image frame payloads
        registration.setSendBufferSizeLimit(5 * 1024 * 1024);
    }

    @Override
    public void registerStompEndpoints(final StompEndpointRegistry registry) {
        final var allowedOrigins = corsOriginProperties.getAllowedOrigins().toArray(String[]::new);
        // Register the /quiz-websocket endpoint with SockJS fallback
        registry.addEndpoint("/quiz-websocket")
                .setAllowedOrigins(allowedOrigins)
                .withSockJS();
        registry.addEndpoint("/skatetricks-websocket")
                .setAllowedOrigins(allowedOrigins)
                .withSockJS();
    }
}
