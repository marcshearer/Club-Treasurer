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
                Banner(title: Binding.constant((newAccount ? "New " : "") + title + (newAccount ? "" : " - \(bankAccount.desc)")), backAction: backAction, leftTitle: true)
                Spacer().frame(height: 10)
                InsetView(title: "Details", color: Palette.alternate) {
                    Middle {
                        Leading {
                            Input(title: "Description", field: $bankAccount.desc, message: $message, topSpace: 0, width: 400, minWidth: 200, inlineTitle: true, inlineTitleWidth: 100, cornerRadius: 10)
                                .onChange(of: bankAccount.desc, initial: true) { _, newValue in
                                    message = bankAccount.saveMessage
                                }
                        }
                        Spacer().frame(height: 8)
                    }
                }
                .frame(height: 90)
                Spacer().frame(height: 10)
                InsetView(title: "Statements", color: Palette.alternate) {
                    VStack {
                        newStatementTileView()
                        ScrollView {
                            LazyVStack {
                                let data = bankAccount.statements
                                ForEach(data) { (statement) in
                                    statementTileView(selectedStatement: statement)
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
    
    func statementTileView(selectedStatement: Statement) -> some View {
        return ListTileView(color: Palette.tile) {
            HStack {
                LeadingText(selectedStatement.desc)
                    .frame(width: 300)
                Spacer().frame(width: 30)
                Text(selectedStatement.statementDate.toString(format: "d MMMM YYYY"))
                    .frame(minWidth: 100, maxWidth: 200)
                Spacer().frame(width: 30)
                Text(selectedStatement.status)
                    .foregroundColor(Palette.tile.themeText)
                Spacer()
                Trailing {
                    Button {
                        MessageBox.shared.show("This will delete the statement and all statement detail\n\nAre you sure you want to do this?", cancelText: "Cancel", okText: "Delete", okDestructive: true, okAction: {
                            selectedStatement.cascadeDelete()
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
            path.append(Destination.statement(statement: selectedStatement))
        }
    }
}
