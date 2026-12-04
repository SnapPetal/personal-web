package biz.thonbecker.personal.trivia.platform;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import biz.thonbecker.personal.trivia.domain.Player;
import biz.thonbecker.personal.trivia.domain.Question;
import biz.thonbecker.personal.trivia.domain.QuizDifficulty;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.context.ApplicationEventPublisher;

class TriviaServiceSecurityTest {

    @Test
    void rejectsNonCreatorAdvancingToNextQuestion() {
        final var generator = mock(QuestionGenerator.class);
        when(generator.generateQuestions(2, QuizDifficulty.EASY))
                .thenReturn(List.of(
                        new Question(1L, "Q1", List.of("A", "B"), 0), new Question(2L, "Q2", List.of("A", "B"), 1)));
        final var service =
                new TriviaService(generator, mock(QuizResultRepository.class), mock(ApplicationEventPublisher.class));

        final var quiz = service.createTriviaQuiz("Budget Basics", 2, QuizDifficulty.EASY, "host-1");
        service.startQuiz(quiz.getId(), "host-1");

        assertThatThrownBy(() -> service.nextQuestion(quiz.getId(), "other-player"))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("creator");

        final var advanced = service.nextQuestion(quiz.getId(), "host-1");
        assertThat(advanced.currentQuestion().id()).isEqualTo(2L);
    }

    @Test
    void deduplicatesMultipleAnswerSubmissionsForTheSameQuestion() {
        final var generator = mock(QuestionGenerator.class);
        when(generator.generateQuestions(1, QuizDifficulty.EASY))
                .thenReturn(List.of(new Question(10L, "Q1", List.of("A", "B"), 0)));
        final var service =
                new TriviaService(generator, mock(QuizResultRepository.class), mock(ApplicationEventPublisher.class));

        final var quiz = service.createTriviaQuiz("Budget Basics", 1, QuizDifficulty.EASY, "host-1");
        final var player = new Player();
        player.setId("player-1");
        player.setName("Alice");
        service.addPlayer(quiz.getId(), player);
        service.startQuiz(quiz.getId(), "host-1");

        service.submitAnswer(quiz.getId(), "player-1", 10L, 0);
        service.submitAnswer(quiz.getId(), "player-1", 10L, 0);
        service.submitAnswer(quiz.getId(), "player-1", 10L, 0);

        assertThat(player.getScore()).isEqualTo(100);
    }
}
