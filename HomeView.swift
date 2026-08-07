import SwiftUI

struct HomeView: View {
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.blue)

                Text("Ozon Packing Recorder")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)

                Text(todayString)
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 40)

            Spacer()

            VStack(spacing: 12) {
                Text("Scan Posting-ID → Photo → Video → Save")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button(action: onStart) {
                    Label("Start Packing", systemImage: "barcode.viewfinder")
                        .font(.title2.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
            .padding(.horizontal)

            Spacer()
        }
        .padding()
    }

    private var todayString: String {
        let f = DateFormatter()
        f.dateStyle = .full
        return f.string(from: Date())
    }
}

#Preview {
    HomeView(onStart: {})
}
