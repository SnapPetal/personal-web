package biz.thonbecker.personal.shared.platform.configuration;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import javax.xml.parsers.DocumentBuilderFactory;
import org.junit.jupiter.api.Test;

class OpenSearchDescriptorTest {

    private static final Path DESCRIPTOR = Path.of("src/main/resources/static/opensearch.xml");

    @Test
    void descriptorIsValidOpenSearchXmlForSearchSubdomain() throws Exception {
        final var factory = DocumentBuilderFactory.newInstance();
        factory.setNamespaceAware(true);
        final var document = factory.newDocumentBuilder().parse(DESCRIPTOR.toFile());
        final var root = document.getDocumentElement();

        assertThat(root.getLocalName()).isEqualTo("OpenSearchDescription");
        assertThat(root.getNamespaceURI()).isEqualTo("http://a9.com/-/spec/opensearch/1.1/");
        final var shortName = root.getElementsByTagNameNS("http://a9.com/-/spec/opensearch/1.1/", "ShortName")
                .item(0)
                .getTextContent();
        assertThat(shortName).isEqualTo("Thon Search");
        assertThat(shortName.length()).isLessThanOrEqualTo(16);
        assertThat(root.getElementsByTagNameNS("http://a9.com/-/spec/opensearch/1.1/", "LongName")
                        .item(0)
                        .getTextContent())
                .isEqualTo("Thon Becker Search");

        final var urls = root.getElementsByTagNameNS("http://a9.com/-/spec/opensearch/1.1/", "Url");
        assertThat(urls.getLength()).isGreaterThanOrEqualTo(2);

        var hasHtmlSearch = false;
        var hasSuggestions = false;
        for (var i = 0; i < urls.getLength(); i++) {
            final var attributes = urls.item(i).getAttributes();
            final var type = attributes.getNamedItem("type").getNodeValue();
            final var template = attributes.getNamedItem("template").getNodeValue();
            if ("text/html".equals(type) && "https://search.thonbecker.biz/search?q={searchTerms}".equals(template)) {
                hasHtmlSearch = true;
            }
            if ("application/x-suggestions+json".equals(type)
                    && "https://search.thonbecker.biz/autocompleter?q={searchTerms}".equals(template)) {
                hasSuggestions = true;
            }
        }
        assertThat(hasHtmlSearch).isTrue();
        assertThat(hasSuggestions).isTrue();
    }

    @Test
    void staticPagesAndSharedThymeleafFragmentAdvertiseOpenSearch() throws Exception {
        for (final var page : List.of(
                Path.of("static-site/index.html"),
                Path.of("static-site/religious-freedom.html"),
                Path.of("static-site/privacy.html"))) {
            final var html = Files.readString(page);
            assertThat(html)
                    .as("OpenSearch discovery link in %s", page)
                    .contains("rel=\"search\"")
                    .contains("type=\"application/opensearchdescription+xml\"")
                    .contains("title=\"Thon Search\"")
                    .contains("href=\"/opensearch.xml\"");
        }

        final var assetsFragment = Files.readString(Path.of("src/main/resources/templates/fragments/assets.html"));
        assertThat(assetsFragment)
                .contains("rel=\"search\"")
                .contains("type=\"application/opensearchdescription+xml\"")
                .contains("title=\"Thon Search\"")
                .contains("th:href=\"@{/opensearch.xml}\"");
    }
}
