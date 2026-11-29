import QawwamCore
import SwiftUI

/// "المتابعة باستخدام Apple" (black, Apple's style for a custom button). Google's white button comes back when
/// Google sign-in is wired; for launch only Apple is offered.
struct SignInButtons: View {
    static let offered: [SignInMethod] = [.apple]

    let words: Words
    var methods: [SignInMethod] = Self.offered
    let action: (SignInMethod) -> Void

    var body: some View {
        VStack(spacing: 10) {
            ForEach(methods, id: \.self) { method in
                switch method {
                case .apple:
                    button(.apple) {
                        Image(systemName: "apple.logo").font(.system(size: 18, weight: .semibold))
                    }
                case .google:
                    button(.google) {
                        Text("G").font(.system(size: 18, weight: .bold)).foregroundStyle(Color(hex: 0x4285F4))
                    }
                }
            }
        }
    }

    private func button(_ method: SignInMethod, @ViewBuilder icon: () -> some View) -> some View {
        let apple = method == .apple
        return Button {
            action(method)
        } label: {
            HStack(spacing: 8) {
                icon().accessibilityHidden(true)
                Text(words.continueWith(method)).font(Theme.text(16, .semibold))
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(apple ? .white : Theme.ink)
            .background(apple ? Color.black : Color.white, in: .rect(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(apple ? .clear : Theme.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("sign-in-\(method.rawValue)")
    }
}

/// The first letter of the name in a green circle.
struct AccountAvatar: View {
    let initial: String
    var size: CGFloat = 44

    var body: some View {
        Text(initial)
            .font(Theme.text(size * 0.45, .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Theme.palm, in: .circle)
            .accessibilityHidden(true)
    }
}
