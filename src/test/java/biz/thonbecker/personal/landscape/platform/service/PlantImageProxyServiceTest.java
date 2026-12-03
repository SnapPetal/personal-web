package biz.thonbecker.personal.landscape.platform.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.net.InetAddress;
import org.junit.jupiter.api.Test;

class PlantImageProxyServiceTest {

    @Test
    void allowsOnlyPerenualHosts() {
        assertThat(PlantImageProxyService.isAllowedHost("perenual.com")).isTrue();
        assertThat(PlantImageProxyService.isAllowedHost("cdn.perenual.com")).isTrue();
        assertThat(PlantImageProxyService.isAllowedHost("evil-perenual.com")).isFalse();
        assertThat(PlantImageProxyService.isAllowedHost("perenual.com.evil.test"))
                .isFalse();
        assertThat(PlantImageProxyService.isAllowedHost("169.254.169.254")).isFalse();
        assertThat(PlantImageProxyService.isAllowedHost("localhost")).isFalse();
    }

    @Test
    void rejectsNonHttpsOrDisallowedHosts() {
        assertThatThrownBy(() -> PlantImageProxyService.validateAllowedUri("http://perenual.com/image.jpg"))
                .isInstanceOf(IllegalArgumentException.class);
        assertThatThrownBy(() -> PlantImageProxyService.validateAllowedUri("https://169.254.169.254/latest/meta-data/"))
                .isInstanceOf(IllegalArgumentException.class);
        assertThatThrownBy(() -> PlantImageProxyService.validateAllowedUri("https://perenual.com:8443/image.jpg"))
                .isInstanceOf(IllegalArgumentException.class);
        assertThatThrownBy(() -> PlantImageProxyService.validateAllowedUri("https://user@perenual.com/image.jpg"))
                .isInstanceOf(IllegalArgumentException.class);
    }

    @Test
    void blocksLoopbackLinkLocalPrivateAndCgnatAddresses() throws Exception {
        assertThat(PlantImageProxyService.isPublicAddress(InetAddress.getByName("127.0.0.1")))
                .isFalse();
        assertThat(PlantImageProxyService.isPublicAddress(InetAddress.getByName("169.254.169.254")))
                .isFalse();
        assertThat(PlantImageProxyService.isPublicAddress(InetAddress.getByName("10.0.0.5")))
                .isFalse();
        assertThat(PlantImageProxyService.isPublicAddress(InetAddress.getByName("192.168.1.1")))
                .isFalse();
        assertThat(PlantImageProxyService.isPublicAddress(InetAddress.getByName("100.64.0.1")))
                .isFalse();
        assertThat(PlantImageProxyService.isPublicAddress(InetAddress.getByName("fd00::1")))
                .isFalse();
        assertThat(PlantImageProxyService.isPublicAddress(InetAddress.getByName("93.184.216.34")))
                .isTrue();
    }
}
