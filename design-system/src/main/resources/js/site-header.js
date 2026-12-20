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
  const isInSeason = () => {
    const now = new Date();
    const month = now.getMonth();
    const day = now.getDate();
    return month === 11 || (month === 0 && day === 1);
  };

  const HIDDEN_KEY = "site-header-snow-hidden";
  const mq = window.matchMedia("(prefers-reduced-motion: reduce)");
  let container = null;
  let hideBtn = null;

  const removeSnow = () => {
    if (container) {
      container.remove();
      container = null;
    }
    if (hideBtn) {
      hideBtn.remove();
      hideBtn = null;
    }
  };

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

    const driftSvg = document.createElementNS(
      "http://www.w3.org/2000/svg",
      "svg"
    );
    driftSvg.setAttribute("class", "snow-drift");
    driftSvg.setAttribute("aria-hidden", "true");
    driftSvg.setAttribute("viewBox", "0 0 1200 12");
    driftSvg.setAttribute("preserveAspectRatio", "none");

    const driftPath = document.createElementNS(
      "http://www.w3.org/2000/svg",
      "path"
    );
    driftPath.setAttribute(
      "d",
      "M0,12 C50,10 100,7 150,9 C200,11 250,5 300,7 C350,9 400,4 450,6 C500,8 550,11 600,9 C650,7 700,3 750,5 C800,7 850,10 900,8 C950,6 1000,4 1050,7 C1100,10 1150,8 1200,9 L1200,12 Z"
    );
    driftSvg.appendChild(driftPath);
    container.appendChild(driftSvg);

    header.prepend(container);

    hideBtn = document.createElement("button");
    hideBtn.className = "snow-hide-btn";
    hideBtn.setAttribute("type", "button");
    hideBtn.textContent = "Hide snow";
    hideBtn.addEventListener("click", () => {
      try {
        localStorage.setItem(HIDDEN_KEY, "1");
      } catch (_) {
        // localStorage unavailable (private browsing or security restrictions)
      }
      removeSnow();
    });
    header.appendChild(hideBtn);
  };

  let isHidden = false;
  try {
    isHidden = localStorage.getItem(HIDDEN_KEY) === "1";
  } catch (_) {
    // localStorage unavailable
  }

  if (isInSeason() && !mq.matches && !isHidden) {
    createSnow();
  }

  if (typeof mq.addEventListener === "function") {
    mq.addEventListener("change", (e) => {
      if (e.matches) {
        removeSnow();
      } else if (isInSeason()) {
        let hidden = false;
        try {
          hidden = localStorage.getItem(HIDDEN_KEY) === "1";
        } catch (_) {
          // localStorage unavailable
        }
        if (!hidden) {
          createSnow();
        }
      }
    });
  }
})();
