import SwiftUI

struct ContentView: View {
    var body: some View {
        AskView(flow: AskFlow(certificates: .sample))
    }
}

#if DEBUG
#Preview {
    ContentView()
}
#endif
