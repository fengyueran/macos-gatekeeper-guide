import SwiftUI

@main
struct VerificationApp: App {
    var body: some Scene {
        WindowGroup {
            VStack(spacing: 20) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.green)
                Text("Verification App")
                    .font(.largeTitle)
                    .bold()
                Text("If you see this, the app is valid!")
                    .font(.title2)
                Text("This app is Ad-hoc signed.")
                    .foregroundColor(.secondary)
            }
            .padding()
            .frame(minWidth: 400, minHeight: 300)
        }
    }
}
