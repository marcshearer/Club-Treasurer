//
//  Bank Account View.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 22/11/2026.
//

import SwiftUI

struct BankAccountView: View {
    @Environment(\.dismiss) var dismiss
    var newAccount: Bool
    @State var bankAccount: BankAccount
    @Binding var path: NavigationPath
    
    var title: String = "Bank Account"
    @State var message: String = ""
    
    private let id = bankAccountViewId
    
    var body: some View {
        StandardView("Bank Account", slideInId: id) {
            VStack(spacing: 0) {
                Banner(title: Binding.constant((newAccount ? "New " : "") + title + (newAccount ? "" : " - \(bankAccount.desc)")), backAction: backAction, escapeToDismiss: true, leftTitle: true)
                Spacer().frame(height: 10)
                InsetView(title: "Details", color: Palette.alternate) {
                    Leading {
                        VStack(alignment: .leading, spacing: 10) {
                            Input(title: "Description", field: $bankAccount.desc, message: $message, topSpace: 0, width: 400, minWidth: 200, inlineTitle: true, inlineTitleWidth: 130, cornerRadius: 10)
                                .onChange(of: bankAccount.desc, initial: true) { _, newValue in
                                    message = bankAccount.saveMessage
                                }
                            Display(title: "Opening balance", field: bankAccount.openingBalance.toString(places: 2, exact: true), width: 200, cornerRadius: 10, inlineTitle: true, inlineTitleWidth: 130)
                            Display(title: "Current balance", field: bankAccount.currentBalance.toString(places: 2, exact: true), width: 200, cornerRadius: 10, inlineTitle: true, inlineTitleWidth: 130)
                            Spacer().frame(height: 8)
                        }
                    }
                }
                Spacer().frame(height: 10)
                InsetView(title: "Statements", color: Palette.alternate) {
                    VStack {
                        newStatementTileView()
                        ScrollView {
                            LazyVStack {
                                let data = bankAccount.statements
                                ForEach(data) { (statement) in
                                    StatementTileView(bankAccount: bankAccount, statement: statement, path: $path)
                                }
                            }
                        }
                        Spacer()
                    }
                }
                .opacity(message != "" ? 0.5 : 1.0)
                .disabled(message != "")
                Spacer().frame(height: 10)
            }
        }
        .navigationBarBackButtonHidden(true)
    }
    
    func backAction()->(Bool) {
        if message != "" {
            if newAccount {
                MessageBox.shared.show("Some data is not valid (\(message)).\n\nEither press Re-edit to correct the data, or press Cancel to abandon the account creation.", cancelText: "Re-edit", okText: "Cancel", okDestructive: true, okAction: {
                    dismiss()
                })
            } else {
                MessageBox.shared.show("Some data is not valid (\(message)).\n\nEither press Re-edit to correct the data, or press Cancel to undo any changes.", cancelText: "Re-edit", okText: "Cancel", okDestructive: true, okAction: {
                    bankAccount.revert()
                    dismiss()
                })
            }
            return false
        } else {
            bankAccount.save()
            return true
        }
    }
    
    func newStatementTileView() -> some View {
        return ListTileView(color: Palette.contrastTile) {
            HStack {
                Image(systemName: "plus.square")
                Text("New Statement")
            }
        }
        .onTapGesture {
            bankAccount.save()
            path.append(Destination.statement(statement: Statement(bankAccount: bankAccount)))
        }
    }
}

struct StatementTileView : View {
    @Bindable var bankAccount: BankAccount
    @Bindable var statement: Statement
    @Binding var path: NavigationPath

    var body: some View {
        
        ListTileView(color: Palette.tile) {
            HStack {
                LeadingText(statement.desc)
                    .frame(width: 300)
                Spacer().frame(width: 30)
                LeadingText(statement.statementDate.toString(format: "d MMMM YYYY"))
                    .frame(minWidth: 100, maxWidth: 200)
                Spacer().frame(width: 30)
                Text(statement.status)
                    .foregroundColor(Palette.tile.themeText)
                Spacer()
                Trailing {
                    Button {
                        MessageBox.shared.show("This will delete the statement and all statement detail\n\nAre you sure you want to do this?", cancelText: "Cancel", okText: "Delete", okDestructive: true, okAction: {
                            let message = statement.checkAccountValues(deleting: true)
                            MessageBox.shared.hide()
                            Utility.mainThread {
                                MessageBox.shared.show((message ?? ""), if: message != nil, height: (message?.count ?? 0) > 200 ? 400 : nil, okAction: {
                                    statement.cascadeDelete()
                                })
                            }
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
            bankAccount.save()
            path.append(Destination.statement(statement: statement))
        }
    }
}
