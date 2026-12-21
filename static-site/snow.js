/*
 * Seasonal header snow (issue #400).
 * SYNC: this file exists in two identical copies —
 *   design-system/src/main/resources/js/snow.js (WebJar / Spring app)
 *   static-site/snow.js (static site, copied verbatim at deploy)
 * There is no build step that generates one from the other, so any edit
 * must be applied to BOTH copies byte-for-byte.
 */
(() => {
  // Season window: all of December through January 1 (local time).
  const isInSeason = (date = new Date()) => {
    const month = date.getMonth();
    const day = date.getDate();
    return month === 11 || (month === 0 && day === 1);
  };

  const HIDDEN_KEY = "site-header-snow-hidden";

  const isHidden = (storage) => {
    try {
      return (storage || localStorage).getItem(HIDDEN_KEY) === "1";
    } catch (_) {
      // localStorage unavailable (private browsing or security restrictions);
      // the hide choice simply cannot persist in that case.
      return false;
    }
  };

  const rememberHidden = (storage) => {
    try {
      (storage || localStorage).setItem(HIDDEN_KEY, "1");
      return true;
    } catch (_) {
      // See isHidden: persistence is best-effort only.
      return false;
    }
  };

  // Allow the lightweight Node test to import the pure helpers.
  if (typeof module !== "undefined" && module.exports) {
    module.exports = { isInSeason, isHidden, rememberHidden, HIDDEN_KEY };
  }
  if (typeof window === "undefined" || typeof document === "undefined") {
    return;
  }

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
    if (
      !header ||
      container ||
      hideBtn ||
      document.querySelector(".site-header-snow") ||
      document.querySelector(".snow-hide-btn")
    ) {
      return;
    }
    container = document.createElement("div");
    container.id = "site-header-snow";
    container.className = "site-header-snow";
    container.setAttribute("aria-hidden", "true");
    container.setAttribute("role", "presentation");

    for (let i = 0; i < 28; i += 1) {
      const flake = document.createElement("span");
      flake.className = "snowflake";
      const x = Math.random() * 96 + 2;
      const size = Math.random() * 3 + 3;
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
    driftSvg.setAttribute("viewBox", "0 0 1200 28");
    driftSvg.setAttribute("preserveAspectRatio", "none");

    const driftPath = document.createElementNS(
      "http://www.w3.org/2000/svg",
      "path"
    );
    driftPath.setAttribute(
      "d",
      "M0,28 C60,18 110,8 170,14 C230,20 280,4 340,10 C400,16 450,2 520,9 C590,16 640,6 710,12 C780,18 830,3 900,10 C970,17 1020,7 1080,13 C1130,18 1170,12 1200,16 L1200,28 Z"
    );
    driftSvg.appendChild(driftPath);
    container.appendChild(driftSvg);

    header.prepend(container);

    hideBtn = document.createElement("button");
    hideBtn.className = "snow-hide-btn";
    hideBtn.setAttribute("type", "button");
    hideBtn.setAttribute("aria-controls", "site-header-snow");
    hideBtn.setAttribute("aria-label", "Hide snow decoration");
    hideBtn.textContent = "Hide snow";
    hideBtn.addEventListener("click", () => {
      rememberHidden();
      removeSnow();
    });
    header.appendChild(hideBtn);
  };

  const maybeCreateSnow = () => {
    if (isInSeason() && !mq.matches && !isHidden()) {
      createSnow();
    }
  };

  // Robust to script placement: with `defer` the header already exists,
  // but if the script is ever loaded earlier, wait for the DOM.
  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", maybeCreateSnow, {
      once: true,
    });
  } else {
    maybeCreateSnow();
  }

  if (typeof mq.addEventListener === "function") {
    mq.addEventListener("change", (e) => {
      if (e.matches) {
        removeSnow();
      } else {
        maybeCreateSnow();
      }
    });
  }
})();
