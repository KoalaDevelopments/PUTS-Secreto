import type * as React from "react";

/** The kodev logo lockup (Koalita + logotype). v1: dark backgrounds; v2: light backgrounds; white / night: single ink. */
export interface LogoProps {
  version?: 'v1' | 'v2' | 'white' | 'night';
  /** Height in px; width follows the artwork (689.65 × 176.49). Default 40. */
  height?: number;
  /** Accessible name. Default "kodev". */
  title?: string;
  /** Hide from assistive tech when a visible name sits next to it. */
  decorative?: boolean;
  className?: string;
  style?: React.CSSProperties;
}

/** The Koalita symbol on its own. */
export interface KoalitaProps {
  tone?: 'gradient' | 'white' | 'night' | 'lilac';
  /** Height in px; width follows the artwork. Default 48. */
  size?: number;
  title?: string;
  decorative?: boolean;
  className?: string;
  style?: React.CSSProperties;
}

export interface ButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: 'primary' | 'secondary' | 'ghost';
  size?: 'md' | 'sm';
  /** Renders an <a> when set. */
  href?: string;
  /** A UI icon before the label (24 px; 12 px at size sm). */
  icon?: UiIconName;
  /** Full width of its container. */
  block?: boolean;
  as?: keyof React.JSX.IntrinsicElements;
}

/** Headline in solid boxes, one per line. Pass a string with \n or an array of lines. */
export interface HighlightProps {
  tone?: 'night' | 'surface';
  size?: 'title' | 'heading-small' | 'heading' | 'heading-large';
  as?: keyof React.JSX.IntrinsicElements;
  children: string | React.ReactNode[];
  className?: string;
  style?: React.CSSProperties;
}

/** The brand gradient (four blurred palette spots) as a background; size the box yourself. */
export interface GradientMeshProps extends React.HTMLAttributes<HTMLElement> {
  as?: keyof React.JSX.IntrinsicElements;
  children?: React.ReactNode;
}

/** UI glyphs for app chrome, on an 11 x 11 pixel grid with the manual's 1-pixel stroke. */
export type UiIconName = 'arrow-left' | 'chevron-left' | 'chevron-right' | 'chevron-down' | 'menu' | 'close' | 'plus' | 'check'
  | 'search' | 'home' | 'user' | 'bell' | 'heart' | 'more';
/** The manual's eight pixel icons, one per KODev service, plus the UI glyphs. */
export type IconName = UiIconName | 'expert-craftsmanship' | 'creative-excellence' | 'mobile-animations' | 'performance-first'
  | 'ui-ux-design' | 'frontend-dev' | 'performance' | 'deployment';
export interface IconProps {
  name: IconName;
  /** Service icons only: the manual's presentation, the icon in white centred on a square palette-background tile (23 × 23 icon pixels). */
  tile?: boolean;
  /** Width and height in px. Service icons: default 34 (2 px per icon pixel); with tile, 92. UI glyphs: default 24 (2 px per pixel); use multiples of 12. */
  size?: number;
  /** Accessible name. Without it the icon is decorative (aria-hidden). */
  title?: string;
  className?: string;
  style?: React.CSSProperties;
}

/** How the grafismo draws: a CSS-like gradient in the element's own shape, made of KPixels (the kpixel.mjs generator). */
export interface GrafismoOptions {
  /** fill: the KPixels in `tone` behind the children; mask: the element itself (its background, a photo, the children) shows only through them. Default fill. */
  mode?: 'fill' | 'mask';
  /** fill only: the palette colour of the KPixels. Default primary. */
  tone?: 'primary' | 'surface' | 'secondary' | 'background' | 'white';
  /** linear: along `angle`; radial: from the centre to the closest side; edge: inward from the outline, over `depth`. Default linear. */
  gradient?: 'linear' | 'radial' | 'edge';
  /** linear only, in CSS degrees: 90 is solid on the left fading to the right, 180 solid on top fading down. Default 90. */
  angle?: number;
  /** Where the fade starts along the gradient, 0 to 1: solid before it. Default 0. */
  from?: number;
  /** Where the fade ends, 0 to 1: empty after it. Default 1. */
  to?: number;
  /** edge only: how far the fade reaches inward, in KPixels. Default 4. */
  depth?: number;
  /** radial only: the centre, as fractions of the width and height. Default 0.5. */
  cx?: number;
  cy?: number;
  /** circle draws in the circle inscribed in the box. Default: the element's box with its own border-radius. */
  shape?: 'circle';
  /** Size of one KPixel in px: 4, 6 or 8 by component, 12 or 16 on large pieces. Default 8. */
  pixel?: number;
  /** 0 = Ordenado (pure order), 1 = pure noise; 0.35 to 0.6 reads best. Default 0.35. */
  chaos?: number;
  /** uniform: the chaos spreads evenly, without clumps (blue noise); grain: it clumps like film grain (white noise). Default uniform. */
  chaosKind?: 'uniform' | 'grain';
  /** Where the chaos lives: the same everywhere, growing toward the end of the fade, or in Perlin patches. Default everywhere. */
  chaosAt?: 'everywhere' | 'tail' | 'patches';
  /** 1 snaps the density to the Ordenado steps (3/4, checker, 1/4, loose pixels); 0 fades continuously. Default 1. */
  steps?: number;
  /** How far Perlin noise waves the gradient's lines, 0 to 0.25. It never thins the solid part. Default 0.08. */
  noise?: number;
  /** Size of the Perlin waves, in KPixels. Default 6. */
  scale?: number;
  /** Picks another drawing with the same look. The same seed always draws the same KPixels. Default 1. */
  seed?: number;
  /** Animation phase, 0 to 1 (1 loops back to 0): animate it to make the waves sway. Default 0. */
  time?: number;
}
/** The brand grafismo (KPixel V2): a gradient from a palette colour to transparent, made of KPixels in the element's own box and corners. */
export interface GrafismoProps extends React.HTMLAttributes<HTMLElement>, GrafismoOptions {
  as?: keyof React.JSX.IntrinsicElements;
  children?: React.ReactNode;
}
/** Size the element yourself (width and height). mask clips the element, focus ring included: mask an inner element of anything focusable. */

/** A square button holding one UI icon. */
export interface IconButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  icon: UiIconName;
  /** Accessible name, also shown as the tooltip. Required: the button has no visible text. */
  label: string;
  /** Default ghost. */
  variant?: 'ghost' | 'primary' | 'secondary';
  /** md: 48 × 48 (touch target); sm: 40 × 40 for dense bars. Default md. */
  size?: 'md' | 'sm';
  /** A count on the icon's corner (99+ above 99), or true for a dot. 0 or false shows nothing. */
  badge?: number | boolean;
  href?: string;
  as?: keyof React.JSX.IntrinsicElements;
}

/** Top bar of a screen (56 px): leading control, title, trailing actions. */
export interface AppBarProps extends Omit<React.HTMLAttributes<HTMLElement>, 'title'> {
  /** The screen title, rendered as the page's h1. */
  title: React.ReactNode;
  /** Usually one IconButton (arrow-left to go back, menu). */
  leading?: React.ReactNode;
  /** Up to three IconButtons. */
  actions?: React.ReactNode;
  as?: keyof React.JSX.IntrinsicElements;
}

export interface BottomNavItem {
  value: string;
  label: string;
  icon: UiIconName;
  /** Renders the item as a link. */
  href?: string;
  /** A count on the icon's corner (99+ above 99), or true for a dot. */
  badge?: number | boolean;
}
/** Bottom tab bar for 3 to 5 top-level destinations. */
export interface BottomNavProps extends Omit<React.HTMLAttributes<HTMLElement>, 'onChange'> {
  items: BottomNavItem[];
  /** The value of the current destination. */
  value?: string;
  onChange?: (value: string, event: React.MouseEvent) => void;
  /** Accessible name of the nav. Default "Navegação principal". */
  label?: string;
}

/** Labelled text input with a hint or an error message below it. Other props go to the input. */
export interface TextFieldProps extends React.InputHTMLAttributes<HTMLInputElement & HTMLTextAreaElement> {
  label?: React.ReactNode;
  hint?: React.ReactNode;
  /** Error message; turns the frame danger and replaces the hint. */
  error?: React.ReactNode;
  /** Renders a textarea. */
  multiline?: boolean;
  rows?: number;
}

/** A native checkbox under a square pixel box. Other props (checked, defaultChecked, onChange, name) go to the input. */
export interface CheckboxProps extends React.InputHTMLAttributes<HTMLInputElement> {
  label?: React.ReactNode;
}
/** An on/off switch (a checkbox with role switch). Use for settings that apply at once. */
/** One option of a set, as a pixel circle. Group radios with the same name, inside a fieldset with a legend. */

/** Raised panel (bg-raised, border, radius-md). With href it is a link, with onClick a button. */
export interface CardProps extends React.HTMLAttributes<HTMLElement> {
  href?: string;
  /** Alternative form, off by default: the card's surface drawn as KPixels that dissolve at the edge (gradient edge, depth 3, pixel 8).
   * true or 'fill': a palette surface (tone primary, palette-white text); 'mask': the usual bg-raised surface and hairline.
   * An object sets any Grafismo option over those, e.g. { tone: 'surface', depth: 4, pixel: 6, chaos: 0.5 }. */
  grafismo?: boolean | 'fill' | 'mask' | GrafismoOptions;
  as?: keyof React.JSX.IntrinsicElements;
}

/** Small square label in caption caps for status and categories. */
export interface TagProps extends React.HTMLAttributes<HTMLSpanElement> {
  /** Default neutral. */
  tone?: 'neutral' | 'accent' | 'success' | 'danger';
}

/** Modal dialog on the native <dialog>: focus stays inside, Esc and a backdrop click call onClose. */
export interface DialogProps {
  /** Controlled: true shows the dialog. */
  open: boolean;
  /** Called on Esc and on a backdrop click; set open to false here. Without it the dialog only closes from its own actions. */
  onClose?: () => void;
  /** Heading, also the dialog's accessible name. */
  title?: React.ReactNode;
  /** Accessible name when there is no title. */
  label?: string;
  /** Buttons, right-aligned at the bottom; the primary action last. */
  actions?: React.ReactNode;
  children?: React.ReactNode;
  className?: string;
  style?: React.CSSProperties;
}
/** The Dialog docked to the bottom edge (up to 640 px wide, with a handle bar), for choices and short tasks on phones. Same props. */

/** Short feedback message. The app positions it and removes it when onClose fires. */
export interface ToastProps extends React.HTMLAttributes<HTMLDivElement> {
  /** Default neutral (accent stripe). danger is announced at once (role alert). */
  tone?: 'neutral' | 'success' | 'danger';
  /** One optional action, usually a ghost Button size sm ("Desfazer"). */
  action?: React.ReactNode;
  /** Shows a close button and is called by it and when duration ends. */
  onClose?: () => void;
  /** Milliseconds before onClose is called. Default none (stays until closed). */
  duration?: number;
}

/** A person's photo or initials in a circle (radius-full). */
export interface AvatarProps extends React.HTMLAttributes<HTMLSpanElement> {
  /** Photo URL. When missing or broken, the initials show. */
  src?: string;
  /** The person's name: the photo's alt text and the source of the initials. */
  name?: string;
  /** Width and height in px. Default 48. */
  size?: number;
  /** Alternative form, off by default: the circle's rim dissolves into KPixels (a radial mask from 55% of the radius; KPixel about a 24th of the size, in even px: 4 at 96).
   * An object sets the Grafismo options over those, e.g. { from: 0.4, chaos: 0.5, seed: 4 }. */
  grafismo?: boolean | Omit<GrafismoOptions, 'mode' | 'tone' | 'shape'>;
}
