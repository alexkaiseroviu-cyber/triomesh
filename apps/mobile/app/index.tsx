import { View, StyleSheet, useWindowDimensions } from "react-native";
import StudioDOM from "../components/studio-dom";

export default function StudioScreen() {
  const { width, height } = useWindowDimensions();
  const compact = width < 700 || height < 520;
  return (
    <View style={styles.root} testID="triomesh-native-studio">
      <StudioDOM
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
