import SwiftUI
import SwiftYNAB
import AuthenticationServices
import Dependencies

struct PlanView: View {
    fileprivate enum Route: Hashable {
        case category(id: String)
        case categories(Set<String>)
    }

    let plan: PlanSummary
    @Binding var path: NavigationPath

    @Dependency(\.ynabSession) var ynabSession
    private struct Response {
        var categories: CategoriesResponse
        var months: MonthsResponse
    }
    @State private var response: Response?
    @State private var selectedCategories: Set<String> = []
    @State private var editMode: EditMode = .inactive

    var body: some View {
        List(selection: $selectedCategories) {
            if let response {
                IncomeAndExpenseSection(months: response.months.months, currencyFormat: plan.currencyFormat)

                ForEach(response.categories.categoryGroups, id: \.id) { categoryGroup in
                    if !categoryGroup.isInternalMasterCategory, !categoryGroup.categories.isEmpty {
                        CategoryGroupView(
                            isEditing: editMode.isEditing,
                            categoryGroup: categoryGroup,
                            selectedCategories: $selectedCategories
                        )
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
                    currencyFormat: plan.currencyFormat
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
        response?.categories.categoryGroups
            .lazy
            .flatMap { $0.categories }
            .first(where: { $0.id == id })
    }

    private func loadPlan() async {
        guard response == nil else { return }
        do {
            response = try await ynabSession.perform { ynab in
                let categories = try await ynab.categories.categories(
                    planId: plan.id,
                    lastKnowledgeOfServer: response?.categories.serverKnowledge
                )

                let months = try await ynab.months.months(
                    planId: plan.id,
                    lastKnowledgeOfServer: response?.months.serverKnowledge
                )

                return Response(
                    categories: categories,
                    months: months
                )
            }
        } catch {
            print("Failed to get categories. \(error.localizedDescription)")
        }
    }
}

private struct CategoryGroupView: View {
    let isEditing: Bool
    let categoryGroup: CategoryGroupWithCategories
    @Binding var selectedCategories: Set<String>
    @State var isExpanded = true

    var body: some View {
        Section(isExpanded: $isExpanded) {
            ForEach(categoryGroup.categories, id: \.id) { category in
                NavigationLink(value: PlanView.Route.category(id: category.id)) {
                    CategoryRow(category: category)
                }
                .tag(category.id)
            }
        } header: {
            HStack {
                Text(categoryGroup.name)
                Spacer()

                if isEditing {
                    Group {
                        let ids = categoryGroup.categories.map(\.id)
                        if selectedCategories.isSuperset(of: ids) {
                            Button("Deselect all") {
                                selectedCategories.subtract(ids)
                            }
                        } else {
                            Button("Select all") {
                                selectedCategories.formUnion(ids)
                            }
                        }
                    }
                    .font(.callout)
                    .bold()
                }

                Button {
                    withAnimation(.snappy) {
                        isExpanded.toggle()
                    }
                } label: {
                    Image(systemName: "chevron.up")
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
            }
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

private struct IncomeAndExpenseSection: View {
    private enum Style: Hashable {
        case bars
        case diff
        case waterfall
    }

    @State private var style: Style = .bars
    let months: [MonthSummary]
    let currencyFormat: CurrencyFormat?

    var body: some View {
        Section {
            Group {
                switch style {
                case .bars:
                    MonthsChart(months: months, currencyFormat: currencyFormat)
                case .diff:
                    MonthsDiffChart(months: months, currencyFormat: currencyFormat)
                case .waterfall:
                    MonthsWaterfallDiffChart(months: months, currencyFormat: currencyFormat)
                }
            }
            .frame(height: 200)
        } header: {
            HStack {
                Text("Income vs Expense")
                Spacer()
                Picker("Style", selection: $style) {
                    Text("Bars").tag(Style.bars)
                    Text("Diff").tag(Style.diff)
                    Text("Waterfall").tag(Style.waterfall)
                }
            }
        }
    }
}

private extension CategoryGroupWithCategories {
    var isInternalMasterCategory: Bool {
        `internal` && name == "Internal Master Category"
    }
}
