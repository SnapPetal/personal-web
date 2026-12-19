(() => {
  addEventListener("DOMContentLoaded", () => {
    const menu = document.querySelector("[data-menu-toggle]");
    const navigation = document.querySelector("#primary-navigation");
    if (menu && navigation) {
      const closeMenu = () => {
        navigation.classList.remove("is-open");
        menu.setAttribute("aria-expanded", "false");
        menu.setAttribute("aria-label", "Open navigation");
      };
      menu.addEventListener("click", () => {
        const open = navigation.classList.toggle("is-open");
        menu.setAttribute("aria-expanded", String(open));
        menu.setAttribute("aria-label", open ? "Close navigation" : "Open navigation");
      });
      navigation.addEventListener("click", (event) => {
        if (event.target.closest("a")) {
          closeMenu();
        }
      });
      document.addEventListener("click", (event) => {
        if (!navigation.contains(event.target) && !menu.contains(event.target)) {
          closeMenu();
        }
      });
      document.addEventListener("keydown", (event) => {
        if (event.key === "Escape") {
          closeMenu();
          menu.focus();
        }
      });
    }
    document.addEventListener("click", (event) => {
      const toggle = event.target.closest(".verse-toggle");
      if (!toggle) return;
      const text = document.querySelector(".verse-text");
      const greek = text.textContent === toggle.dataset.english;
      text.textContent = greek ? toggle.dataset.greek : toggle.dataset.english;
      text.classList.toggle("greek", greek);
      if (greek) {
        text.setAttribute("lang", "grc");
      } else {
        text.removeAttribute("lang");
      }
      toggle.textContent = greek ? "Show English" : "Show Greek";
    });

    const mq = window.matchMedia("(prefers-reduced-motion: reduce)");
    let snowContainer = null;

    const createSnow = () => {
      const header = document.querySelector(".site-header");
      if (!header || document.querySelector(".site-header-snow")) return;

      snowContainer = document.createElement("div");
      snowContainer.className = "site-header-snow";
      snowContainer.setAttribute("aria-hidden", "true");
      snowContainer.setAttribute("role", "presentation");

      for (let i = 0; i < 18; i += 1) {
        const flake = document.createElement("span");
        flake.className = "snowflake";
        const x = Math.random() * 96 + 2;
        const size = Math.random() * 2 + 2;
        const dur = Math.random() * 3 + 3.5;
        const delay = -(Math.random() * dur);
        const drift = Math.random() * 24 - 12;

        flake.style.setProperty("--snow-x", `${x.toFixed(1)}%`);
        flake.style.setProperty("--snow-size", `${size.toFixed(1)}px`);
        flake.style.setProperty("--snow-dur", `${dur.toFixed(1)}s`);
        flake.style.setProperty("--snow-delay", `${delay.toFixed(1)}s`);
        flake.style.setProperty("--snow-drift", `${drift.toFixed(1)}px`);

        snowContainer.appendChild(flake);
      }

      header.prepend(snowContainer);
    };

    const removeSnow = () => {
      if (snowContainer) {
        snowContainer.remove();
        snowContainer = null;
      }
    };

    if (!mq.matches) {
      createSnow();
    }

    if (typeof mq.addEventListener === "function") {
      mq.addEventListener("change", (e) => {
        if (e.matches) {
          removeSnow();
        } else {
          createSnow();
        }
      });
    }
  });
})();
