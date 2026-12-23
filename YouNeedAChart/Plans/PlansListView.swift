import SwiftUI
import SwiftYNAB
import AuthenticationServices
import Dependencies

struct PlansListView: View {
    private enum Route: Hashable {
        case plan(id: String)
    }

    @State private var plans: [PlanSummary] = []
    @State private var path = NavigationPath()

    @Dependency(\.ynabSession) private var ynabSession
    @Environment(\.webAuthenticationSession) private var webAuth

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if !ynabSession.isSignedIn {
                    Button("Sign in to YNAB") {
                        Task { await signIn() }
                    }
                } else if plans.isEmpty {
                    ProgressView()
                } else {
                    ForEach(plans, id: \.id) { plan in
                        NavigationLink(plan.name, value: Route.plan(id: plan.id))
                    }
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .plan(let id):
                    if let plan = plans.first(where: { $0.id == id }) {
                        PlanView(plan: plan, path: $path)
                    }
                }
            }
            .navigationTitle("Plans")
            .toolbar {
                if ynabSession.isSignedIn {
                    ToolbarItem(placement: .primaryAction) {
                        Menu("Account", systemImage: "person.circle") {
                            Button("Log Out", role: .destructive) {
                                ynabSession.logout()
                                plans = []
                                path = NavigationPath()
                            }
                        }
                    }
                }
            }
        }
        .task {
            guard ynabSession.isSignedIn else { return }
            await loadPlans()
        }
    }

    private func signIn() async {
        do {
            try await ynabSession.login(webAuth)
            await loadPlans()
        } catch ASWebAuthenticationSessionError.canceledLogin {
            print("Login cancelled")
        } catch {
            print("Sign in failed: \(error)")
        }
    }

    private func loadPlans() async {
        do {
            plans = try await ynabSession.perform { try await $0.plans.plans(includeAccounts: false) }

            // Preselect first plan
            if plans.count == 1, let id = plans.first?.id {
                path.append(Route.plan(id: id))
            }
        } catch {
            print("Uh oh, something went wrong. \(error.localizedDescription)")
        }
    }
}
