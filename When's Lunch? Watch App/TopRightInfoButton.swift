import SwiftUI

struct TopRightInfoButton: View {
    var cornerInset: CGFloat = 12
    var size: CGFloat = 20
    var onTap: () -> Void = {}

    var body: some View {
        // A zero-sized layer that expands to fill its parent,
        // with a top-right aligned overlay for the actual button.
        Color.clear
            .overlay(alignment: .topTrailing) {
                Button(action: onTap) {
                    Image(systemName: "info.circle")
                        .resizable()
                        .scaledToFit()
                        .frame(width: size, height: size)
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)           // no capsule background on watchOS
                .padding(cornerInset)          // distance from the rounded corner
            }
    }
}

#Preview {
    // Standalone preview that really fills the device
    ZStack {
        Color.black
        TopRightInfoButton(cornerInset: 12, size: 24) {
            print("tapped")
        }
    }
    .ignoresSafeArea() // so you can see it hug the physical corner
}
