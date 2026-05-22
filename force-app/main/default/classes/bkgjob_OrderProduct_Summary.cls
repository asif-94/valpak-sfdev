public without sharing class bkgjob_OrderProduct_Summary implements Database.batchable<SObject> {
    Set<Id> ContIds = new Set<ID>();
    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    public String query = 'select Id, Name from Contract where id in :ContIds ' ;

    public bkgjob_OrderProduct_Summary() {
        current_datetime = datetime.now(); // Keep Current Time

        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
        where Background_Job_Key__c  = 'RunSFDC_OrderProduct_Summary'];
            if ( bkgjobs.size() > 0) {
        last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
        }
        List<Order> lstOrd = [SELECT Id, ZVP_Contract__c 
                                    from order 
                                    where LastModifiedDate >= :last_success_Datetime 
                                    and ZVP_Contract__c <> null limit 10000];

        

        this.ContIds = CPQ_Utils.getIdSetFromList(lstOrd, 'ZVP_Contract__c');

    }

    public bkgjob_OrderProduct_Summary(Set<Id> ContractIds) {
        this.ContIds = ContractIds;
    }
    public bkgjob_OrderProduct_Summary(Id ContractId) {
        this.ContIds.add(ContractId);
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator(query);
    }


    public void execute(Database.BatchableContext BC, List<Contract> lstCont) {
        Set<Id> CIds = CPQ_Utils.getIdSetFromList(lstCont, 'Id');
        OrderProduct_Summary(CIds);
    }

    public static void OrderProduct_Summary(Set<Id> CIds) {
        Map<String,ZVP_Order_Product_Summary__c> mapSum = New Map<String,ZVP_Order_Product_Summary__c>();
        List<OrderItem> lstOrdItem = [select Id,Order.ZVP_Contract__c, Order.AccountId,
                                      Order.Account.OwnerId, Order.Account.ZVP_Franchise__c, 
                                Order.ZVP_Contract__r.ContractNumber, Product2Id,  Product2.ProductCode,
                                SBQQ__RevisedOrderProduct__c,  
                                ZVP_Ad_Request__c,  ZVP_Ad_Request__r.AccountId ,
                                ZVP_List_Request__c, ZVP_List_Request__r.ZVP_Account__c, 
                                ServiceDate, EndDate,     Quantity, TotalPrice,     
                                SBQQ__RequiredBy__r.SBQQ__Contract__c ,
                                SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c,  
                                SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c, 
                                SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c, 
                                SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,  
                                SBQQ__QuoteLine__r.ZVP_Estimated_Tax__c, SBQQ__TaxAmount__c,
                                Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c
                            from OrderItem 
                            where Order.ZVP_Contract__c in :CIds  
                                and ( NOT Product2.ProductCode Like 'Wrapper_Bundle%' ) 
                                order by CreatedDate ];
        
        system.debug('order item count: ' + lstOrdItem.size());
        
        //get jobs for franchise + date range
        set<Id> franIds = CPQ_Utils.getIdSetFromList(lstOrdItem, 'Order.Account.ZVP_Franchise__c');
        date minDate = CPQ_Utils.getEarliestDate(lstOrdItem, 'ServiceDate');
        minDate = minDate.addDays(-60);
        date maxDate = CPQ_Utils.getLatestDate(lstOrdItem, 'ServiceDate');
        maxDate = maxDate.addDays(60);
        list<ZVP_Job__c> jobs = [ SELECT id, ZVP_Franchise__c, ZVP_MailDate__c, Name
                                 FROM ZVP_Job__c
                                 WHERE ZVP_Franchise__c IN :franIds
                                 AND  ZVP_MailDate__c >= :minDate 
                                 AND ZVP_MailDate__c <= :maxDate
                                 ORDER BY ZVP_Franchise__c, ZVP_MailDate__c];

        //get fiscal months for date range     
        list<Period> fiscalMonths = [SELECT Id, StartDate, EndDate, FullyQualifiedLabel
                                    FROM Period
                                    WHERE EndDate > :minDate
                                    AND StartDate < :maxDate
                                    AND Type = 'Month'
                                    ORDER BY StartDate];      

        map<Period, list<ZVP_Job__c>> fiscalJobMap = new map<Period, list<ZVP_Job__c>>();
        
        for(Period fp : fiscalMonths){
            system.debug('fiscal period: ' + fp.FullyQualifiedLabel);
            list<ZVP_Job__c> jobList = new list<ZVP_Job__c>();
            fiscalJobMap.put(fp, jobList);
        }
        
        for(ZVP_Job__c j : jobs){
            Period per = getFiscalPeriodForDate(j.ZVP_MailDate__c, fiscalMonths);
            system.debug('job ' + j.Name + ' is in fiscal period: ' + per.FullyQualifiedLabel);
            list<ZVP_Job__c> periodJobs = fiscalJobMap.get(per);
            periodJobs.add(j);
            fiscalJobMap.put(per, periodJobs);
        }

        for(OrderItem op: lstOrdItem ){
            Date BundleServDate = op.ServiceDate;
            Id OriginPropductId = op.Id;

            // User Parent or Top Bundle Start Date
            if ( op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c <> null)
                BundleServDate = op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c;
            if ( op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c <> null)
                BundleServDate = op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__StartDate__c;

            // If Order Product is Revised(Amended) then Use Revised Order Product(Original)
            if ( op.SBQQ__RevisedOrderProduct__c <> null)
                    OriginPropductId = op.SBQQ__RevisedOrderProduct__c;

            String key = op.Order.ZVP_Contract__r.ContractNumber + '-' +
                            OriginPropductId; // + '-' + BundleServDate;
            system.debug('key:' + key);  
            if ( mapSum.get(key) == null)
                mapSum.put(key, new ZVP_Order_Product_Summary__c(ZVP_Quantity__c = 0, 
                                                            	ZVP_Total_Price__c = 0, 
                                                                ZVP_Estimated_Tax__c = 0));
            
            ZVP_Order_Product_Summary__c opsum = mapSum.get(key);
            opsum.ZVP_Account__c = op.Order.AccountId;
            opsum.OwnerId = op.Order.Account.OwnerId;
            opsum.ZVP_Contract__c  = op.Order.ZVP_Contract__c;
            opsum.ZVP_Origin_Order_Product__c  = OriginPropductId;
            opsum.ZVP_Start_Date__c = BundleServDate;
            opsum.ZVP_End_Date__c = op.EndDate;
            opsum.ZVP_Latest_Order_Product__c = op.id;
            if ( op.ZVP_Ad_Request__c <> null && op.Order.AccountId == op.ZVP_Ad_Request__r.AccountId  )
                opsum.ZVP_Ad_Request__c = op.ZVP_Ad_Request__c;

            if ( op.ZVP_List_Request__c <> null && op.Order.AccountId == op.ZVP_List_Request__r.ZVP_Account__c )
                opsum.ZVP_List_Request__c = op.ZVP_List_Request__c;

            opsum.ZVP_Sales_Line_Header__c = op.SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c; 

            if ( op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null)
                opsum.ZVP_Sales_Line_Header__c = op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
            opsum.ZVP_Quantity__c += op.Quantity;
            opsum.ZVP_Total_Price__c += op.TotalPrice;
            if(op.SBQQ__TaxAmount__c <> null) opsum.ZVP_Estimated_Tax__c += op.SBQQ__TaxAmount__c;
            
            //If Product code starts with SOLO_Postcard or is SOLO_Cancelation_Fee and not bulk and not Life Event and invoice status = blank then invoice status = Invoice Needed
            if(op.Product2.ProductCode == 'SOLO_Cancelation_Fee'){
                if(op.Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c){
                    opsum.ZVP_Invoice_Status__c = 'SF Billing Eligible';
                }else {
                    opsum.ZVP_Invoice_Status__c = 'Invoice Needed';
                }
            } 
            
            //if plus one set and invoice status = blank invoice status = Invoice Needed
            if(op.Product2.ProductCode == 'DAP44-C' && opsum.ZVP_Invoice_Status__c == null){
                if(op.Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c){
                    opsum.ZVP_Invoice_Status__c = 'SF Billing Eligible';
                }else {
                    opsum.ZVP_Invoice_Status__c = 'Invoice Needed';
                }
            } 
			 
            //if life event then set Review Zip Codes to true
			if(op.Product2.ProductCode.contains('Life_Event')) opsum.ZVP_Review_Zip_Codes__c = TRUE;

            //Set invoice job for solo and life event
            if(op.Product2.ProductCode.startsWith('SOLO_Postcard')){
                Period p = getFiscalPeriodForDate(op.ServiceDate, fiscalMonths);
                List<ZVP_Job__c> allFranJobs = fiscalJobMap.get(p);
                for(ZVP_Job__c job : allFranJobs){
                    if(job.ZVP_Franchise__c == op.Order.Account.ZVP_Franchise__c){ 
                        system.debug('job found: ' + job.Name);
                        opsum.ZVP_Invoice_Job__c = job.Id;
                        break;
                    }
                }
            }

            
            mapSum.put(key, opsum);
                
        }
        // Update the Summary Data to Object after Overlap Existing Data
        List<ZVP_Order_Product_Summary__c> oldDataDelete = New List<ZVP_Order_Product_Summary__c>();
        List<ZVP_Order_Product_Summary__c> oldData = [select Id, Name,
                ZVP_Contract__r.ContractNumber,  ZVP_Start_Date__c,  ZVP_Product_Code__c, 
                ZVP_Ad_Request__c, ZVP_List_Request__c, ZVP_Sales_Line_Header__c,
                ZVP_Origin_Order_Product__c, ZVP_Quantity__c, ZVP_End_Date__c, ZVP_Total_Price__c ,
                ZVP_ATF_Status__c , ZVP_Invoice_Job__c
                from ZVP_Order_Product_Summary__c
                where ZVP_Contract__c in :CIds ];
        Set<ID> KeepIds = New Set<Id>();
        Set<String> KeepKeys = New Set<String>();        
        for(ZVP_Order_Product_Summary__c opsOld : oldData){
            String key = opsOld.ZVP_Contract__r.ContractNumber + '-' +
                        opsOld.ZVP_Origin_Order_Product__c ; // + '-' +  opsOld.ZVP_Start_Date__c;
            ZVP_Order_Product_Summary__c opsNew = mapSum.get(key);
            if (opsNew <> null) {
                system.debug('ops new invoice job: ' + opsNew.ZVP_Invoice_Job__c);
                if ( KeepKeys.contains(key))  continue; // Already Keep this Key Combo
                KeepKeys.add(key);
                KeepIds.add(opsOld.Id);

                if ( opsOld.ZVP_ATF_Status__c == 'Approved' ){
                    if ( opsOld.ZVP_Quantity__c <> opsNew.ZVP_Quantity__c ||
                    opsOld.ZVP_Total_Price__c <> opsNew.ZVP_Total_Price__c ||
                    opsOld.ZVP_End_Date__c <> opsNew.ZVP_End_Date__c){
                        opsOld.ZVP_ATF_Status__c = 'UnApproved';     // Set ATF Back to Re-Approve
                    }

                }
                //else {
                   // opsOld.ZVP_Ad_Request__c = opsNew.ZVP_Ad_Request__c;
                   // opsOld.ZVP_List_Request__c = opsNew.ZVP_List_Request__c;
                   // opsOld.ZVP_Sales_Line_Header__c = opsNew.ZVP_Sales_Line_Header__c;
               // }

                opsOld.ZVP_Quantity__c = opsNew.ZVP_Quantity__c;
                opsOld.ZVP_Total_Price__c = opsNew.ZVP_Total_Price__c;
                opsOld.ZVP_Estimated_Tax__c = opsNew.ZVP_Estimated_Tax__c;
                opsOld.ZVP_End_Date__c = opsNew.ZVP_End_Date__c;
                opsOld.ZVP_Invoice_Job__c = opsNew.ZVP_Invoice_Job__c;
                opsOld.ZVP_Latest_Order_Product__c = opsNew.ZVP_Latest_Order_Product__c;
                
               mapSum.put(key, opsOld);    // Replace Old Record with New Values
            }
        }
        for(ZVP_Order_Product_Summary__c opsOld : oldData){
            if ( !KeepIds.contains(opsOld.Id)){
                oldDataDelete.add(opsOld);      // Not Keeping so Delete
            }

            }
        

            List<ZVP_Order_Product_Summary__c> lstOpSum = New List<ZVP_Order_Product_Summary__c>();
            List<ZVP_Order_Product_Summary__c> lstOpSum_ins = New List<ZVP_Order_Product_Summary__c>();
            List<ZVP_Order_Product_Summary__c> lstOpSum_upd = New List<ZVP_Order_Product_Summary__c>();
            //List<ZVP_Order_Product_Summary__c> lstOpSum_upsert = New List<ZVP_Order_Product_Summary__c>();
            lstOpSum = mapSum.Values();

            // Pepare New List to Upsert with Updates first and Inserts at the End so the 
            // ESP Intf will get correct Sequence 

            for(ZVP_Order_Product_Summary__c opsNew : lstOpSum){
                if ( opsNew.Id <> null) {
                    lstOpSum_upd.add(opsNew);
                    }
                else{
                    lstOpSum_ins.add(opsNew);
                }
            }
            //lstOpSum_upsert.addAll(lstOpSum_upd);   
            //lstOpSum_upsert.addAll(lstOpSum_ins);   

        try {
            //if ( lstOpSum_upsert.size() > 0)
            //    upsert lstOpSum_upsert;
            if ( lstOpSum_upd.size() > 0)   // Updates First
                Update lstOpSum_upd;
            if ( lstOpSum_ins.size() > 0)   // New Inserts at the End
                insert lstOpSum_ins;

            if ( oldDataDelete.size() > 0)
                delete oldDataDelete;
        }
        catch (Exception e) {
            Util.sendMail(UserInfo.getUserEmail(), 'Order Product Summary Fail',
                        e.getMessage());
        }
        
    }

    public void finish(Database.BatchableContext BC) {
        // For all the Contrcts Re-Calculate the Frequency as per Net Bundles
        if ( this.ContIds.size() > 0 ) {
            List<Contract> lstCont = [ SELECT Id, ContractNumber, StartDate, EndDate,ContractTerm,  ZVP_Net_Frequency__c 
                            FROM Contract WHERE Id in :this.ContIds ];
            List<ZVP_Order_Product_Summary__c> lstops = [select Id, Name,ZVP_Contract__c,  ZVP_Start_Date__c, ZVP_Product_Code__c, ZVP_Quantity__c,  ZVP_ATF_Status__c
                        from ZVP_Order_Product_Summary__c 
                        where ZVP_Quantity__c > 0
                        and ZVP_Contract__c in :this.ContIds
                        and ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__OptionLevel__c = 1
                        and ( ZVP_Latest_Order_Product__r.Product2.Family in ('Valpak Print' , 'Clipper Print'  ) or ZVP_Product_Code__c  like 'SOLO_Postcard%' )
                        and (Not ZVP_Product_Code__c like '%Postage%' )
                        and (Not ZVP_Product_Code__c like '%EXT%' )
                        and (Not ZVP_Product_Code__c like '%BLK%' ) ];

            Map<String,List<SObject>> mapOPs = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstOps, 'ZVP_Contract__c');
            for ( Contract con : lstCont ) {
                con.ZVP_Net_Frequency__c = 0; // Reset Frequency
                List<SObject> opsList = mapOPs.get(con.Id);
                if ( opsList != null && opsList.size() > 0 ) {
                    Set<String> unqProdDtComb  = New Set<String>();
                    for( SObject sobj : opsList ) {
                        ZVP_Order_Product_Summary__c ops = (ZVP_Order_Product_Summary__c) sobj;
                        String comb = String.valueOf(ops.ZVP_Start_Date__c) + '_' + ops.ZVP_Product_Code__c;
                        comb = comb.replace('_Local', '');
                        comb = comb.replace('_Outbound', '');
                        comb = comb.trim();
                        unqProdDtComb.add( comb );
                        
                    }
                    con.ZVP_Net_Frequency__c = unqProdDtComb.size();    // Number Unique Product-Date Combos
                }
            }   // Contract Loop
            update lstCont;
        }   // Cont Found

         // Set the Last Run Datetime back to Scheduler to Keep track Processed Date Time
        if ( current_datetime != null) {
            List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'RunSFDC_OrderProduct_Summary'];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
            }
        update bkgjobs;
        //bkgjob_Sales_Distribution.OrderProduct_Summary(this.ContIds);   // Chain Batch to Process Distributiuon Summary
            System.enqueueJob(new bkgjob_Sales_Distribution_q(  new List<Id>(this.ContIds) , 1));
        }
        System.debug('Finished processing');
       // Util.sendMail(UserInfo.getUserEmail(), 'Assign Staff to Quotes Finish',
      //          'Assign Staff to Quotes Process Completed' );
    }

 //   Database.executeBatch(new bkgjob_OrderProduct_Summary('<contractId>'), 1);


    public static Period getFiscalPeriodForDate( date dt, list<Period> fisPeriods){
        //period list is assumed ordered oldest to newest
        Period p = fisPeriods[0];
        
        for(Period fp : fisPeriods){
            if(fp.StartDate <= dt){
                p = fp;
            } else {
                break;
            }
        }

        system.debug('fiscal period match is: ' + p.FullyQualifiedLabel);
        return p;
    }

}