import SwiftUI

private enum StudioPalette {
    static let background = Color(red: 8 / 255, green: 9 / 255, blue: 11 / 255)
    static let panel = Color(red: 23 / 255, green: 25 / 255, blue: 29 / 255)
    static let accent = Color(red: 139 / 255, green: 92 / 255, blue: 246 / 255)
    static let secondary = Color(red: 161 / 255, green: 161 / 255, blue: 169 / 255)
}

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("TRIOMESH")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("iOS STUDIO")
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(StudioPalette.accent)
            Spacer()
            VStack(spacing: 10) {
                Text("3D WORKSPACE")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Native iOS target initialized")
                    .font(.system(size: 12))
                    .foregroundStyle(StudioPalette.secondary)
                Text("Modeling engine integration is the next implementation milestone.")
                    .font(.system(size: 11))
                    .foregroundStyle(StudioPalette.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 18))
            Spacer()
            Text("IOS • NATIVE SWIFTUI")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(StudioPalette.secondary)
        }
        .padding(24)
        .background(StudioPalette.background.ignoresSafeArea())
    }
}
