package biz.thonbecker.personal.shared.platform.configuration;

import java.util.Objects;
import org.springframework.messaging.Message;
import org.springframework.messaging.MessageChannel;
import org.springframework.messaging.simp.stomp.StompCommand;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.messaging.support.ChannelInterceptor;
import org.springframework.stereotype.Component;

/**
 * Enforces STOMP broker security on client inbound frames:
 *
 * <ul>
 *   <li>Blocks clients from sending frames directly to broker destinations (e.g. {@code /topic/**}).
 *   <li>Requires an authenticated user for {@code /app/quiz/**}, {@code /app/skatetricks/**},
 *       {@code /topic/quiz/**}, and {@code /topic/skatetricks/**}.
 * </ul>
 */
@Component
public class StompBrokerSecurityInterceptor implements ChannelInterceptor {

    @Override
    public Message<?> preSend(final Message<?> message, final MessageChannel channel) {
        final var accessor = StompHeaderAccessor.wrap(message);
        final var command = accessor.getCommand();
        if (Objects.isNull(command)) {
            return message;
        }

        final var destination = accessor.getDestination();
        if (command == StompCommand.SEND) {
            if (Objects.isNull(destination) || !destination.startsWith("/app/")) {
                return null;
            }
            if (requiresAuthentication(destination) && Objects.isNull(accessor.getUser())) {
                return null;
            }
        } else if (command == StompCommand.SUBSCRIBE) {
            if (Objects.nonNull(destination)
                    && requiresAuthentication(destination)
                    && Objects.isNull(accessor.getUser())) {
                return null;
            }
        }

        return message;
    }

    private static boolean requiresAuthentication(final String destination) {
        return destination.startsWith("/app/quiz/")
                || destination.startsWith("/app/skatetricks/")
                || destination.startsWith("/topic/quiz/")
                || destination.startsWith("/topic/skatetricks/");
    }
}
