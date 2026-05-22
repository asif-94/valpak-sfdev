/**
 * Batch class to add treatments and finance periods for O&O legal entities
 * Use when add new GL, Rev rec, or Billing Rules
 * Run at year end for new finance periods
 * Require 3873 to have data set up as source
 * 
 * 
 */
public without sharing class bkgjob_Batch_LegalEntitySFBMasterData implements Database.batchable<SObject> {
    
    public string query = 'SELECT Name, ZVP_Franchise__r.AccountNumber, ZVP_Franchise__r.Name, ZVP_Franchise__c, ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c ' +
                'FROM blng__LegalEntity__c  ' +
                'WHERE ZVP_Franchise__r.ZVP_Franchise_Status__c = \'Owned & Operated\' '  +
                'AND ZVP_Franchise__r.ZVP_Primary_Franchise__c = null';

    public bkgjob_Batch_LegalEntitySFBMasterData() {
         
    }

    public bkgjob_Batch_LegalEntitySFBMasterData(Id leId) {
        query += ' AND Id = \'' + leId + '\'';  
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        system.debug('Query' + query);
        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<blng__LegalEntity__c> lstLE) {
        system.debug('execute batch legal entity SFB master data.  Record count: ' + lstLE.size());
        
        set<Id> acctIds = new set<Id>();
        acctIds = CPQ_Utils.getIdSetFromList(lstLE, 'ZVP_Franchise__c');
        /***********************************************************************
        * insert missing GL, Bill, RevRec Treatments
        ***********************************************************************/
        for (Id franchiseid : acctIds){
            FranchiseBillingTransition.insertGlTreatments(franchiseid);
            FranchiseBillingTransition.insertBillTreatments(franchiseid);
            FranchiseBillingTransition.insertRevRecTreatments(franchiseid);
        }

        /***********************************************************************
        * insert missing finance periods 
        * looks six months ago forward
        ***********************************************************************/
        Date sixMonthsAgo = Date.today().addMonths(-6);
        //get active fiscal finance books
        list<blng__FinanceBook__c> finBooks = new list<blng__FinanceBook__c>([ 
            select Name, blng__PeriodType__c 
            from blng__FinanceBook__c  
            where blng__Active__c = true and Name like '%fiscal' 
            order by Name, blng__PeriodType__c 
        ]); 

        //get finance periods in last six months
        list<blng__FinancePeriod__c> fpExisting = new list<blng__FinancePeriod__c>([
            select blng__FinanceBook__c, Name, blng__PeriodStartDate__c  
            from blng__FinancePeriod__c 
            where blng__PeriodStartDate__c > :sixMonthsAgo
            order by blng__FinanceBook__c, blng__PeriodStartDate__c]); 

        //create map of existing finance periods for lookup    
        map<Id, list<blng__FinancePeriod__c>> bookFpMap = new map<Id, list<blng__FinancePeriod__c>>(); 
        for(blng__FinancePeriod__c fp : fpExisting){ 
            if(bookFpMap.get(fp.blng__FinanceBook__c) == null) bookFpMap.put(fp.blng__FinanceBook__c, new list<blng__FinancePeriod__c>()); 
            bookFpMap.get(fp.blng__FinanceBook__c).add(fp); 
        }

        //map of account number to finance books
        map<string, list<blng__FinanceBook__c>> franBookMap = new map<string, list<blng__FinanceBook__c>>(); 
        for(blng__FinanceBook__c fb : finBooks){ 
            string acctNum; 
            acctNum = fb.Name.substringBetween('(', ')');  //legal entity name is between parentheses in finance book name
            list<blng__FinanceBook__c> temp = new list<blng__FinanceBook__c>(); 
            if(franBookMap.get(acctNum) <> null) temp.addAll(franBookMap.get(acctNum)); 
            temp.add(fb); 
            franBookMap.put(acctNum, temp); 
        } 

        //get finance periods from 3873 to use as template
        list<blng__FinancePeriod__c> fiscalDates = new list<blng__FinancePeriod__c>([ 
            select Name, CurrencyIsoCode, blng__PeriodStartDate__c, blng__PeriodEndDate__c, blng__PeriodStatus__c 
            from blng__FinancePeriod__c  
            where blng__LegalEntity__r.Name = '3873' 
            and blng__PeriodStartDate__c > :sixMonthsAgo
            and blng__PeriodType__c = 'Revenue' 
            order by blng__PeriodStartDate__c ]); 
        
        list<blng__FinanceBook__c> franBookList = new list<blng__FinanceBook__c>(); 
        list<blng__FinancePeriod__c> fpInsert = new list<blng__FinancePeriod__c>(); 

        //loop franchise accounts 
        for( blng__LegalEntity__c a : lstLE){ 
            //get finance books based on AccountNumber 
            franBookList = franBookMap.get(a.ZVP_Franchise__r.AccountNumber); 
            if(franBookList==null){ 
                system.debug('No finance books found for ' + a.ZVP_Franchise__r.AccountNumber); 
                continue; 
            } 

            for(blng__FinanceBook__c b : franBookList){ 
                system.debug('finance book: ' + b.Name); 
                
                //loop 3873 finance period to get dates 
                for(blng__FinancePeriod__c fp : fiscalDates){ 
                    //check if finance period already exists for this finance book and start date
                    list<blng__FinancePeriod__c> existing = bookFpMap.get(b.Id); 
                    if(existing == null) existing = new list<blng__FinancePeriod__c>(); 
                    boolean exists = false; 
                    for(blng__FinancePeriod__c e : existing){ 
                        if(e.blng__PeriodStartDate__c == fp.blng__PeriodStartDate__c){ 
                            exists = true; 
                            break; 
                        } 
                    } 
                    if(exists) continue;  //skip if already exists
  
                    //create new finance period with updated info and add to list 
                    blng__FinancePeriod__c per = new blng__FinancePeriod__c(); 
                    per.Name = a.ZVP_Franchise__r.Name + ' (' + a.ZVP_Franchise__r.AccountNumber + ') ' + b.blng__PeriodType__c + ' - ' + fp.Name.right(8) ; 
                    system.debug('period name: ' + per.Name); 
                    per.CurrencyIsoCode = 'USD'; 
                    per.blng__PeriodStartDate__c = fp.blng__PeriodStartDate__c; 
                    per.blng__PeriodEndDate__c = fp.blng__PeriodEndDate__c; 
                    per.blng__PeriodStatus__c = 'Open'; 
                    per.blng__LegalEntity__c = a.Id; 
                    per.blng__FinanceBook__c = b.Id; 
                    fpInsert.add(per); 
                } 
            } 
        } 

        //insert list 
        system.debug('fpinsert size: ' + fpInsert.size()); 
        if(fpInsert.size()>0) insert fpInsert; 


    }

    public void finish(Database.BatchableContext BC) {

    }


    //Database.executeBatch(new bkgjob_Batch_LegalEntitySFBMasterData(), 1);
    //Database.executeBatch(new bkgjob_Batch_LegalEntitySFBMasterData('a3nO300001I9lsuIAB'), 1);

}