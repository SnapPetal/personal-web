(() => {
  function headerControls() {
    return {
      menu: document.querySelector("[data-menu-toggle]"),
      navigation: document.querySelector("#primary-navigation"),
    };
  }

  function closeMenu(menu, navigation) {
    navigation.classList.remove("is-open");
    menu.setAttribute("aria-expanded", "false");
    menu.setAttribute("aria-label", "Open navigation");
  }

  document.addEventListener("click", (event) => {
    const { menu, navigation } = headerControls();
    if (!menu || !navigation) {
      return;
    }
    if (menu.contains(event.target)) {
      const open = navigation.classList.toggle("is-open");
      menu.setAttribute("aria-expanded", String(open));
      menu.setAttribute(
        "aria-label",
        open ? "Close navigation" : "Open navigation"
      );
      return;
    }
    if (navigation.contains(event.target)) {
      if (event.target.closest("a")) {
        closeMenu(menu, navigation);
      }
      return;
    }
    closeMenu(menu, navigation);
  });

  document.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") {
      return;
    }
    const { menu, navigation } = headerControls();
    if (!menu || !navigation) {
      return;
    }
    closeMenu(menu, navigation);
    menu.focus();
  });
})();

(() => {
  const mq = window.matchMedia("(prefers-reduced-motion: reduce)");
  let container = null;

  const createSnow = () => {
    const header = document.querySelector(".site-header");
    if (!header || document.querySelector(".site-header-snow")) return;

    container = document.createElement("div");
    container.className = "site-header-snow";
    container.setAttribute("aria-hidden", "true");
    container.setAttribute("role", "presentation");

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

      container.appendChild(flake);
    }

    header.prepend(container);
  };

  const removeSnow = () => {
    if (container) {
      container.remove();
      container = null;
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
})();
