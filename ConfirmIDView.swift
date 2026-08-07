import SwiftUI

struct ConfirmIDView: View {
    let postingID: String
    let onConfirm: () -> Void
    let onRescan: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Text("Confirm Posting-ID")
                .font(.title2)
                .fontWeight(.semibold)

            Text(postingID)
                .font(.system(size: 28, weight: .bold, design: .monospaced))
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)

            HStack(spacing: 16) {
                Button {
                    onRescan()
                } label: {
                    Label("Rescan", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    onConfirm()
                } label: {
                    Label("Confirm", systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal)

            Spacer()
        }
        .padding(.top, 24)
    }
}

#Preview {
    ConfirmIDView(postingID: "12345678-0001-1", onConfirm: {}, onRescan: {})
}
