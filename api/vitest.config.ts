import { defineConfig } from "vitest/config";
import { cloudflareTest, readD1Migrations } from "@cloudflare/vitest-plugin";

export default defineConfig({
  plugins: [
    cloudflareTest(async () => {
      const migrations = await readD1Migrations("./migrations");
      return {
        main: "./src/index.ts",
        wrangler: { configPath: "./wrangler.jsonc" },
        miniflare: {
          bindings: {
            TEST_MIGRATIONS: migrations,
            ADMIN_KEY: "test-admin-key",
            BASE_URL: "https://secreto.example.test",
            APPLE_APP_IDS: "TEAM123.com.example.app",
            ANDROID_PACKAGE: "com.example.app",
            ANDROID_SHA256_FINGERPRINTS: "AA:BB, CC:DD,EE:FF",
          },
        },
      };
    }),
  ],
  test: {
    setupFiles: ["./test/apply-migrations.ts"],
  },
});
