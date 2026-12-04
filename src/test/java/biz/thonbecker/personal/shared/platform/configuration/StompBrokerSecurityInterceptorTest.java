package biz.thonbecker.personal.shared.platform.configuration;

import static org.assertj.core.api.Assertions.assertThat;

import java.security.Principal;
import org.junit.jupiter.api.Test;
import org.springframework.messaging.Message;
import org.springframework.messaging.MessageChannel;
import org.springframework.messaging.simp.stomp.StompCommand;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.messaging.support.MessageBuilder;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;

class StompBrokerSecurityInterceptorTest {

    private final StompBrokerSecurityInterceptor interceptor = new StompBrokerSecurityInterceptor();

    @Test
    void blocksClientSendDirectlyToTopicDestination() {
        final var message = stompMessage(
                StompCommand.SEND, "/topic/quiz/state/1", new UsernamePasswordAuthenticationToken("user-1", null));

        assertThat(interceptor.preSend(message, messageChannel())).isNull();
    }

    @Test
    void blocksUnauthenticatedSendToSkatetricksAppDestination() {
        final var message = stompMessage(StompCommand.SEND, "/app/skatetricks/analyze", null);

        assertThat(interceptor.preSend(message, messageChannel())).isNull();
    }

    @Test
    void blocksUnauthenticatedSubscribeToProtectedTopics() {
        final var quizSub = stompMessage(StompCommand.SUBSCRIBE, "/topic/quiz/state/1", null);
        final var skateSub = stompMessage(StompCommand.SUBSCRIBE, "/topic/skatetricks/result/s1", null);

        assertThat(interceptor.preSend(quizSub, messageChannel())).isNull();
        assertThat(interceptor.preSend(skateSub, messageChannel())).isNull();
    }

    @Test
    void allowsAuthenticatedAppSendAndTopicSubscribe() {
        final var user = new UsernamePasswordAuthenticationToken("user-1", null);
        final var sendMsg = stompMessage(StompCommand.SEND, "/app/skatetricks/analyze", user);
        final var subMsg = stompMessage(StompCommand.SUBSCRIBE, "/topic/skatetricks/result/s1", user);

        assertThat(interceptor.preSend(sendMsg, messageChannel())).isSameAs(sendMsg);
        assertThat(interceptor.preSend(subMsg, messageChannel())).isSameAs(subMsg);
    }

    private static Message<String> stompMessage(
            final StompCommand command, final String destination, final Principal principal) {
        final var accessor = StompHeaderAccessor.create(command);
        accessor.setDestination(destination);
        accessor.setUser(principal);
        return MessageBuilder.createMessage("{}", accessor.getMessageHeaders());
    }

    private static MessageChannel messageChannel() {
        return (message, timeout) -> true;
    }
}
