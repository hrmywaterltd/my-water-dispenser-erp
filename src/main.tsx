import React from "react";
import { createRoot } from "react-dom/client";
import App from "../App";
import "../style.css";
createRoot(document.getElementById("root")!).render(<React.StrictMode><App /></React.StrictMode>);

// Remove any legacy service worker that could keep serving stale ERP assets.
if ("serviceWorker" in navigator) {
  window.addEventListener("load", async () => {
    try {
      const registrations = await navigator.serviceWorker.getRegistrations();
      const cacheKeys = "caches" in window ? await caches.keys() : [];
      if (registrations.length || cacheKeys.length) {
        await Promise.all(registrations.map((registration) => registration.unregister()));
        if ("caches" in window) await Promise.all(cacheKeys.map((key) => caches.delete(key)));
        if (sessionStorage.getItem("mw-legacy-cache-cleared") !== "1") {
          sessionStorage.setItem("mw-legacy-cache-cleared", "1");
          window.location.reload();
        }
      }
    } catch (error) {
      console.error("Legacy service worker cleanup failed:", error);
    }
  });
}
