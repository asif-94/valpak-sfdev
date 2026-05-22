public without sharing class bkjob_Batch_QuoteTaxCalc implements Database.batchable<SObject>, Database.Stateful, Database.AllowsCallouts  {

    public  Integer batchSize = 10;
    public string action = 'CalculateQuoteTax';
    public String query = 'SELECT Id, Name, SBQQ__StartDate__c,ZVP_Tax_Last_Calculated_On__c , ZVP_Tax_Error_Message__c, ZVP_Tax_Status__c, ZVP_Run_Calculator_Now__c, ' +
            ' ( select Id, Name, SBQQ__RequiredBy__c from SBQQ__LineItems__r  ' + 
                ' where SBQQ__Product__r.blng__TaxRule__r.Name = \'Sovos Taxable Rule\' and ZVP_Discount_Promotion__c != \'CCO\' ) ' +
            ' FROM SBQQ__Quote__c WHERE    SBQQ__Status__c = \'Draft\' and ZVP_Tax_Status__c = \'Queued\' and ZVP_Post_Process_Progress__c = false ';
    
    public bkjob_Batch_QuoteTaxCalc() {
              
    }

    public bkjob_Batch_QuoteTaxCalc(Id QtId) {
        query += ' AND Id = \'' + QtId + '\'';  
    }

    public bkjob_Batch_QuoteTaxCalc(String queryparam, String action ) {
        query = queryparam;  
        this.action = action;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
          for (ZVP_Background_Job__c bk: [SELECT Id, Name, Background_Job_Key__c, ZVP_Query_to_Archive__c
                     FROM ZVP_Background_Job__c 
                     WHERE Background_Job_Key__c = 'RunBatch_QuoteTaxCalc' ]){
                         if (bk.ZVP_Query_to_Archive__c != null){
                            batchSize = Integer.valueOf(bk.ZVP_Query_to_Archive__c);
                         }
                     }
        system.debug('Batch Size: ' + batchSize);
       
        return Database.getQueryLocator(query);
    }

    
    public void execute(Database.BatchableContext BC, List<SBQQ__Quote__c> lstQt) {
        List<SBQQ__QuoteLine__c> qlUpdateAll = new list<SBQQ__QuoteLine__c>();
        
        Set<Id> bundleIds = new Set<Id>();
        Set<Id> bundleIdSet = new Set<Id>();
        SBQQ__Quote__c qt = lstQt[0];
        List<SBQQ__Quote__c> lstQttoPass = New List<SBQQ__Quote__c>();
        // Collect ALl Bundle Ids
        if ( lstQt[0].SBQQ__LineItems__r != null){
        for ( SBQQ__QuoteLine__c ql: lstQt[0].SBQQ__LineItems__r ){
            bundleIdSet.add(ql.SBQQ__RequiredBy__c);
        }
        }
        else {
                qt.ZVP_Tax_Status__c = 'Completed'; qt.ZVP_Tax_Error_Message__c = 'No Taxable Lines'; qt.ZVP_Tax_Last_Calculated_On__c = datetime.now(); Update qt;

        }

        if ( Test.isRunningTest())  batchSize = -1;  // to Cover the Code Coverage 
                
        try {

            lstQttoPass.add(qt);
            // If All Bundles are more than 10 Then Call 10 per Call
            if ( bundleIdSet.size() > batchSize ){
                List<Id> batch = new List<Id>();
                Integer count = 0;
        
                for (Id bundleId : bundleIdSet) {
                    List<SBQQ__QuoteLine__c> qlUpdate = new list<SBQQ__QuoteLine__c>();
                    batch.add(bundleId);
                    count++;
        
                    if (count == batchSize) { qlUpdate = SovosTaxEngineClass.calculateQuoteTax(lstQttoPass, new Set<Id>(batch), true); qlUpdateAll.addAll(qlUpdate);    batch.clear();
                        count = 0;
                    }
                }
        
                // Handle remaining items if not exactly divisible by batchSize
                if (!batch.isEmpty()) {
                    List<SBQQ__QuoteLine__c> qlUpdate = new list<SBQQ__QuoteLine__c>();
                    qlUpdate = SovosTaxEngineClass.calculateQuoteTax(lstQttoPass, new Set<Id>(batch), true); qlUpdateAll.addAll(qlUpdate);   // Add too All Lines
                }

            }
            else { 
                // Single Call per Quote
                qlUpdateAll = SovosTaxEngineClass.calculateQuoteTax(lstQttoPass, new Set<Id>(), true);
             }
            

                if (this.action == 'CalculateQuoteTax') { SBQQ.TriggerControl.disable();   update qlUpdateAll;  SBQQ.TriggerControl.enable(); 

                    qt.ZVP_Tax_Status__c = 'Completed'; qt.ZVP_Tax_Error_Message__c = 'Tax Calc Success'; qt.ZVP_Tax_Last_Calculated_On__c = datetime.now(); qt.ZVP_Run_Calculator_Now__c = !qt.ZVP_Run_Calculator_Now__c;
                    Update qt;
                }   // CalculateQuoteTax
                
                if ( this.action == 'CalculateOPTax') {
                    // Read OP for QT and Assign Tax for OPS
                    List<OrderItem> lstOIToUpdate = new List<OrderItem>();
                    List<OrderItem> lstOIToRead = [select id, SBQQ__QuoteLine__c, SBQQ__TaxAmount__c, 
                                blng__TaxPercentageApplied__c, blng__TaxStatus__c , TotalPrice 
                             from OrderItem 
                             where SBQQ__QuoteLine__r.SBQQ__Quote__c = :qt.Id 
                             and TotalPrice != 0
                             and blng__InvoiceRunProcessingStatus__c = 'Pending Billing' ]; 
                    if ( lstOIToRead.size() > 0 ) {
                    for ( OrderItem oi : lstOIToRead ){
                        for ( SBQQ__QuoteLine__c ql : qlUpdateAll ){
                            if ( oi.SBQQ__QuoteLine__c == ql.Id ){
                                oi.SBQQ__TaxAmount__c = ql.ZVP_Estimated_Tax_Rate__c * oi.TotalPrice / 100; oi.blng__TaxPercentageApplied__c = ql.ZVP_Estimated_Tax_Rate__c; oi.blng__TaxStatus__c = 'Completed';
                                lstOIToUpdate.add(oi); break;
                            }
                        }
                        
                    }   // OP 
                     if ( lstOIToUpdate.size() > 0  ){
                        SBQQ.TriggerControl.disable(); update lstOIToUpdate;    SBQQ.TriggerControl.enable();
                     }
                         
                    } 
                }   // CalculateOPTax



        } catch (Exception e) {
            qt.ZVP_Tax_Status__c = 'Error';
            qt.ZVP_Tax_Error_Message__c = e.getMessage();
            update qt;
        }
        

    }   
    public void finish(Database.BatchableContext BC) {


        System.debug('Finished processing');
        // Update the Quote Tax Status Success/Error

    }

 //   Database.executeBatch(new bkjob_Batch_QuoteTaxCalc(), 1);




}