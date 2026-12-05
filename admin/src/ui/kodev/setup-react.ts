// The KODev bundle is a classic script that reads React from window at load time.
// This module must be imported before ./vendor/bundle.js (ES imports run in order).
import * as React from "react";

(window as unknown as { React: typeof React }).React = React;
