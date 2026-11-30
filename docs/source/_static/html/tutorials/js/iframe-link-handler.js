// iframe-link-handler.js
(() => {
  // Tutorials link to the online docs with absolute "latest" URLs so the
  // links also work when a live script is opened in MATLAB.
  const LATEST_DOCS_URL = "https://matnwb.readthedocs.io/en/latest/";
  const STATIC_PREFIX = "/_static/html/";
  const PAGES_PREFIX  = "/pages/";

  const isEmbedded = window.self !== window.top;
  const here = window.location.pathname;

  // Root of the docs build this page belongs to, e.g. "/en/v2.12.0/".
  // Tutorial HTMLs are always served from "<docs root>/_static/html/".
  // A page opened from disk gets no docs root: an exported HTML in
  // "docs/source" has no built pages next to it.
  const isServed = /^https?:$/.test(window.location.protocol);
  const staticIndex = here.indexOf(STATIC_PREFIX);
  const docsRoot = isServed && staticIndex >= 0 ? here.slice(0, staticIndex + 1) : null;

  function rewriteLinks(root = document) {
    root.querySelectorAll("a[href]").forEach(a => {
      const href = a.getAttribute("href");

      // Keep readers in the docs version they are reading.
      if (docsRoot && href.startsWith(LATEST_DOCS_URL)) {
        a.href = docsRoot + href.slice(LATEST_DOCS_URL.length);
      }

      if (!isEmbedded) return;

      if (href.startsWith("https:") || href.endsWith(".html")) {
        a.setAttribute("target", "_top");
      }

      const isRelativeHtml = href.endsWith(".html") && !/^[a-z]+:\/\//i.test(href);
      if (isRelativeHtml) {
        const base = here
          .replace(STATIC_PREFIX, PAGES_PREFIX)
          .replace(/[^/]+$/, "");
        a.href = base + href.replace(/^\.\//, "");
      }
    });
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", () => rewriteLinks());
  } else {
    rewriteLinks();
  }
})();
