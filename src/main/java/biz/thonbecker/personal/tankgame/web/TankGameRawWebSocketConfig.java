package biz.thonbecker.personal.tankgame.web;

import biz.thonbecker.personal.shared.api.CorsOriginProperties;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.socket.config.annotation.EnableWebSocket;
import org.springframework.web.socket.config.annotation.WebSocketConfigurer;
import org.springframework.web.socket.config.annotation.WebSocketHandlerRegistry;

@Configuration
@EnableWebSocket
class TankGameRawWebSocketConfig implements WebSocketConfigurer {

    private final TankGameRawWebSocketHandler handler;
    private final CorsOriginProperties corsOriginProperties;

    TankGameRawWebSocketConfig(
            final TankGameRawWebSocketHandler handler, final CorsOriginProperties corsOriginProperties) {
        this.handler = handler;
        this.corsOriginProperties = corsOriginProperties;
    }

    @Override
    public void registerWebSocketHandlers(final WebSocketHandlerRegistry registry) {
        registry.addHandler(handler, "/tankgame-ws")
                .setAllowedOrigins(corsOriginProperties.getAllowedOrigins().toArray(String[]::new));
    }
}
