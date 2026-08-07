import SwiftUI

struct SuccessView: View {
    let session: PackingSession
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(.green)
                .padding(.top, 40)

            Text("Posting Saved")
                .font(.title2)
                .fontWeight(.semibold)

            Text(session.postingID)
                .font(.system(size: 24, weight: .bold, design: .monospaced))
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)

            VStack(spacing: 6) {
                if let date = session.savedAt {
                    Text("Saved at \(timeString(from: date))")
                        .foregroundStyle(.secondary)
                }
                Text(session.city)
                    .foregroundStyle(.secondary)
            }

            Text("Files are available via Files app → On My iPhone → Ozon Packing")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button {
                onDone()
            } label: {
                Label("New Posting", systemImage: "plus.circle")
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal)

            Spacer()
        }
        .padding()
    }

    private func timeString(from date: Date) -> String {
        let f = DateFormatter()
        f.timeStyle = .short
        f.dateStyle = .medium
        return f.string(from: date)
    }
}

#Preview {
    SuccessView(
        session: PackingSession(postingID: "12345678-0001-1", savedAt: Date(), city: "Dubai"),
        onDone: {}
    )
}
