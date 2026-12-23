import SwiftUI
import SwiftYNAB
import AuthenticationServices
import Dependencies

struct PlanView: View {
    private enum Route: Hashable {
        case category(id: String)
        case categories(Set<String>)
    }

    let plan: PlanSummary
    @Binding var path: NavigationPath

    @Dependency(\.ynabSession) var ynabSession
    @State private var response: CategoriesResponse?
    @State private var selectedCategories: Set<String> = []
    @State private var editMode: EditMode = .inactive

    var body: some View {
        List(selection: $selectedCategories) {
            if let response {
                ForEach(response.categoryGroups, id: \.id) { categoryGroup in
                    if !categoryGroup.internal {
                        Section {
                            ForEach(categoryGroup.categories, id: \.id) { category in
                                NavigationLink(value: Route.category(id: category.id)) {
                                    CategoryRow(category: category)
                                }
                                .tag(category.id)
                            }
                        } header: {
                            HStack {
                                Text(categoryGroup.name)
                                if editMode.isEditing {
                                    Spacer()
                                    Button("Select all") {
                                        selectedCategories.formUnion(categoryGroup.categories.map(\.id))
                                    }
                                    .font(.subheadline)
                                }
                            }
                        }
                    }
                }
            } else {
                ProgressView()
            }
        }
        .navigationDestination(for: Route.self) { route in
            switch route {
            case .category(let id):
                if let category = category(id: id) {
                    CategoryDetailsView(category: category)
                }
            case .categories(let ids):
                MultiCategoryDetailsView(
                    categories: ids.compactMap { category(id: $0) },
                    currencyFormatter: plan.currencyFormat.map { CurrencyFormatter(currencyFormat: $0) }
                )
            }
        }
        .task {
            await loadPlan()
        }
        .onAppear {
            selectedCategories.removeAll()
            editMode = .inactive
        }
        .environment(\.editMode, $editMode)
        .navigationTitle(plan.name)
        .navigationSubtitle(
            editMode.isEditing && !selectedCategories.isEmpty
                ? "\(selectedCategories.count) selected"
                : "Categories"
        )
        .onChange(of: editMode) { _, newValue in
            if !newValue.isEditing { selectedCategories.removeAll() }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(editMode.isEditing ? "Done" : "Select") {
                    withAnimation {
                        editMode = editMode.isEditing ? .inactive : .active
                    }
                }
            }
            ToolbarItem(placement: .bottomBar) {
                if editMode.isEditing {
                    Button {
                        path.append(Route.categories(selectedCategories))
                    } label: {
                        Text("\(Image(systemName: "chart.line.text.clipboard")) Details (\(selectedCategories.count))")
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.blue)
                    .disabled(selectedCategories.isEmpty)
                }
            }
        }
    }

    private func category(id: String) -> SwiftYNAB.Category? {
        response?.categoryGroups
            .lazy
            .flatMap { $0.categories }
            .first(where: { $0.id == id })
    }

    private func loadPlan() async {
        guard response == nil else { return }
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
}

private struct CategoryRow: View {
    let category: SwiftYNAB.Category

    var body: some View {
        LabeledContent {
            if let balance = category.balanceFormatted {
                Text(balance)
            }
        } label: {
            Text(category.name)
        }
        .strikethrough(category.hidden)
        .foregroundStyle(
            category.hidden ? .secondary : .primary
        )
    }
}
