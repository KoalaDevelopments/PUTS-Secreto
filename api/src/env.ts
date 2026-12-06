export interface Env {
  DB: D1Database;
  /** Static assets (landing + web app). Absent when running without assets. */
  ASSETS?: Fetcher;
  ADMIN_KEY: string;
  BASE_URL: string;
  ADMIN_ORIGINS: string;
  APPLE_APP_IDS: string;
  ANDROID_PACKAGE: string;
  ANDROID_SHA256_FINGERPRINTS: string;
}

export interface Vars {
  participantId: string;
  eventId: string;
}

export type AppEnv = { Bindings: Env; Variables: Vars };
