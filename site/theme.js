// Theme: follow the system until the visitor picks one, then remember the pick.
// Loaded from <head> without defer so a saved theme is applied before the first paint.
(function () {
  "use strict";

  var KEY = "theme";
  var root = document.documentElement;
  var systemDark = window.matchMedia("(prefers-color-scheme: dark)");

  function read() {
    try {
      return window.localStorage.getItem(KEY);
    } catch (e) {
      return null; // storage blocked (private mode, strict settings): just follow the system
    }
  }

  function write(value) {
    try {
      window.localStorage.setItem(KEY, value);
    } catch (e) {
      // not saved; the choice still applies until the page is closed
    }
  }

  function current() {
    return root.dataset.theme || (systemDark.matches ? "dark" : "light");
  }

  var saved = read();
  if (saved === "light" || saved === "dark") {
    root.dataset.theme = saved;
  }

  document.addEventListener("DOMContentLoaded", function () {
    var button = document.getElementById("theme-toggle");
    if (!button) {
      return;
    }

    function sync() {
      button.setAttribute("aria-pressed", String(current() === "dark"));
    }

    button.addEventListener("click", function () {
      var next = current() === "dark" ? "light" : "dark";
      root.dataset.theme = next;
      write(next);
      sync();
    });

    systemDark.addEventListener("change", sync);
    sync();
    button.hidden = false;
  });
})();
