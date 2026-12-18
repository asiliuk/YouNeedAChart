import SwiftUI
import Playgrounds
import SwiftYNAB
import AuthenticationServices
import Dependencies

struct ContentView: View {
    @State var plans: [PlanSummary] = []
    @State var selectedPlanId: String?

    @Dependency(\.ynabSession) var ynabSession
    @Environment(\.webAuthenticationSession) private var webAuth

    var body: some View {
        NavigationStack {
            List(selection: $selectedPlanId) {
                if !ynabSession.isSignedIn {
                    Button("Sign in to YNAB") {
                        Task { await signIn() }
                    }
                } else if plans.isEmpty {
                    ProgressView()
                } else {
                    ForEach(plans, id: \.id) { plan in
                        NavigationLink(plan.name, value: plan.id)
                    }
                }
            }
            .navigationDestination(item: $selectedPlanId) { id in
                if let plan = plans.first(where: { $0.id == id }) {
                    PlanView(plan: plan)
                }
            }
            .navigationTitle("Plans")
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
        } catch {
            print("Sign in failed: \(error)")
        }
    }

    private func loadPlans() async {
        do {
            plans = try await ynabSession.perform { try await $0.plans.plans(includeAccounts: false) }
            if plans.count == 1 {
                selectedPlanId = plans.first?.id
            }
        } catch {
            print("Uh oh, something went wrong. \(error.localizedDescription)")
        }
    }
}

struct PlanView: View {
    let plan: PlanSummary
    @Dependency(\.ynabSession) var ynabSession
    @State var response: CategoriesResponse?

    var body: some View {
        List {
            if let response {
                ForEach(response.categoryGroups, id: \.id) { categoryGroup in
                    if !categoryGroup.internal {
                        Section {
                            ForEach(categoryGroup.categories, id: \.id) { category in
                                LabeledContent {
                                    if let balance = category.balanceFormatted {
                                        Text(balance)
                                    }
                                } label: {
                                    Text(category.name)
                                }
                                .strikethrough(category.hidden)
                                .foregroundStyle(category.hidden ? .secondary : .primary)
                            }
                        } header: {
                            Text(categoryGroup.name)
                        }
                    }
                }
            } else {
                ProgressView()
            }
        }
        .task {
            do {
                response = try await ynabSession.perform { ynab in
                    try await ynab.categories.categories(
                        planId: plan.id,
                        lastKnowledgeOfServer: response?.serverKnowledge
                    )
                }
            } catch {
                print("Failed to get categories. \(error.localizedDescription)")
            }
        }
        .navigationTitle(plan.name)
        .navigationSubtitle("Categories")
    }
}

