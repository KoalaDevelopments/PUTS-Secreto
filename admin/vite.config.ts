/// <reference types="vitest/config" />
import { defineConfig, loadEnv, type ProxyOptions } from "vite";
import react from "@vitejs/plugin-react";
import { fileURLToPath, URL } from "node:url";

// The admin panel only runs locally (vite dev / vite preview) on the admin's Mac.
// The browser calls same-origin `/api/*`; this proxy forwards to API_BASE_URL and
// injects `Authorization: Bearer ADMIN_KEY` server-side, so the key never reaches the
// JS bundle and the API needs no CORS for /admin/*.
export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), ""); // "" = also load non-VITE_ vars (kept server-side)
  const target = env.API_BASE_URL || "https://secreto.puts.koaladevelopments.com";
  const adminKey = env.ADMIN_KEY ?? "";

  if (!adminKey && mode !== "test") {
    console.warn("[admin] ADMIN_KEY is empty: copy .env.example to .env.local. Admin calls will get 401.");
  }

  const apiProxy: Record<string, ProxyOptions> = {
    "/api": {
      target,
      changeOrigin: true,
      rewrite: (path) => path.replace(/^\/api/, ""),
      headers: adminKey ? { Authorization: `Bearer ${adminKey}` } : {},
    },
  };

  return {
    plugins: [react()],
    resolve: {
      alias: { "@core": fileURLToPath(new URL("./src/core", import.meta.url)) },
    },
    define: {
      // Public, non-secret: used only to build share links as a fallback.
      __PUBLIC_BASE_URL__: JSON.stringify(target),
    },
    server: { host: "127.0.0.1", port: 5173, proxy: apiProxy },
    preview: { host: "127.0.0.1", port: 4173, proxy: apiProxy },
    test: {
      environment: "jsdom",
      include: ["src/**/*.test.{ts,tsx}"],
    },
  };
});
