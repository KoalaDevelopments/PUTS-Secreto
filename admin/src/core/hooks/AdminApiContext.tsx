import { createContext, useContext, type ReactNode } from "react";
import { adminApi as defaultAdminApi, type AdminApi } from "../api/admin";

const AdminApiContext = createContext<AdminApi>(defaultAdminApi);

/** Lets tests (or a mock mode) swap the API implementation. */
export function AdminApiProvider({ api, children }: { api: AdminApi; children: ReactNode }) {
  return <AdminApiContext.Provider value={api}>{children}</AdminApiContext.Provider>;
}

export const useAdminApi = () => useContext(AdminApiContext);
