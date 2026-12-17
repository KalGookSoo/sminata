//

import SwiftUI

/// 설정에서 여는 앱 정보. 버전과 지원, 개인정보 처리방침, 소스 코드로 가는 링크를 모은다.
struct AboutView: View {
    var body: some View {
        Form {
            Section {
                VStack(spacing: Spacing.medium) {
                    Image("AboutIcon")
                        .accessibilityHidden(true)
                    Text("Sminata")
                        .font(.title2.bold())
                    Text("쓰던 방식 그대로 적는 운동일지")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.medium)
                .listRowBackground(Color.clear)
            }
            Section {
                LabeledContent("버전", value: Bundle.main.versionText)
            }
            Section {
                Link(destination: .website.appending(path: "support")) {
                    Label("문의와 도움말", systemImage: "questionmark.circle")
                }
                Link(destination: .website.appending(path: "privacy")) {
                    Label("개인정보 처리방침", systemImage: "hand.raised")
                }
                Link(destination: URL(string: "https://github.com/KalGookSoo/sminata")!) {
                    Label("소스 코드", systemImage: "chevron.left.forwardslash.chevron.right")
                }
            }
        }
        .formStyle(.grouped)
        .readableWidth()
        .navigationTitle("앱 정보")
    }
}

#Preview {
    NavigationStack {
        AboutView()
    }
}
