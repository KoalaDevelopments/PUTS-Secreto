// KODev Design System for React (web flavor), vendored from the Design System artifact
// (https://claude.ai/artifact/V5SLQX7HqQfW5ZN3pyoBpf, project/components). See README.md.
// ui/ code imports components from here, never from window.KODev.
import type * as React from "react";
import "./setup-react";
import "./vendor/bundle.js";
import "./tokens.css"; // before the bundle CSS: the type classes must not override component rules
import "./vendor/bundle.css";
import type {
  AppBarProps, AvatarProps, BottomNavProps, ButtonProps, CardProps, CheckboxProps, DialogProps, GradientMeshProps,
  GrafismoProps, HighlightProps, IconButtonProps, IconProps, KoalitaProps, LogoProps, TagProps, TextFieldProps, ToastProps,
} from "./types";

type C<P> = (props: P) => React.ReactElement;

interface KODevBundle {
  Logo: C<LogoProps>;
  Koalita: C<KoalitaProps>;
  Button: C<ButtonProps>;
  Highlight: C<HighlightProps>;
  GradientMesh: C<GradientMeshProps>;
  Icon: (props: IconProps) => React.ReactElement | null;
  Grafismo: C<GrafismoProps>;
  IconButton: C<IconButtonProps>;
  AppBar: C<AppBarProps>;
  BottomNav: C<BottomNavProps>;
  TextField: C<TextFieldProps>;
  Checkbox: C<CheckboxProps>;
  Switch: C<CheckboxProps>;
  Radio: C<CheckboxProps>;
  Card: C<CardProps>;
  Tag: C<TagProps>;
  Dialog: C<DialogProps>;
  Sheet: C<DialogProps>;
  Toast: C<ToastProps>;
  Avatar: C<AvatarProps>;
}

const K = (window as unknown as { KODev: KODevBundle }).KODev;

export const {
  Logo, Koalita, Button, Highlight, GradientMesh, Icon, Grafismo, IconButton, AppBar, BottomNav,
  TextField, Checkbox, Switch, Radio, Card, Tag, Dialog, Sheet, Toast, Avatar,
} = K;
export type * from "./types";
