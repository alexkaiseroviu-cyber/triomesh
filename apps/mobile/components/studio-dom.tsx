"use dom";

import "../../../src/styles.css";
import App from "../../../src/App";
import { useEffect } from "react";
import { setNativeHapticHandler, type FeedbackKind } from "../../../src/feedback";

export default function StudioDOM({
  compact,
  dom,
  onNativeHaptic,
}: {
  compact: boolean;
  dom?: import("expo/dom").DOMProps;
  onNativeHaptic?: (kind: FeedbackKind, intensity: number) => Promise<void>;
}) {
  useEffect(() => {
    setNativeHapticHandler(onNativeHaptic);
    return () => setNativeHapticHandler(undefined);
  }, [onNativeHaptic]);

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
