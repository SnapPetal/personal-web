package biz.thonbecker.personal.tankgame.platform.web;

import biz.thonbecker.personal.shared.api.AllowedCorsOrigins;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.socket.config.annotation.EnableWebSocket;
import org.springframework.web.socket.config.annotation.WebSocketConfigurer;
import org.springframework.web.socket.config.annotation.WebSocketHandlerRegistry;

@Configuration
@EnableWebSocket
class TankGameRawWebSocketConfig implements WebSocketConfigurer {

    private final TankGameRawWebSocketHandler handler;
    private final AllowedCorsOrigins allowedCorsOrigins;

    TankGameRawWebSocketConfig(final TankGameRawWebSocketHandler handler, final AllowedCorsOrigins allowedCorsOrigins) {
        this.handler = handler;
        this.allowedCorsOrigins = allowedCorsOrigins;
    }

    @Override
    public void registerWebSocketHandlers(final WebSocketHandlerRegistry registry) {
        registry.addHandler(handler, "/tankgame-ws")
                .setAllowedOrigins(allowedCorsOrigins.getAllowedOrigins().toArray(String[]::new));
    }
}
