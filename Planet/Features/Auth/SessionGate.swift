import SwiftUI

struct SessionGate: View {
    @EnvironmentObject private var sessionStore: SessionStore

    var body: some View {
        Group {
            if isUIPreview {
                RootView()
            } else if sessionStore.isBootstrapping {
                LaunchPlaceholder()
            } else if sessionStore.isAuthenticated {
                RootView()
            } else {
                LoginView()
            }
        }
    }

    private var isUIPreview: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        return arguments.contains("-previewPlants")
            || arguments.contains("-previewToday")
            || arguments.contains("-previewSettings")
            || arguments.contains("-previewAdd")
            || arguments.contains("-previewDetail")
    }
}

private struct LaunchPlaceholder: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 36))
                .foregroundStyle(Palette.leaf)
            ProgressView()
                .tint(Palette.leaf)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .planetScreen()
    }
}
