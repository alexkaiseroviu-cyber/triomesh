"use dom";

import "../../../src/styles.css";
import App from "../../../src/App";

export default function StudioDOM({
  compact,
  dom,
}: {
  compact: boolean;
  dom?: import("expo/dom").DOMProps;
}) {
  return (
    <main
      data-native-shell="true"
      data-compact={compact ? "true" : "false"}
      style={{ width: "100%", height: "100%", overflow: "hidden" }}
    >
      <App />
    </main>
  );
}
