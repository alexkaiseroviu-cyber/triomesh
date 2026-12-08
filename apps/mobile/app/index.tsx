import { View, StyleSheet, useWindowDimensions } from "react-native";
import * as Haptics from "expo-haptics";
import type { FeedbackKind } from "../../../src/feedback";
import StudioDOM from "../components/studio-dom";

export default function StudioScreen() {
  const { width, height } = useWindowDimensions();
  const compact = width < 700 || height < 520;
  return (
    <View style={styles.root} testID="triomesh-native-studio">
      <StudioDOM
        onNativeHaptic={async (kind: FeedbackKind, intensity: number) => {
          const style = intensity < 0.34 ? Haptics.ImpactFeedbackStyle.Light : intensity < 0.72 ? Haptics.ImpactFeedbackStyle.Medium : Haptics.ImpactFeedbackStyle.Heavy;
          if (kind === "selection") await Haptics.selectionAsync();
          else if (kind === "error") await Haptics.notificationAsync(Haptics.NotificationFeedbackType.Error);
          else if (kind === "confirm" || kind === "create") await Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success);
          else await Haptics.impactAsync(style);
        }}
        dom={{
          scrollEnabled: false,
          contentInsetAdjustmentBehavior: "never",
          style: { width: "100%", height: "100%" },
        }}
        compact={compact}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: "#000000" },
});
