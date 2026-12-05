import type { ReactNode } from "react";
import { Icon, Logo } from "../kodev";
import { paths } from "../router";

/** Desktop frame: brand bar on top, content on the web grid (max 1200px, centered). */
export function Shell({ children }: { children: ReactNode }) {
  return (
    <div className="ui-shell body">
      <header className="ui-topbar">
        <div className="ui-container ui-topbar__inner">
          <a href={paths.list} className="ui-topbar__brand" aria-label="PUTS Secreto, início">
            <Logo height={24} decorative />
            <span className="caption ui-topbar__product">PUTS Secreto · Admin</span>
          </a>
        </div>
      </header>
      <main className="ui-container ui-main">{children}</main>
    </div>
  );
}

/** Page heading row: optional back link, h1 and actions on the right. */
export function PageHeader({ title, back, actions, meta }: { title: ReactNode; back?: { href: string; label: string }; actions?: ReactNode; meta?: ReactNode }) {
  return (
    <div className="ui-pagehead">
      {back ? (
        <a className="ui-back caption" href={back.href}>
          <Icon name="arrow-left" size={12} />
          {back.label}
        </a>
      ) : null}
      <div className="ui-pagehead__row">
        <div className="ui-pagehead__title">
          <h1 className="heading">{title}</h1>
          {meta ? <div className="ui-pagehead__meta">{meta}</div> : null}
        </div>
        {actions ? <div className="ui-pagehead__actions">{actions}</div> : null}
      </div>
    </div>
  );
}

export function Section({ title, description, children, actions }: { title: string; description?: ReactNode; children: ReactNode; actions?: ReactNode }) {
  return (
    <section className="ui-section" aria-label={title}>
      <div className="ui-section__head">
        <div>
          <h2 className="title ui-accent">{title}</h2>
          {description ? <p className="body ui-muted">{description}</p> : null}
        </div>
        {actions}
      </div>
      {children}
    </section>
  );
}
