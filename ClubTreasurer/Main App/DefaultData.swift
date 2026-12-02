//
//  DefaultData.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 21/11/2026.
//

extension ExpenseCode {
    
    override public class func createDefaultData() {
        ExpenseCode(code: "Prod Pur", desc: "Product Purchase / resale", export: "51001", sequence: 1).insert()
        ExpenseCode(code: "Sub-Con", desc: "Subcontractors - misc.", export: "56305", sequence: 2).insert()
        ExpenseCode(code: "Con Prof", desc: "Concert prof. services", export: "57100", sequence: 3).insert()
        ExpenseCode(code: "Sq Fees", desc: "Fees to Square", export: "57200", sequence: 4).insert()
        ExpenseCode(code: "Website", desc: "Website costs", export: "57300", sequence: 5).insert()
        ExpenseCode(code: "Con Hall", desc: "Concert hall rent", export: "57400", sequence: 6).insert()
        ExpenseCode(code: "Mus Dir", desc: "Music director", export: "57600", sequence: 7).insert()
        ExpenseCode(code: "Accomp", desc: "Accompanist", export: "57700", sequence: 8).insert()
        ExpenseCode(code: "Reh Hall", desc: "Rehearsal hall rent", export: "57800", sequence: 9).insert()
        ExpenseCode(code: "Con Solo", desc: "Concert - soloists", export: "57900", sequence: 10).insert()
        ExpenseCode(code: "Con Inst", desc: "Concert instrumental", export: "58200", sequence: 11).insert()
        ExpenseCode(code: "Con Keyb", desc: "Concert - organ/piano", export: "58300", sequence: 12).insert()
        ExpenseCode(code: "Con Cond", desc: "Concert - conductor", export: "58400", sequence: 13).insert()
        ExpenseCode(code: "Advert", desc: "Advertising", export: "60000", sequence: 14).insert()
        ExpenseCode(code: "Comm", desc: "Commissions & Fees", export: "63500", sequence: 15).insert()
        ExpenseCode(code: "Ins", desc: "Insurance", export: "67000", sequence: 16).insert()
        ExpenseCode(code: "Lic", desc: "Licenses", export: "69000", sequence: 17).insert()
        ExpenseCode(code: "Off Exp", desc: "Office expense", export: "71000", sequence: 18).insert()
        ExpenseCode(code: "Print", desc: "Printing offsite", export: "73100", sequence: 19).insert()
        ExpenseCode(code: "Postage", desc: "Postage", export: "73500", sequence: 20).insert()
        ExpenseCode(code: "Rent", desc: "Rent or lease", export: "74000", sequence: 21).insert()
        ExpenseCode(code: "Utils", desc: "Utilities", export: "77000", sequence: 22).insert()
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
