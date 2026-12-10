//
//  DefaultData.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 21/11/2026.
//


extension ExpenseSection {
    
    override public class func createDefaultData() {
        ExpenseSection(code: "Income", desc: "Income", sequence: 1).insert()
        ExpenseSection(code: "Sales", desc: "Sales", sequence: 2).insert()
        ExpenseSection(code: "Cost Sale", desc: "Cost of Sale", sequence: 3).insert()
        ExpenseSection(code: "Concert", desc: "Concert Expenses", sequence: 4).insert()
        ExpenseSection(code: "Rehearse", desc: "Rehearsal Expenses", sequence: 5).insert()
        ExpenseSection(code: "Fees", desc: "Fees & Charges", sequence: 6).insert()
        ExpenseSection(code: "Advert", desc: "Advertising", sequence: 7).insert()
        ExpenseSection(code: "Admin", desc: "Admin Expenses", sequence: 8).insert()
        ExpenseSection(code: "Other", desc: "Other Expenses", sequence: 9).insert()
        
    }
}

extension ExpenseCode {
    
    override public class func createDefaultData() {
        
        let income = ExpenseSection.expenseSection(code: "Income")
        let sales = ExpenseSection.expenseSection(code: "Sales")
        let costOfSale = ExpenseSection.expenseSection(code: "Cost Sale")
        let concert = ExpenseSection.expenseSection(code: "Concert")
        let rehearse = ExpenseSection.expenseSection(code: "Rehearse")
        let fees = ExpenseSection.expenseSection(code: "Fees")
        let advert = ExpenseSection.expenseSection(code: "Advert")
        let admin = ExpenseSection.expenseSection(code: "Admin")
        let other = ExpenseSection.expenseSection(code: "Other")
        
        ExpenseCode(code: "Don Spon", desc: "Donations Sponsors", expenseSection: income, export: 40100, sequence: 1).insert()
        ExpenseCode(code: "Don Ind", desc: "Donations Individuals", expenseSection: income, export: 40200, sequence: 1).insert()
        ExpenseCode(code: "Subs", desc: "Subscriptions", expenseSection: income, export: 40300, sequence: 1).insert()
        ExpenseCode(code: "Score Pur", desc: "Score Purchase", expenseSection: income, export: 40400, sequence: 1).insert()
        ExpenseCode(code: "Friends", desc: "Friends of DCU", expenseSection: income, export: 40500, sequence: 1).insert()
        ExpenseCode(code: "Fundraise", desc: "Fundraising", expenseSection: income, export: 40600, sequence: 1).insert()
        ExpenseCode(code: "Folder", desc: "Black folder purch", expenseSection: income, export: 40700, sequence: 1).insert()
        ExpenseCode(code: "Tickets", desc: "Concert tickets", expenseSection: sales, export: 41006, sequence: 1).insert()
        ExpenseCode(code: "Prod Cost", desc: "Product Cost", expenseSection: costOfSale, export: 51001, sequence: 1).insert()
        ExpenseCode(code: "Sub-Con", desc: "Subcontractors - misc.", expenseSection: other, export: 56305, sequence: 2).insert()
        ExpenseCode(code: "Con Prof", desc: "Concert prof. services", expenseSection: concert, export: 57100, sequence: 3).insert()
        ExpenseCode(code: "Sq Fees", desc: "Fees to Square", expenseSection: fees, export: 57200, sequence: 4).insert()
        ExpenseCode(code: "Website", desc: "Website costs", expenseSection: advert, export: 57300, sequence: 5).insert()
        ExpenseCode(code: "Con Hall", desc: "Concert hall rent", expenseSection: concert, export: 57400, sequence: 6).insert()
        ExpenseCode(code: "Mus Dir", desc: "Music director", expenseSection: rehearse, export: 57600, sequence: 7).insert()
        ExpenseCode(code: "Accomp", desc: "Accompanist", expenseSection: rehearse, export: 57700, sequence: 8).insert()
        ExpenseCode(code: "Reh Hall", desc: "Rehearsal hall rent", expenseSection: rehearse, export: 57800, sequence: 9).insert()
        ExpenseCode(code: "Con Solo", desc: "Concert - soloists", expenseSection: concert, export: 57900, sequence: 10).insert()
        ExpenseCode(code: "Con Inst", desc: "Concert instrumental", expenseSection: concert, export: 58200, sequence: 11).insert()
        ExpenseCode(code: "Con Keyb", desc: "Concert - organ/piano", expenseSection: concert, export: 58300, sequence: 12).insert()
        ExpenseCode(code: "Con Cond", desc: "Concert - conductor", expenseSection: concert, export: 58400, sequence: 13).insert()
        ExpenseCode(code: "Advert", desc: "Advertising", expenseSection: advert, export: 60000, sequence: 14).insert()
        ExpenseCode(code: "Comm", desc: "Commissions & Fees", expenseSection: fees, export: 63500, sequence: 15).insert()
        ExpenseCode(code: "Ins", desc: "Insurance", expenseSection: other, export: 67000, sequence: 16).insert()
        ExpenseCode(code: "Legal", desc: "Legal & Prof", expenseSection: fees, export: 68500, sequence: 17).insert()
        ExpenseCode(code: "Lic", desc: "Licenses", expenseSection: fees, export: 69000, sequence: 18).insert()
        ExpenseCode(code: "Off Exp", desc: "Office expense", expenseSection: admin, export: 71000, sequence: 19).insert()
        ExpenseCode(code: "Print", desc: "Printing offsite", expenseSection: advert, export: 73100, sequence: 20).insert()
        ExpenseCode(code: "Postage", desc: "Postage", expenseSection: advert, export: 73500, sequence: 21).insert()
        ExpenseCode(code: "Rent", desc: "Rent or lease", expenseSection: other, export: 74000, sequence: 22).insert()
        ExpenseCode(code: "Utils", desc: "Utilities", expenseSection: other, export: 77000, sequence: 23).insert()
    }
}

extension TransType {
    
    override public class func createDefaultData() {
        TransType(code: "FPI", desc: "Faster Payment Incoming", sequence: 1).insert()
        TransType(code: "FPO", desc: "Faster Payment Outgoing", sequence: 2).insert()
        TransType(code: "PAY", desc: "Concert prof. services", sequence: 3).insert()
        TransType(code: "DEP", desc: "Fees to Square", sequence: 4).insert()
        TransType(code: "BGC", desc: "Bank Giro Credit", sequence: 5).insert()
        TransType(code: "DEB", desc: "Debit Card payment", sequence: 6).insert()
        TransType(code: "DD", desc: "Direct Debit", sequence: 7).insert()
        TransType(code: "SO", desc: "Standing Order", sequence: 8).insert()
        TransType(code: "BP", desc: "Bill Payment", sequence: 9).insert()
        TransType(code: "CPT", desc: "Cashpoint (ATM withdrawal)", sequence: 10).insert()
        TransType(code: "TFR", desc: "Transfer (between accounts)", sequence: 11).insert()
        TransType(code: "CHQ", desc: "Cheque", sequence: 12).insert()
        TransType(code: "COR", desc: "Correction", sequence: 13).insert()
        TransType(code: "CSH", desc: "Cash", sequence: 14).insert()
        TransType(code: "FEE", desc: "Fixed Service Charge", sequence: 15).insert()
        TransType(code: "OTH", desc: "OTH", sequence: 16).insert()
    }
}
    
extension BankAccount {
    override public class func createDefaultData() {
        BankAccount(desc: "Default Bank Account").insert()
    }
}
