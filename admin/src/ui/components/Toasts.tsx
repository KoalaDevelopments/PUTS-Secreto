import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from "react";
import { Toast } from "../kodev";

type Tone = "neutral" | "success" | "danger";
interface ToastItem {
  id: number;
  tone: Tone;
  message: ReactNode;
}

const ToastContext = createContext<(message: ReactNode, tone?: Tone) => void>(() => {});

/** One toast at a time (Design System rule), bottom right. Errors stay until closed. */
export function ToastProvider({ children }: { children: ReactNode }) {
  const [current, setCurrent] = useState<ToastItem | null>(null);
  const show = useCallback((message: ReactNode, tone: Tone = "neutral") => {
    setCurrent({ id: Date.now(), tone, message });
  }, []);
  const value = useMemo(() => show, [show]);
  return (
    <ToastContext.Provider value={value}>
      {children}
      <div className="ui-toasts">
        {current ? (
          <Toast
            key={current.id}
            tone={current.tone}
            duration={current.tone === "danger" ? undefined : 4000}
            onClose={() => setCurrent(null)}
          >
            {current.message}
          </Toast>
        ) : null}
      </div>
    </ToastContext.Provider>
  );
}

export const useToast = () => useContext(ToastContext);
