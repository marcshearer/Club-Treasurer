//
//  Bank Account View.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 22/11/2026.
//

import SwiftUI

enum Destination: Hashable {
    case root
    case bankAccount(bankAccount: BankAccount)
    case statement(statement: Statement)
    case export
    case expenseSection
    case expenseCode
    case transType
    
    var navigate: Bool {
        switch self {
        case .bankAccount, .statement, .expenseCode, .expenseSection, .export:
            true
        default:
            false
        }
    }
}

struct RootView : View {
    @Environment(\.verticalSizeClass) var sizeClass
    private let id = rootViewId
    @State private var destination: Destination = .root { didSet {
        if destination.navigate { path.append(destination)
        } } }
    @State private var path = NavigationPath()

    var body: some View {
        StandardView("Root View", slideInId: id, navigation: true, path: $path) {
            VStack {
                Banner(title: Binding.constant("Club Treasurer"), logo: "Logo", back: false, optionMode: .both, menuImage: AnyView(Image(systemName: "gearshape")), menuTitle: "Setup", menuId: id, options: bannerOptions())
                HStack {
                    Spacer().frame(width: 5)
                    VStack {
                        Spacer().frame(height: 10)
                        
                        newBankAccountTileView()
                        ScrollView {
                            LazyVGrid(columns: [GridItem(.flexible(minimum: 10))], spacing: 8) {
                                ForEach(MasterData.shared.bankAccounts) { (bankAccount) in
                                    BankAccountTileView(bankAccount: bankAccount, path: $path)
                                }
                                .reorderable()
                            }
                            .reorderContainer(for: LineAllocation.self) { difference in
                                apply(difference)
                            }
                        }
                        
                        Spacer().frame(height: 10)
                    }
                    Spacer().frame(width: 5)
                }
                Spacer()
            }
            .navigationDestination(for: Destination.self) { (destination) in
                AnyView(navigateToDestinationView(destination: destination))
                    .navigationBarBackButtonHidden()
            }
        }
    }
        
    func bannerOptions() -> [BannerOption] {
        var bannerOptions = [BannerOption(image: AnyView(Image(systemName: "rectangle.grid.3x3")), likeBack: true, menu: false,
                                          action: {path.append(Destination.export)}),
                             BannerOption(text: "Expense Sections", likeBack: true, menu: true,
                                          action: {path.append(Destination.expenseSection)}),
                             BannerOption(text: "Expense Codes", likeBack: true, menu: true,
                                          action: {path.append(Destination.expenseCode)}),
                             BannerOption(text: "Transaction Types", likeBack: true, menu: true,
                                          action: {path.append(Destination.transType)}),
                             BannerOption(text: "Backup", menu: true, action: { MessageBox.shared.show("Backup Database", cancelText: "Cancel", okText: "Continue", okAction: { MessageBox.shared.set(text: "Backing up...") ; Task { await backup() ; MessageBox.shared.hide() }})})]
        if debug {
            bannerOptions.append(BannerOption(text: "Restore", menu: true, action: {
                Backup.shared.restore(dateString: "Latest") }))
        }
        bannerOptions.append(contentsOf:
                            [BannerOption(text: "About \(appName)", menu: true, action: { MessageBox.shared.show("An app to allocate imported bank\nstatements to expense codes from\nShearer Online Ltd", showIcon: true, showVersion: true) })])
        return bannerOptions
    }
    
    private func backup() async {
        try? await Task.sleep(for: .milliseconds(50))
        Backup.shared.backup()
    }
    
    private func apply(_ difference: ReorderDifference<UUID, ReorderableSingleCollectionIdentifier>) {
        if let sourceId = difference.sources.first, difference.sources.count == 1 {
            let destinationIndex: Int
            switch difference.destination.position {
            case .before(let destinationId):
                destinationIndex = MasterData.shared.bankAccounts.firstIndex(where: {$0.id == destinationId}) ?? MasterData.shared.bankAccounts.endIndex
            case .end:
                destinationIndex = MasterData.shared.bankAccounts.endIndex
            }
            if let sourceIndex = MasterData.shared.bankAccounts.firstIndex(where: {$0.id == sourceId}) {
                MasterData.shared.bankAccounts.move(fromOffsets: IndexSet(integer: sourceIndex), toOffset: destinationIndex)
                BankAccount.updateSequenceOrder(bankAccounts: MasterData.shared.bankAccounts)
            }
        }
    }
    
    func navigateToDestinationView(destination: Destination) -> any View {
        var result: any View
        switch destination {
        case .bankAccount(let bankAccount):
            result = BankAccountView(newAccount: bankAccount.managedObject == nil, bankAccount: bankAccount, path: $path)
        case .statement(let statement):
            result = StatementView(newStatement: statement.managedObject == nil, statement: statement, path: $path)
        case .export:
            result = ExportView()
        case .expenseSection:
            result = ExpenseSectionSetupView()
        case .expenseCode:
            result = ExpenseCodeSetupView()
        case .transType:
            result = TransTypeSetupView()
        default:
            result = EmptyView()
        }
        return result
    }
    
    func newBankAccountTileView() -> some View {
        return ListTileView(color: Palette.contrastTile) {
            HStack {
                Image(systemName: "plus.square")
                Text("New Bank Account")
            }
        }
        .onTapGesture {
            path.append(Destination.bankAccount(bankAccount: BankAccount()))
        }
    }
}

struct BankAccountTileView : View {
    @Bindable var bankAccount: BankAccount
    @Binding var path: NavigationPath
    
    var body: some View {
        ListTileView(color: Palette.tile) {
            HStack {
                LeadingText(bankAccount.desc)
                    .frame(width: 300)
                Spacer().frame(width: 30)
                Text(bankAccount.status)
                    .foregroundColor(Palette.tile.themeText)
                Spacer()
                Trailing {
                    Button {
                        MessageBox.shared.show("This will delete the bank account and all statement detail\n\nAre you sure you want to do this?", cancelText: "Cancel", okText: "Delete", okDestructive: true, okAction: {
                            bankAccount.cascadeDelete()
                        })
                    } label: {
                        Image(systemName: "trash.circle.fill")
                            .font(.system(size: 30))
                            .foregroundColor(Palette.tile.contrastText)
                    }
                }
                Spacer().frame(width: 30)
            }
        }
        .onTapGesture {
            path.append(Destination.bankAccount(bankAccount: bankAccount))
        }
    }
}
