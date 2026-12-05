import { useId, type ReactNode, type SelectHTMLAttributes } from "react";

// KODev has no Select yet. This is a native <select> wearing the TextField's own classes
// (kd-field*), so it uses only Design System tokens and matches the TextField frame.
export interface SelectProps extends SelectHTMLAttributes<HTMLSelectElement> {
  label: ReactNode;
  hint?: ReactNode;
  error?: ReactNode;
}

export function Select({ label, hint, error, className, children, id: idProp, ...rest }: SelectProps) {
  const autoId = useId();
  const id = idProp ?? autoId;
  const msg = error ?? hint;
  return (
    <div className={["kd-field", error ? "kd-field--error" : "", className ?? ""].join(" ").trim()}>
      <label className="kd-field__label caption" htmlFor={id}>
        {label}
      </label>
      <select
        {...rest}
        id={id}
        className="kd-field__input body ui-select"
        aria-invalid={error ? true : undefined}
        aria-describedby={msg ? `${id}-msg` : undefined}
      >
        {children}
      </select>
      {msg ? (
        <p id={`${id}-msg`} className="kd-field__msg caption">
          {msg}
        </p>
      ) : null}
    </div>
  );
}
