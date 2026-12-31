// SPDX-FileCopyrightText: 2026-2027 ASPTechnologies Incorporation
// SPDX-License-Identifier: MIT

{{flutter_js}}
{{flutter_build_config}}

// Serve the CanvasKit renderer with the application instead of from Google's servers.
_flutter.loader.load({
  config: { canvasKitBaseUrl: "canvaskit/" },
});
