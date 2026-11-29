import QawwamCore
import SwiftUI

/// حسابي: email, sign-in method, last save, sign out, and delete account (which asks first).
struct AccountView: View {
    let store: TodayStore
    @State private var confirmingDelete = false
    @Environment(\.dismiss) private var dismiss

    private var words: Words { store.words }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.backward")
                        .font(.system(size: 20, weight: .semibold))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(words.back)
                .padding(.leading, -10)
                Text(words.accountTitle).font(Theme.heading(30)).accessibilityAddTraits(.isHeader)
                if let account = store.accountState.signedIn {
                    HStack(spacing: 12) {
                        AccountAvatar(initial: account.initial, size: 52)
                        Text(account.name).font(Theme.text(18, .bold))
                    }
                    .padding(.vertical, 4)
                    VStack(spacing: 0) {
                        row(words.emailLabel, account.email)
                        Divider().overlay(Theme.line)
                        row(words.methodLabel, account.method)
                        Divider().overlay(Theme.line)
                        row(words.lastSavedLabel, account.lastSaved)
                    }
                    .background(.white, in: .rect(cornerRadius: 14))
                }
                Button {
                    Task {
                        try? await store.signOut()
                        dismiss()
                    }
                } label: {
                    Text(words.signOut).font(Theme.text(16, .semibold))
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(.white, in: .rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("sign-out")
                VStack(alignment: .leading, spacing: 6) {
                    Button(role: .destructive) {
                        confirmingDelete = true
                    } label: {
                        Text(words.deleteAccount).font(Theme.text(16, .semibold))
                            .foregroundStyle(Theme.missed)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Theme.missedSoft, in: .rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("delete-account")
                    Text(words.deleteNote).font(Theme.text(13)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Theme.ground)
        .foregroundStyle(Theme.ink)
        .toolbar(.hidden, for: .navigationBar)
        .alert(words.deleteConfirmTitle, isPresented: $confirmingDelete) {
            Button(words.delete, role: .destructive) {
                Task {
                    // Closing Apple's confirm sheet keeps the account and the page.
                    guard (try? await store.deleteAccount()) != nil else { return }
                    dismiss()
                }
            }
            Button(words.cancel, role: .cancel) {}
        } message: {
            Text(words.deleteNote)
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(Theme.text(15)).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).font(Theme.text(15, .semibold)).environment(\.layoutDirection, .leftToRight)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .accessibilityElement(children: .combine)
    }
}
