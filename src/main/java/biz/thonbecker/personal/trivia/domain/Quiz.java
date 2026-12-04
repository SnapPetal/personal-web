package biz.thonbecker.personal.trivia.domain;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class Quiz {
    private final Long id;
    private final String title;
    private final List<Question> questions;
    private final int timePerQuestionInSeconds;
    private final QuizDifficulty difficulty;
    private final List<Player> players = new ArrayList<>();
    private final Map<Long, Set<String>> answeredByQuestion = new HashMap<>();
    private QuizStatus status = QuizStatus.CREATED;
    private int currentQuestionIndex = -1;
    private String creatorId; // ID of the player who created the quiz

    public Quiz(
            Long id, String title, List<Question> questions, int timePerQuestionInSeconds, QuizDifficulty difficulty) {
        this.id = id;
        this.title = title;
        this.questions = questions;
        this.timePerQuestionInSeconds = timePerQuestionInSeconds;
        this.difficulty = difficulty;
    }

    public Question getCurrentQuestion() {
        if (currentQuestionIndex >= 0 && currentQuestionIndex < questions.size()) {
            return questions.get(currentQuestionIndex);
        }
        return null;
    }

    public synchronized boolean recordAnswer(final Long questionId, final String playerId) {
        return answeredByQuestion
                .computeIfAbsent(questionId, ignored -> new HashSet<>())
                .add(playerId);
    }

    public void nextQuestion() {
        if (currentQuestionIndex < questions.size() - 1) {
            currentQuestionIndex++;
        } else {
            status = QuizStatus.COMPLETED;
        }
    }
}
