package biz.thonbecker.personal.content.platform.web;

import static org.assertj.core.api.Assertions.assertThat;

import biz.thonbecker.personal.content.platform.client.BibleVerseHttpClient;
import org.junit.jupiter.api.Test;

class BibleVerseControllerTest {

    @Test
    void selectsPreferredBsbVersionAndIncludesGreekToggle() {
        final BibleVerseHttpClient client = accept -> """
                {
                  "book": "Zechariah",
                  "chapter": "10",
                  "verse": "2",
                  "text": {
                    "WEB": "For the teraphim have spoken vanity.",
                    "BSB": "For idols speak deceit.",
                    "ASV": "For the teraphim have spoken vanity (ASV).",
                    "FBV": "Household idols give worthless answers.",
                    "Greek": "Διότι τὰ εἴδωλα ἐλάλησαν ματαιότητα."
                  }
                }
                """;
        final var controller = new BibleVerseController(client, 24, "BSB");

        final var verse = controller.getVerseOfTheDay().getBody();
        assertThat(verse).isNotNull();
        assertThat(verse.translation()).isEqualTo("BSB");
        assertThat(verse.text()).isEqualTo("For idols speak deceit. (Zechariah 10:2)");
        assertThat(verse.greekText()).isEqualTo("Διότι τὰ εἴδωλα ἐλάλησαν ματαιότητα. (Zechariah 10:2)");

        final var fragment = controller.getVerseFragment();
        assertThat(fragment).contains("<p class=\"verse-reference\">BSB</p>").contains("Show Greek");
    }

    @Test
    void fallsBackToFirstNonGreekTranslationWhenPreferredIsMissing() {
        final BibleVerseHttpClient client = accept -> """
                {
                  "book": "John",
                  "chapter": "1",
                  "verse": "1",
                  "text": {
                    "Greek": "Ἐν ἀρχῇ ἦν ὁ λόγος.",
                    "WEB": "In the beginning was the Word.",
                    "FBV": "In the beginning the Word existed."
                  }
                }
                """;
        final var controller = new BibleVerseController(client, 24, "BSB");

        final var verse = controller.getVerseOfTheDay().getBody();
        assertThat(verse).isNotNull();
        assertThat(verse.translation()).isEqualTo("WEB");
        assertThat(verse.text()).isEqualTo("In the beginning was the Word. (John 1:1)");
        assertThat(verse.greekText()).isEqualTo("Ἐν ἀρχῇ ἦν ὁ λόγος. (John 1:1)");
    }

    @Test
    void omitsGreekToggleWhenOnlyGreekTranslationIsReturned() {
        final BibleVerseHttpClient client = accept -> """
                {
                  "book": "John",
                  "chapter": "1",
                  "verse": "1",
                  "text": {
                    "Greek": "Ἐν ἀρχῇ ἦν ὁ λόγος."
                  }
                }
                """;
        final var controller = new BibleVerseController(client, 24, "BSB");

        final var verse = controller.getVerseOfTheDay().getBody();
        assertThat(verse).isNotNull();
        assertThat(verse.translation()).isEqualTo("Greek");
        assertThat(verse.text()).isEqualTo("Ἐν ἀρχῇ ἦν ὁ λόγος. (John 1:1)");
        assertThat(verse.greekText()).isNull();
        assertThat(controller.getVerseFragment()).doesNotContain("Show Greek");
    }

    @Test
    void supportsConfiguredPreferredVersionOverride() {
        final BibleVerseHttpClient client = accept -> """
                {
                  "book": "John",
                  "chapter": "1",
                  "verse": "1",
                  "text": {
                    "BSB": "In the beginning was the Word.",
                    "FBV": "In the beginning the Word existed."
                  }
                }
                """;
        final var controller = new BibleVerseController(client, 24, "FBV");

        final var verse = controller.getVerseOfTheDay().getBody();
        assertThat(verse).isNotNull();
        assertThat(verse.translation()).isEqualTo("FBV");
        assertThat(verse.text()).isEqualTo("In the beginning the Word existed. (John 1:1)");
        assertThat(verse.greekText()).isNull();
    }
}
