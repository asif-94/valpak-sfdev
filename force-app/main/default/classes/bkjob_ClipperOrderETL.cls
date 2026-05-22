public with sharing class bkjob_ClipperOrderETL implements Database.batchable<SObject>, Database.StateFul {
// Process Clipper Order ETL Data to Validate First and then Process to Create Quote    
    String gStatus;
    Set<String> gLegActNums = New Set<String>();
    Set<String> gOrdNums = New Set<String>();

    public String queryAct = 'Select Id, Name, OwnerId, ZVP_Legacy_Acct_ID__c , ZVP_Legacy_SFAcct_ID__c  ' +
                    ' , ZVP_Franchise__r.AccountNumber,  ZVP_Franchise__r.Name ' + 
                    ' , blng__BillToContact__c ' +
                    ' , ZVP_Franchise__r.ZVP_Quote_Price_Book__c, ZVP_Franchise__r.ZVP_Quote_Price_Book__r.Name ' +
                    'from Account ' + 
                    ' where ( ZVP_Legacy_Acct_ID__c in :gLegActNums or ZVP_Legacy_SFAcct_ID__c in :gLegActNums )  Limit 50000 ';
    public String queryOrd = 'Select Id, Name, CustomerNum__c, OrderNum__c, ZVP_Status__c, ZVP_Bundle_Key__c   ' +
                    ' from ZVP_ClipperOrderETL__c  ' + 
                    ' where CustomerNum__c in :gLegActNums ' +
                    ' and ZVP_Status__c = :gStatus  ' ;

    public String queryQTDraft = 'Select Id, Name , ' +                                                                                
                        ' ZVP_Approval_Required__c, OwnerId, SBQQ__Account__r.OwnerId,' +
                        ' SBQQ__Status__c, RecordTypeId, ZVP_Run_Calculator_Now__c, ' + 
                        ' ZVP_External_Id__c ' +
                    ' from SBQQ__Quote__c   ' + 
                    ' where ( SBQQ__Account__r.ZVP_Legacy_Acct_ID__c in :gLegActNums or ' +
                    '  SBQQ__Account__r.ZVP_Legacy_SFAcct_ID__c in :gLegActNums ) ' + 
                    ' and ZVP_External_Id__c != null ' +                                                   
                    ' and SBQQ__Status__c = \'Draft\' Limit 50000 ';
    public String queryQTApprove = 'Select Id, Name , ZVP_Run_Calculator_Now__c , ' + 
                    ' ZVP_External_Id__c ' +
                    ' from SBQQ__Quote__c   ' + 
                    ' where ( SBQQ__Account__r.ZVP_Legacy_Acct_ID__c in :gLegActNums or ' +
                    '  SBQQ__Account__r.ZVP_Legacy_SFAcct_ID__c in :gLegActNums ) ' +
                    ' and ZVP_External_Id__c != null ' + 
                    ' and SBQQ__Status__c = \'Approved\' Limit 50000 ';
    public String queryQTAccept = 'Select Id, Name, ZVP_Run_Calculator_Now__c , ' + 
                    ' ZVP_External_Id__c ' +
                    ' from SBQQ__Quote__c   ' + 
                    ' where ( SBQQ__Account__r.ZVP_Legacy_Acct_ID__c in :gLegActNums or ' +
                    '  SBQQ__Account__r.ZVP_Legacy_SFAcct_ID__c in :gLegActNums ) ' +
                    ' and ZVP_External_Id__c != null ' + 
                    ' and SBQQ__Status__c = \'Accepted\' Limit 50000 ';

    public bkjob_ClipperOrderETL(String Status) {
        gStatus = Status;
        // Find All Customer Numbers from ETL Table to Pass to Main Account Query
        for ( ZVP_ClipperOrderETL__c etl: [Select Id, Name, CustomerNum__c , OrderNum__c, ZVP_Bundle_Key__c 
                            from ZVP_ClipperOrderETL__c 
                            where ZVP_Status__c = :Status 
                            Limit 50000]){
                                gLegActNums.add(etl.CustomerNum__c);
                                gOrdNums.add(etl.OrderNum__c);
                            }

    }
    public bkjob_ClipperOrderETL(String Status, String fromOrdNum, String toOrdNum) {
        gStatus = Status;
        // Find All Customer Numbers from ETL Table to Pass to Main Accopunt Query
        for ( ZVP_ClipperOrderETL__c etl: [Select Id, Name, CustomerNum__c, OrderNum__c , ZVP_Bundle_Key__c 
                            from ZVP_ClipperOrderETL__c 
                            where ZVP_Status__c = :Status 
                            and OrderNum__c >= :fromOrdNum
                            and OrderNum__c <= :toOrdNum 
                            Limit 50000]){
                                gLegActNums.add(etl.CustomerNum__c);
                                gOrdNums.add(etl.OrderNum__c);
                            }

    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        switch on gStatus {
            when 'New', 'Error' {
                return Database.getQueryLocator(queryAct);  // Read Accounts
            }
            when 'Validated' {
                
                if (gOrdNums.size() > 0){
                    queryOrd +=  ' and OrderNum__c = :gOrdNums ';
                }
                return Database.getQueryLocator(queryOrd);  // Read ETL Orders
            }
            when 'Quoted', 'Calculated' {
                return Database.getQueryLocator(queryQTDraft);   // Read QTs
            }
            when 'Approved' {
                return Database.getQueryLocator(queryQTApprove);   // Read QTs
            }
            when 'Accepted' {
                return Database.getQueryLocator(queryQTAccept);   // Read QTs
            }
            when else {
                return Database.getQueryLocator(queryAct);  // Read Accounts
            } 
        }
        
    }

    public void execute(Database.BatchableContext BC, List<SObject> lstData) {

        List<ZVP_ClipperOrderETL__c> lstOrds = new List<ZVP_ClipperOrderETL__c>();
        Set<String> legCustNums = New Set<String>();
        Set<Id> AcctIds = new Set<Id>();
        Map<String,SObject> mapAccts = New Map<String,SObject>();
        List<Account> lstActs = New List<Account>();
        Set<String> orderNums = New Set<String>();
        List<SBQQ__Quote__c> lstQTs = new List<SBQQ__Quote__c>();
        String oneorderNum = '';

        switch on gStatus {
            when 'New', 'Error' {
                for ( Sobject s: lstData ){
                    Account a = (Account) s;
                    AcctIds.add(a.id);
                    legCustNums.add(a.ZVP_Legacy_Acct_ID__c);
                    legCustNums.add(a.ZVP_Legacy_SFAcct_ID__c);
                    mapAccts.put(a.ZVP_Legacy_Acct_ID__c,a);
                    mapAccts.put(a.ZVP_Legacy_SFAcct_ID__c,a);
                }
                /*
                AcctIds = CPQ_Utils.getIdSetFromList(lstData, 'Id');
                legCustNums = CPQ_Utils.getStringSetFromList(lstData, 'ZVP_Legacy_Acct_ID__c');
                mapAccts =  CPQ_Utils.getMapByProp(lstData, 'ZVP_Legacy_Acct_ID__c') ;
                */
                lstActs = (List<Account>) lstData;
            }
            when 'Validated' {
                legCustNums = CPQ_Utils.getStringSetFromList(lstData, 'CustomerNum__c');
                orderNums = CPQ_Utils.getStringSetFromList(lstData, 'OrderNum__c');
                if (orderNums.size() > 0){  // Process First Order Per Batch 
                    oneorderNum = new List<String> (orderNums).get(0); //returns First Order
                }
                gLegActNums = legCustNums;
                lstActs = Database.query(queryAct);
                for ( Account a: lstActs){
                    mapAccts.put(a.ZVP_Legacy_Acct_ID__c,a);
                    mapAccts.put(a.ZVP_Legacy_SFAcct_ID__c,a);
                }
                //mapAccts =  CPQ_Utils.getMapByProp(lstActs, 'ZVP_Legacy_Acct_ID__c') ;
            }
            when 'Quoted', 'Calculated', 'Approved', 'Accepted' {
                lstQTs = (List<SBQQ__Quote__c>) lstData;
            }

            when else {
                
            }
        }
        

        switch on gStatus {
            when 'New', 'Error' {
                lstOrds = [Select Id, Name, OrderNum__c,
                    AdvertIssueID__c, ParentAdvertIssueID__c,MailingNotes__c, 
                    CustomerNum__c, CustomerName__c, CustomerID__c,
                    BookName__c, BookNum__c,IssueCode__c,MailDate__c,AdvertSize__c,Price__c,
                    DiscountAmt__c,DiscountDesc__c,TradeVal__c,tradeItem__c,Salesrep__c,
                    InsertCode__c,InsertDescription__c,desiredInserttypeID__c,desiredQuantity__c,
                    SubTeamID__c,AdvertStatusID__c,Notes__c,SalesforceID__c,PrepDate__c,
                    PrintDate__c,PrintQty__c,TotalMailQty__c,TargetQty__c,EmployeeID__c,
                    Employee_SFID__c,CompanyID__c,CompanyName__c,CompanyAbbr__c,
                    FD__c,CNC__c,WrapZoneID__c,WrapProfileID__c,WrapName__c,PageNumber__c,
                    PagePosition__c,MapScenarioID__c,CTActivationDate__c,CTBusinessPhone__c,
                    CTProgramLength__c,NumCerts__c,  OrigCerts__c, CertPrice__c, LineItems__c,
                    ZVP_Bundle_Key__c,  DistMethod__c,
                    ZVP_Status__c, ZVP_Status_Message__c, ZVP_Account__c, ZVP_Product__c, ZVP_Price_Book_Entry_Id__c
                        from ZVP_ClipperOrderETL__c 
                    where ZVP_Status__c = :gStatus 
                    and CustomerNum__c in :legCustNums Limit 50000 ]; 
                    if ( lstOrds.size() == 0)   return;

                ValidateClipperOrderETL(lstOrds, lstActs, mapAccts);
            }

            when 'Validated' {
                lstOrds = [Select Id, Name, OrderNum__c,
                    AdvertIssueID__c, ParentAdvertIssueID__c,MailingNotes__c,
                    CustomerNum__c, CustomerName__c, CustomerID__c,
                    BookName__c, BookNum__c,IssueCode__c,MailDate__c,AdvertSize__c,Price__c,
                    DiscountAmt__c,DiscountDesc__c,TradeVal__c,tradeItem__c,Salesrep__c,
                    InsertCode__c,InsertDescription__c,desiredInserttypeID__c,desiredQuantity__c,
                    SubTeamID__c,AdvertStatusID__c,Notes__c,SalesforceID__c,PrepDate__c,
                    PrintDate__c,PrintQty__c,TotalMailQty__c,TargetQty__c,EmployeeID__c,
                    Employee_SFID__c,CompanyID__c,CompanyName__c,CompanyAbbr__c,
                    FD__c,CNC__c,WrapZoneID__c,WrapProfileID__c,WrapName__c,PageNumber__c,
                    PagePosition__c,MapScenarioID__c,CTActivationDate__c,CTBusinessPhone__c,
                    CTProgramLength__c,NumCerts__c,  OrigCerts__c, CertPrice__c, LineItems__c, 
                    ZVP_Bundle_Key__c,DistMethod__c,
                    ZVP_Status__c, ZVP_Status_Message__c, ZVP_Account__c, ZVP_Product__c, ZVP_Price_Book_Entry_Id__c
                        from ZVP_ClipperOrderETL__c 
                    where ZVP_Status__c = :gStatus 
                    and CustomerNum__c in :legCustNums 
                    and OrderNum__c = :oneorderNum
                    order by ZVP_Bundle_Key__c, ParentAdvertIssueID__c, IssueCode__c
                    Limit 50000
                ]; 
                if ( lstOrds.size() == 0)   return;

                ClipperOrderToQuote(lstOrds, lstActs, mapAccts);
            }
            when 'Quoted' {
                Calculate_Quotes(lstQTs);
            }
            when 'Calculated' {
                Approve_Quotes(lstQTs);
            }
            when 'Approved' {
                Accept_Quotes(lstQTs);
            }
            when 'Accepted' {
                Additional_Info_Update(lstQTs);
            }
            when else {
                
            }
        }


    }

    

    public void Calculate_Quotes(List<SBQQ__Quote__c> QTs){
        List<String> CustNums = New List<String>();
        List<String> OrdNums = New List<String>();
        
        for ( SBQQ__Quote__c qt: QTs){
            
            String extId = qt.ZVP_External_Id__c;
            if ( extId.contains('-')){
                CustNums.add(extId.split('-')[0]);
                OrdNums.add(extId.split('-')[1]);
            }
        }
        List<ZVP_ClipperOrderETL__c> etlOrds = [Select Id, Name, CustomerNum__c, OrderNum__c, ZVP_Status__c, ZVP_Bundle_Key__c  
        from ZVP_ClipperOrderETL__c 
        where CustomerNum__c in :CustNums
            and OrderNum__c in :OrdNums  Limit 50000 ];

        for ( SBQQ__Quote__c qt: QTs){
                qt.ZVP_Run_Calculator_Now__c = !qt.ZVP_Run_Calculator_Now__c; 
            }

        try {
            update QTS;
        }catch(Exception e) {
            System.debug('Client Agreed - An exception occurred: ' + e.getMessage());
            for ( ZVP_ClipperOrderETL__c o: etlOrds){
                o.ZVP_Status_Message__c = 'Calculate:' + e.getMessage().left(100) ;
            }
            update etlOrds;
        } finally {

            for ( ZVP_ClipperOrderETL__c o: etlOrds){
                o.ZVP_Status__c = 'Calculated';
            }
            update etlOrds;


        }   

    }

    public void Approve_Quotes(List<SBQQ__Quote__c> QTs){
        List<String> CustNums = New List<String>();
        List<String> OrdNums = New List<String>();
        Set<Id> QtIds = CPQ_UTILS.getIdSetFromList(QTS, 'Id');
        List<SBQQ__Quote__c> lstQuotes = [Select Id, Name , ZVP_Run_Calculator_Now__c , SBQQ__Account__c
                        from SBQQ__Quote__c where id in :QtIds
                        and ZVP_External_Id__c != null
                        and SBQQ__Status__c = 'Draft'];
        if ( lstQuotes.size() == 0) Return;
        SBQQ__Quote__c quote;
        for ( SBQQ__Quote__c qt: QTs){
            quote = qt;
            String extId = qt.ZVP_External_Id__c;
            if ( extId.contains('-')){
                CustNums.add(extId.split('-')[0]);
                OrdNums.add(extId.split('-')[1]);
            }
            
        }


        List<ZVP_ClipperOrderETL__c> etlOrds = [Select Id, Name, CustomerNum__c, OrderNum__c, ZVP_Status__c, ZVP_Bundle_Key__c   
        from ZVP_ClipperOrderETL__c 
        where CustomerNum__c in :CustNums
            and OrderNum__c in :OrdNums Limit 50000 ];

        for ( SBQQ__Quote__c qt: QTs){
            qt.OwnerId = qt.SBQQ__Account__r.OwnerId;
            qt.ZVP_Approval_Required__c = false;
            qt.SBQQ__Status__c = 'Approved';
            qt.RecordTypeId = Util.getRecordType('ZVP_Franchise_CPQ_Locked_Quote');
            qt.ZVP_Run_Calculator_Now__c = !qt.ZVP_Run_Calculator_Now__c;

        }
        try {
            update QTS;
        }catch(Exception e) {
            System.debug('Client Agreed - An exception occurred: ' + e.getMessage());
            for ( ZVP_ClipperOrderETL__c o: etlOrds){
                o.ZVP_Status_Message__c = 'Approve:' + e.getMessage().left(100) ;
            }
            update etlOrds;
        } finally {
            for ( ZVP_ClipperOrderETL__c o: etlOrds){
                o.ZVP_Status__c = 'Approved';
            }
            update etlOrds;
            
        }   

    }

    public void Accept_Quotes(List<SBQQ__Quote__c> QTs){
        List<String> CustNums = New List<String>();
        List<String> OrdNums = New List<String>();
        
        for ( SBQQ__Quote__c qt: QTs){
            
            String extId = qt.ZVP_External_Id__c;
            if ( extId.contains('-')){
                CustNums.add(extId.split('-')[0]);
                OrdNums.add(extId.split('-')[1]);
            }
        }
        List<ZVP_ClipperOrderETL__c> etlOrds = [Select Id, Name, CustomerNum__c, OrderNum__c, ZVP_Status__c, ZVP_Bundle_Key__c  
        from ZVP_ClipperOrderETL__c 
        where CustomerNum__c in :CustNums
            and OrderNum__c in :OrdNums ];

        for ( SBQQ__Quote__c qt: QTs){
            qt.SBQQ__Status__c = 'Accepted';
            qt.ZVP_Client_Agreed_without_e_Signature__c = true;
            qt.ZVP_Signature_Status__c = 'Client Agreed';
        }
        try {
            update QTS;
        }catch(Exception e) {
            System.debug('Client Agreed - An exception occurred: ' + e.getMessage());
            for ( ZVP_ClipperOrderETL__c o: etlOrds){
                o.ZVP_Status_Message__c = 'Accepted:' + e.getMessage().left(100) ;
            }
            update etlOrds;
        } finally {
            for ( ZVP_ClipperOrderETL__c o: etlOrds){
                o.ZVP_Status__c = 'Accepted';
            }
            update etlOrds;
        }   

    }


    
    public void Additional_Info_Update(List<SBQQ__Quote__c> QTs){
        List<String> CustNums = New List<String>();
        List<String> OrdNums = New List<String>();
        Set<Id> QTIds = new Set<Id>();
        Map<Id,String> mapOrdBundleKey = new Map<Id,String>();
        for ( SBQQ__Quote__c qt: QTs){
            
            String extId = qt.ZVP_External_Id__c;
            if ( extId.contains('-')){
                CustNums.add(extId.split('-')[0]);
                OrdNums.add(extId.split('-')[1]);
            }
            QTIds.add(qt.id);
        }
        List<ZVP_ClipperOrderETL__c> etlOrds = [Select Id, Name, CustomerNum__c, OrderNum__c, ZVP_Status__c, 
                                ZVP_Bundle_Key__c  , MailDate__c,
                                AdvertIssueID__c, ParentAdvertIssueID__c,MailingNotes__c ,
                                ZVP_Product__r.ProductCode
                        from ZVP_ClipperOrderETL__c 
                        where CustomerNum__c in :CustNums
                            and OrderNum__c in :OrdNums ];
        for ( ZVP_ClipperOrderETL__c o : etlOrds){
                mapOrdBundleKey.put(o.id, o.ZVP_Bundle_Key__c);
        }
        
        List<SBQQ__QuoteLine__c> lstQLs = [ select Id, Name, SBQQ__Number__c, 
                    ZVP_Product_Display__c, SBQQ__StartDate__c,ZVP_Sales_Line_Header__c,
                    SBQQ__EndDate__c,SBQQ__Quote__r.ZVP_External_Id__c, 
                    ZVP_Legacy_Id__c  , ZVP_Ad_Request__c, SBQQ__Quantity__c
                from SBQQ__QuoteLine__c  
                where SBQQ__Quote__c in :QTIds
                and ( ZVP_Sales_Line_Header__c <> null or ZVP_Ad_Request__c <> null) ];
        // read Dist Versions & Ad Request Cases                
        Set<Id> slhIds = CPQ_Utils.getIdSetFromList(lstQLs, 'ZVP_Sales_Line_Header__c');
        Set<Id> ParentCaseIds = CPQ_Utils.getIdSetFromList(lstQLs, 'ZVP_Ad_Request__c');

        List<ZVP_Distribution_Version__c> lstDvs = [SELECT Id, ZVP_Ad_Request__c, ZVP_VersionCloneId__c , ZVP_Sales_Line_Header__c 
                            FROM ZVP_Distribution_Version__c 
                            where ZVP_Sales_Line_Header__c in :slhIds
                            and ZVP_VersionCloneId__c <> null 
                            and ZVP_Ad_Request__c <> null];
        Set<Id> caseIds = CPQ_Utils.getIdSetFromList(lstDvs, 'ZVP_Ad_Request__c');  
        // Now Read All Ad Requests for the Parent Cases, so that Non-Dist Cases will Combine
        for (Case c: [SELECT Id,CaseNumber,  ZVP_Quote__r.ZVP_External_Id__c, ParentId  
                                FROM Case WHERE ParentId in :ParentCaseIds]) {
            if ( caseIds.contains(c.id))   continue;
            caseIds.add(c.id);
            }                         
        List<Case> AdReqs = [ Select Id, ZVP_Clipper_Reference_Ad__c,ZVP_Details__c, 
                                ZVP_Earliest_Service_Date__c,
                                ZVP_Material_Codes__c, 
                                ZVP_Quote__r.ZVP_External_Id__c
                                from Case 
                                Where id in :caseIds];
        Map<String, SObject> mapDvs =  CPQ_Utils.getMapByProp(lstDvs, 'ZVP_Ad_Request__c');

        List<Case> AdReqsUpdate = new List<Case>();


        for ( Case cs : AdReqs){
            String caseKey = cs.ZVP_Quote__r.ZVP_External_Id__c + '-' + cs.ZVP_Earliest_Service_Date__c + '-' + cs.ZVP_Material_Codes__c;
            caseKey = caseKey.replace(' 00:00:00','');
            system.debug('caseKey:' + caseKey);
            ZVP_Distribution_Version__c dv = (ZVP_Distribution_Version__c) mapDvs.get(cs.id);
            if ( dv != null) {
                if ( dv.ZVP_VersionCloneId__c <> null){
                    cs.ZVP_Clipper_Reference_Ad__c = dv.ZVP_VersionCloneId__c.split('-')[0];    // First Value is AdvertId
                    cs.ZVP_Details__c = cs.ZVP_Clipper_Reference_Ad__c;
                    for (ZVP_ClipperOrderETL__c ord: etlOrds ){
                        if ( ord.MailDate__c == cs.ZVP_Earliest_Service_Date__c && 
                                ord.ZVP_Product__r.ProductCode == cs.ZVP_Material_Codes__c){
                                cs.ZVP_Details__c += ',' + ord.AdvertIssueID__c;
                            }
                    }
                    AdReqsUpdate.add(cs);
                    Continue;
                }
            }   
            // Find the Order ETL Data for Key
            Boolean ordersFound = false;
            for (ZVP_ClipperOrderETL__c ord: etlOrds ){
                if ( ord.ZVP_Bundle_Key__c == caseKey){
                    ordersFound = true;
                    if ( ord.ParentAdvertIssueID__c <> null ){
                        cs.ZVP_Clipper_Reference_Ad__c = ord.ParentAdvertIssueID__c;
                    }
                    else {
                        cs.ZVP_Clipper_Reference_Ad__c = ord.AdvertIssueID__c;
                    }
                    if ( cs.ZVP_Details__c == null ){
                        cs.ZVP_Details__c = cs.ZVP_Clipper_Reference_Ad__c;
                    }
                    else {
                        cs.ZVP_Details__c += ',' + cs.ZVP_Clipper_Reference_Ad__c;
                    }
                    
                    
                }
            }
            if ( ordersFound == true ){
                AdReqsUpdate.add(cs);
                Continue;
            }

            

        }   // Cases
        
        try {
            if ( AdReqsUpdate.size() > 0){
                update AdReqsUpdate;
            }    
        }catch(Exception e) {
            System.debug('Additional Info - An exception occurred: ' + e.getMessage());
            for ( ZVP_ClipperOrderETL__c o: etlOrds){
                o.ZVP_Status_Message__c = 'Additional Info:' + e.getMessage().left(100) ;
            }
            update etlOrds;
            
        } finally {
            for ( ZVP_ClipperOrderETL__c o: etlOrds){
                o.ZVP_Status__c = 'Finish';
            }
            update etlOrds;
        }   

    }   // Other Info 

    public void ValidateClipperOrderETL(List<ZVP_ClipperOrderETL__c> lstOrds, List<Account> lstActs, Map<String,SObject> mapAccts){

        Map<String, SObject> mapProd = CPQ_Utils.getMapByProp( Database.query('select Id, name, ProductCode, ZVP_Quantity_Increments__c,  SBQQ__ChargeType__c,' + 
                                        '  SBQQ__BillingType__c, SBQQ__BillingFrequency__c,' +
                                        ' ZVP_Brands_Allowed__c ' + 
                                        '   from Product2  ' +
                                        '  where IsActive = true'),'ProductCode' );
        
        Set<Id> pbIds = CPQ_Utils.getIdSetFromList(lstActs, 'ZVP_Franchise__r.ZVP_Quote_Price_Book__c');
        Map<String, PricebookEntry> mapPbe = new Map<String, PricebookEntry>();
        system.debug('pbIds:' +  pbIds);
        for ( PricebookEntry pbe: [SELECT Id, Name, ProductCode ,  Pricebook2Id, Pricebook2.Name FROM  PricebookEntry 
                        where Pricebook2Id in :pbIds
                        and IsActive = true and CurrencyIsoCode = 'USD']){
                            mapPbe.put(pbe.Pricebook2Id + '-' + pbe.ProductCode, pbe);
            }
            system.debug('mapPbe:' + mapPbe);
        set<Id> prndistPordIds = new Set<Id>();
        for ( SBQQ__ProductOption__c popt: [select Id, Name, SBQQ__Number__c, SBQQ__OptionalSKU__c, SBQQ__ConfiguredSKU__r.Name, SBQQ__ProductCode__c 
                                from SBQQ__ProductOption__c 
                                where ZVP_Distribution_Type__c = 'Outbound' ]){
                                    prndistPordIds.add(popt.Id);
                                }
        Map<String, ZVP_JobNTA__c> mapIssue = new Map<String, ZVP_JobNTA__c>();

        for ( ZVP_JobNTA__c jn: [select Id, Name, ZVP_Legacy_Issue__c, ZVP_Job_Franchise_Display_Name__c 
                                        from ZVP_JobNTA__c 
                                        where ZVP_Legacy_Issue__c <> null 
                                        and ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c <> 'Sub-NTA [7]' Limit 50000 ]){
                                            mapIssue.put(jn.ZVP_Legacy_Issue__c, jn);
            }

        // Process Each Order Line to Validate
        for ( ZVP_ClipperOrderETL__c ord: lstOrds){
            if ( ord.ZVP_Status__c == 'Error' &&  gStatus == 'Error' ) {    // Reprocess
                ord.ZVP_Status__c = 'New';
            }
            Account act = (Account) mapAccts.get(ord.CustomerNum__c);
            if ( act == null){
                ord.ZVP_Status__c = 'Error';
                ord.ZVP_Status_Message__c = 'Account Not Found';
            }
            else {
                ord.ZVP_Account__c = act.id;
            } 
            // Find Product
            Product2 prod ;

            if ( ord.BookName__c.contains('Call Tracking')){
                prod = (Product2) mapProd.get('CL-CTCONVIRZA');
            }
            if ( ord.AdvertSize__c == 'Shared'){
                prod = (Product2) mapProd.get('CL-MISC');
            }
            else if ( ord.AdvertSize__c == 'DAL'){
                switch on ord.InsertDescription__c {
                    when 'LDP-V Basic' {
                        prod = (Product2) mapProd.get('CL-LDPV');
                    }
                    when 'LDP-V Express' {
                        prod = (Product2) mapProd.get('CL-LDPVE');
                    }
                    when 'Valassis Premium Postcard' {
                        prod = (Product2) mapProd.get('CL-PP');
                    }
                    when 'Valassis Standard Postcard' {
                        prod = (Product2) mapProd.get('CL-SP');
                    }
                    when else {
                        if ( ord.InsertDescription__c.contains('LDP-C')){
                            prod = (Product2) mapProd.get('CL-LDPC');
                        }
                        else {
                            prod = (Product2) mapProd.get('CL-LDPD');
                        } 
                    }
                }
            }   // DAL
            else if ( ord.BookName__c == 'Save Inserts'){
                switch on ord.InsertDescription__c {
                    when 'Valassis Mega Sheet' {
                        prod = (Product2) mapProd.get('CL-MS');
                    }
                    when 'Valassis Value Sheet' {
                        prod = (Product2) mapProd.get('CL-VS');
                    }
                    when 'Valassis Half Sheet' {
                        prod = (Product2) mapProd.get('CL-HS');
                    }
                    when 'Valassis Premium Sheet' {
                        prod = (Product2) mapProd.get('CL-PS');
                    }
                    
                }
            }   // Save Insert
            else if ( ord.BookName__c == 'Save Wrap'){
                switch on ord.AdvertSize__c {
                    when 'Full' {
                        if ( ord.PageNumber__c == '1')
                            prod = (Product2) mapProd.get('CL-WFC');
                        else if ( ord.PageNumber__c == '4')
                            prod = (Product2) mapProd.get('CL-WBC');
                        else if ( ord.PageNumber__c == '2')
                            prod = (Product2) mapProd.get('CL-WP02');
                        else if ( ord.PageNumber__c == '3')
                            prod = (Product2) mapProd.get('CL-WP03');

                    }
                    when '2 Pg Spread' {
                        prod = (Product2) mapProd.get('CL-WTPS');
                    }
                    when else {
                       // prod = (Product2) mapProd.get('CL-WFP'); 
                    }
                }
            }   // Save Wrap
            else if ( ord.BookName__c == 'Solo Direct Mail'){
                switch on ord.InsertDescription__c{
                    when 'Saturation Postcard 9 x 6' {
                        prod = (Product2) mapProd.get('SOLO_Postcard_6x9_Saturated');
                    }
                    when 'Saturation Postcard 11 x 6' {
                        prod = (Product2) mapProd.get('SOLO_Postcard_6x11_Saturated');
                    }
                    when 'Solo Postcard 9 x 6' {
                        prod = (Product2) mapProd.get('SOLO_Postcard_6x9_Targeted');
                    }
                    when 'Solo Postcard 11 x 6' {
                        prod = (Product2) mapProd.get('SOLO_Postcard_6x11_Targeted');
                    }
                    when else {
                        
                    }
                }
            }   // Solo
            
            else if ( ord.AdvertSize__c != 'Insert' && ( ord.CompanyName__c == 'Mint Magazine' || // On-Page Speciality
                        ord.CompanyName__c == 'Mag Deals Sites' || 
                        ord.CompanyName__c == 'Market Magazine' || 
                        ord.CompanyName__c == 'Prestigious Living' || 
                        ord.CompanyName__c == 'Reach' || 
                        ord.CompanyName__c == 'Home and Decor Ideas' || 
                        ord.CompanyName__c == 'House2Home' || 
                        ord.CompanyName__c == 'Great Deals Magazine' ) ){
                switch on ord.AdvertSize__c {
                    
                    when 'Full' {
                        prod = (Product2) mapProd.get('CL-FPSP');
                    }
                    when 'Third' {
                        prod = (Product2) mapProd.get('CL-TOAPSP');
                    }
                    when '2 Pg Spread' {
                        prod = (Product2) mapProd.get('CL-2PSSP');
                    }
                    when 'Front Cover'{
                        prod = (Product2) mapProd.get('CL-FCOVERSP');
                    }
                    when 'Back Cover'{
                        prod = (Product2) mapProd.get('CL-BCOVERSP');
                    }
                    when 'Half' {
                        prod = (Product2) mapProd.get('CL-HHPSP');
                    }
                    
                    when else {
                       //  
                    }
                }
            }   // Speciality  On-Page Products
            else if ( ord.AdvertSize__c == 'Insert' && ord.DistMethod__c == 'Integrated'){   // Integrated Inserts
                switch on ord.InsertDescription__c {
                    when 'Center Insert-8PG', 'Center Insert-8PG - Select zips' {
                        prod = (Product2) mapProd.get('CL-ICI8P');
                    }
                    when 'Inside Postcard Extended', 'Inside Postcard Extended - select zips' {
                        prod = (Product2) mapProd.get('CL-IEIP');
                    }
                    when 'Inside Postcard Jumbo - Select Zips' {
                        prod = (Product2) mapProd.get('CL-IJIP');
                    }
                    when 'Kansa Insert-2 PG', 'Kansa Insert-2 PG - Select zips'  {
                        prod = (Product2) mapProd.get('CL-ILI2P');
                    }
                    when 'Vertical Extended Postcard', 'Vertical Extended Postcard - select zips' {
                        prod = (Product2) mapProd.get('CL-IVEIP');
                    }
                    when 'Menu Vertical Extended - select zips', 'Menu Vertical Extended' {
                        prod = (Product2) mapProd.get('CL-IVEM');
                    }
                    when 'Specialty Value Sheet'{
                        prod = (Product2) mapProd.get('CL-VS');
                    }
                    when 'Valassis Big 4', 'Specialty Big 4' {
                        prod = (Product2) mapProd.get('CL-BF');
                    }
                    when 'Valassis Half Sheet'{
                        prod = (Product2) mapProd.get('CL-HS');
                    }
                    //when 'Menu Vertical Extended' {
                    //    prod = (Product2) mapProd.get('CL-VEM');
                    //}
                    
                    when else {
                    }
                }
            }   // Integrated Inserts
            /*
            else if ( ord.AdvertSize__c == 'Insert' && ( ord.CompanyName__c == 'Mint Magazine' ||   // Speciality Inserts
                        ord.CompanyName__c == 'Mag Deals Sites' || 
                        ord.CompanyName__c == 'Market Magazine' || 
                        ord.CompanyName__c == 'Prestigious Living' || 
                        ord.CompanyName__c == 'Reach' || 
                        ord.CompanyName__c == 'Home and Decor Ideas' || 
                        ord.CompanyName__c == 'House2Home' || 
                        ord.CompanyName__c == 'Great Deals Magazine' ) ){
                            switch on ord.InsertDescription__c {
                            when 'Menu Vertical Extended - select zips' {
                                prod = (Product2) mapProd.get('CL-VEMSP');
                            }
                            when 'Center Insert-8PG - Select zips' {
                                prod = (Product2) mapProd.get('CL-CI8PSP');
                            }
                            when else {
                            }
                        }
            }   // End of Speciality Inserts
            */

            // Now Validate Inserts One More Time if Not Found Before
            if ( prod == null ) {
            if ( ord.AdvertSize__c == 'Insert'){
                switch on ord.InsertDescription__c {
                    when 'Center Insert-8PG - Select zips' {
                        prod = (Product2) mapProd.get('CL-CI8P');
                    }
                    when 'Client Supplied Insert', 'Supplied Insert' {
                        prod = (Product2) mapProd.get('CL-CSILS');
                    }
                    when 'Insert-Digest Size', 'Insert Hometown/OC' {
                        prod = (Product2) mapProd.get('CL-INDIG');
                    }
                    when 'Inside Postcard Extended', 'Inside Postcard Extended - select zips' {
                        prod = (Product2) mapProd.get('CL-EIP');
                    }

                    when 'Inside Postcard Jumbo - Select Zips' {
                        prod = (Product2) mapProd.get('CL-JIP');
                    }
                    when 'Kansa Insert-2 PG', 'Kansa Insert-2 PG - Select zips'  {
                        prod = (Product2) mapProd.get('CL-LI2P');
                    }
                    when 'Menu Vertical Extended - select zips', 'Menu Vertical Extended' {
                        prod = (Product2) mapProd.get('CL-VEM');
                    }
                    when 'Cover Wrap Card - Select Zips', 'Cover Wrap Card' {
                        prod = (Product2) mapProd.get('CL-CWC');
                    }
                    when 'Vertical Extended Postcard', 'Vertical Extended Postcard - select zips' {
                        prod = (Product2) mapProd.get('CL-VEIP');
                    }
                    when 'Money Mailer CSI' {
                        prod = (Product2) mapProd.get('CL-CSIMM');
                    }
                    


                    when else {
                        if ( ord.InsertDescription__c.endswith('CSI')){
                            prod = (Product2) mapProd.get('CL-CSILS');
                        }
                    }
                }   // Insert Desc
            }       // Clipper Insert
            
            else if ( ord.AdvertSize__c == 'AGF Display' ){
                prod = (Product2) mapProd.get('CL-SMARTDISP');
            }
            else if ( ord.AdvertSize__c == 'AGF LF Landing Pg'  || 
                        ord.AdvertSize__c ==  'AGF Landing Pg' || 
                        ord.AdvertSize__c == 'LF Connect' ){
                prod = (Product2) mapProd.get('CL-SMARTDISPWLP');
            }

            else if ( ord.AdvertSize__c.contains('CTV' )){
                prod = (Product2) mapProd.get('CL-CTV');
            }
            else if ( ord.CompanyName__c == 'Get1Free' && ord.InsertDescription__c == 'Core' ){
                switch on ord.AdvertSize__c {
                    
                    when 'Full' {
                        prod = (Product2) mapProd.get('CL-FPDIG');
                    }
                    when 'Third' {
                        prod = (Product2) mapProd.get('CL-TOAPDIG');
                    }
                    when '2 Pg Spread' {
                        prod = (Product2) mapProd.get('CL-2PSDIG');
                    }
                    when 'Front Cover'{
                        prod = (Product2) mapProd.get('CL-FCOVERDIG');
                    }
                    when 'Back Cover'{
                        prod = (Product2) mapProd.get('CL-BCOVERDIG');
                    }
                    when 'Half' {
                        prod = (Product2) mapProd.get('CL-HHPDIG');
                    }
                    when else {
                       //  
                    }
                }
            }   // On-Page Digest
            else {   // Based on AdvtSize 
                switch on ord.AdvertSize__c {
                    
                    when 'Full' {
                        prod = (Product2) mapProd.get('CL-FP');
                    }
                    when 'Third' {
                        prod = (Product2) mapProd.get('CL-TOAP');
                    }
                    when '2 Pg Spread' {
                        prod = (Product2) mapProd.get('CL-2PS');
                    }
                    when 'Front Cover'{
                        prod = (Product2) mapProd.get('CL-FCOVER');
                    }
                    when 'Back Cover'{
                        prod = (Product2) mapProd.get('CL-BCOVER');
                    }
                    when 'Half' {
                        prod = (Product2) mapProd.get('CL-HHP');
                    }
                    when else {
                        //prod = (Product2) mapProd.get('CL-FP'); 
                    }
                }
            }   // Advert Size - Clipper on-Pages
            }   // Prod Not Found  
            if ( prod == null){
                ord.ZVP_Status__c = 'Error';
                ord.ZVP_Status_Message__c = 'Product Not Found';
            }
            else {
                ord.ZVP_Product__c = prod.id;
        

            // Find Price Book Entry 
            PricebookEntry pbe = mapPbe.get( act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c + '-' + prod.ProductCode);
            if ( pbe == null){
                ord.ZVP_Status__c = 'Error';
                ord.ZVP_Status_Message__c = 'Price Book Entry Not Found. '  + act.ZVP_Franchise__r.AccountNumber + '-' + prod.ProductCode;
            }
            else {
                ord.ZVP_Price_Book_Entry_Id__c = pbe.id;
            } 
            }   // Product

            // Find the Issue for Outbound Dist Products
                if ( ord.ZVP_Product__c <> null & prndistPordIds.contains(ord.ZVP_Product__c)){
                    if ( mapIssue.get(ord.IssueCode__c) == null){
                        ord.ZVP_Status__c = 'Error';
                        ord.ZVP_Status_Message__c = 'Issue Not Found.';
                    }
                }
            // If No Erros then Update Validated with Lookups
            if (ord.ZVP_Status__c != 'Error' ){
                ord.ZVP_Status__c = 'Validated';
                ord.ZVP_Status_Message__c = '';
            }
            // Skip Valpak Books Data to Process
            if ( ord.BookName__c != null &  ord.BookName__c.contains('Valpak')){
                ord.ZVP_Status__c = 'Skipped';
            }
            if ( ord.IssueCode__c != null && ord.IssueCode__c.endswith('-25')){
                ord.ZVP_Status__c = 'Skipped';
            }
        }   // For Loop of Ord

        if(lstOrds.size() > 0) {
            System.debug('lstOrds Update: ' + lstOrds);
            //update lstopUpd;
            Database.SaveResult[] results = Database.update(lstOrds, false);   // Save Partial OK
        }
    }

    public void ClipperOrderToQuote(List<ZVP_ClipperOrderETL__c> lstOrds, List<Account> lstActs, Map<String,SObject> mapAccts){
        
        Map<String, List<ZVP_ClipperOrderETL__c>> mapBundles = new Map<String, List<ZVP_ClipperOrderETL__c>>();
        Map<String,SBQQ__Quote__c> mapQts = New Map<String,SBQQ__Quote__c>();
        Map<String,Opportunity> mapOppts = New Map<String,Opportunity>();
        List<Opportunity> opptToCreate = new List<Opportunity>();
        List<SBQQ__Quote__c> qtToCreate = new List<SBQQ__Quote__c>();
        //List<SBQQ__QuoteLine__c> qtLinesToCreate = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> L1quoteLines = new LIst<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> L2quoteLines = new LIst<SBQQ__QuoteLine__c>();
        
        List<ZVP_Sales_Line_Header__c> salesLineHeadersToInsert = new List<ZVP_Sales_Line_Header__c>();
        List<ZVP_Distribution_Version__c> distVersionsToInsert = new List<ZVP_Distribution_Version__c>();
        List<ZVP_Job_NTA_Selection__c> jobNTAsToInsert = new List<ZVP_Job_NTA_Selection__c>();
        ZVP_List_Request__c dr = new ZVP_List_Request__c();
        Boolean drFound = false;
        String emailbody = '';

        Set<Id> AcctIds = CPQ_Utils.getIdSetFromList(lstActs, 'Id');
        // Collect ALl Products and  Options & Price Book Entries
        map<Id,SBQQ__ProductOption__c> mapOpt = new Map<Id, SBQQ__ProductOption__c>();
        /*
        // Read all Desoto Product Codes
        Set<String> desotoProdCodes = new Set<String>();
        for ( SBQQ__ConfigurationAttribute__c cr: [ select Id, SBQQ__Product__c, 
                            SBQQ__Product__r.ProductCode 
                            from SBQQ__ConfigurationAttribute__c   
                            where SBQQ__TargetField__c = 'ZVP_Desoto_Scenario__c' ]){
                                desotoProdCodes.add(cr.SBQQ__Product__r.ProductCode);
                    }
                */
        List<Product2> lstProds = CPQ_Utils.queryAllSObjectFields('Product2', '', 'where IsActive = true');
        Map<String,SObject> mapProdCode = CPQ_Utils.getMapByProp(lstProds, 'ProductCode');
        map<ID, Product2> mapProduct2 = new map<ID,Product2> (lstProds);
        List<SBQQ__ProductOption__c> lstOpt = CPQ_Utils.queryAllSObjectFields('SBQQ__ProductOption__c', 
        ',SBQQ__OptionalSKU__r.ProductCode,SBQQ__ConfiguredSKU__r.ProductCode ', '');
        for ( SBQQ__ProductOption__c opt: lstOpt ){
            if (opt.SBQQ__OptionalSKU__r.ProductCode == 'CL-CTCONVIRZA' && 
                opt.SBQQ__ConfiguredSKU__r.ProductCode <> 'CL-DIGITAL' ) continue;  // CT put on Dig Bundle        
                mapOpt.put(opt.SBQQ__OptionalSKU__c, opt);
            }

        Set<Id> pbIds = CPQ_Utils.getIdSetFromList(lstActs, 'ZVP_Franchise__r.ZVP_Quote_Price_Book__c');
        Map<String, PricebookEntry> mapPbe = new Map<String, PricebookEntry>();
        
        for ( PricebookEntry pbe: [SELECT Id, Name, ProductCode , Pricebook2Id, Pricebook2.Name 
                            FROM  PricebookEntry 
                                where Pricebook2Id in :pbIds 
                                and IsActive = true and CurrencyIsoCode = 'USD']){
                                    mapPbe.put(pbe.Pricebook2Id + '-' + pbe.ProductCode, pbe);
                    }
        // Read All Job/NTAs with Issue Codes
        Set<String> issueCds = CPQ_Utils.getStringSetFromList(lstOrds, 'IssueCode__c');
        
        Map<String, ZVP_JobNTA__c> mapJNTAs = new Map<String, ZVP_JobNTA__c>();

        
        for ( ZVP_JobNTA__c jn: [SELECT Id,Name,  ZVP_Job_Franchise_Display_Name__c,
                                ZVP_Legacy_Issue__c ,ZVP_Projected_Quantity__c,
                                ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c,
                                ZVP_Job__r.ZVP_MailDate__c
                            FROM ZVP_JobNTA__c 
                            WHERE ZVP_Legacy_Issue__c in :issueCds 
                            and ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c <> 'Sub-NTA [7]' 
                                order by ZVP_Job__r.ZVP_MailDate__c ]){
                            string issueKey = jn.ZVP_Legacy_Issue__c;
                            if ( jn.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c <> null ){    // For Wrap Zones
                                issueKey = issueKey + '-' + jn.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c;
                            }
                            mapJNTAs.put(issueKey, jn);  
            }
        // For Off Pages Collect Sub NTA with Mail Date Combination
        Set<String> subNtsStrs = New Set<String>();
        //if ( ParentProd.ProductCode.contains('OFFPAGE')){
            for ( ZVP_ClipperOrderETL__c ord: lstOrds){
                
                if ( ord.MailingNotes__c != null && ord.MailingNotes__c.contains(',')){
                    for ( String s: ord.MailingNotes__c.split(',')){
                        s = s.trim();
                        subNtsStrs.add(s);
                    }
                }

            } 
            system.debug('subNtsStrs:' + subNtsStrs);
            
                if (subNtsStrs.size() > 0 ){
                    for ( ZVP_JobNTA__c jn: [SELECT Id,Name,  ZVP_FranchiseNTA_Lookup__r.ZVP_NTA__c,
                                ZVP_Legacy_Issue__c ,ZVP_Projected_Quantity__c ,
                                ZVP_Job__r.ZVP_MailDate__c
                            FROM ZVP_JobNTA__c 
                            WHERE ZVP_FranchiseNTA_Lookup__r.ZVP_NTA__c in :subNtsStrs
                            and ZVP_Legacy_Issue__c in :issueCds 
                            and ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c = 'Sub-NTA [7]' 
                                order by ZVP_Job__r.ZVP_MailDate__c ]){
                            string subNtaKey = '';
                            subNtaKey =  jn.ZVP_Legacy_Issue__c + '-' + jn.ZVP_FranchiseNTA_Lookup__r.ZVP_NTA__c;
                            system.debug('SubNTA Key:' + subNtaKey);
                            mapJNTAs.put(subNtaKey, jn);  
                }   // Sub NTA
                }
       //     }   // Off Page


        // Collect the Data by Cust + Ord + MailDate + ProductCode  with all Issues
        // Create 1 Bundle For Each Cust + Ord + MailDate + ProductCode  with All Issues as Dist NTAs
        for ( ZVP_ClipperOrderETL__c ord: lstOrds){
            //if ( ord.PrintDate__c == null)  ord.PrintDate__c = ord.MailDate__c;
            String key = ord.ZVP_Bundle_Key__c;
            if ( mapBundles.get(key) == null ){
                mapBundles.put(key, new List<ZVP_ClipperOrderETL__c>() );
            }
            List<ZVP_ClipperOrderETL__c> lstO1 = mapBundles.get(key);
            lstO1.add(ord);
            mapBundles.put(key, lstO1 );
        }
        String ordNum;
        // Satrt Save Point at the begining
        Savepoint sp = Database.setSavepoint(); 
        Boolean anyError = false;

        //Account act = (Account) mapAccts.get(ordHeader.CustomerNum__c);
        Account act = lstActs[0];
        system.debug('act:' + act);
        // Read CCO Deal for this Account if any
        list<ZVP_List_Request__c> drs = [select Id, Name,  ZVP_Account__c,
                                    ZVP_Business_Highlights__c,
                                    ZVP_Deal_Write_Up__c,
                                    ZVP_Disclaimer__c ,
                                    ZVP_Value_Description__c,
                                    ZVP_Deal_Price__c,
                                    ZVP_Deal_Value__c,
                                    ZVP_Expiration_Length__c,
                                    ZVP_Max_Gift_Qty_Per_Consumer__c ,
                                    ZVP_Max_Qty_Per_Consumer__c,
                                    ZVP_List_Request_Status__c,
                                    ZVP_Deal_Title_Supplied__c 
                    from ZVP_List_Request__c  where ZVP_Account__c = :act.id 
                and ZVP_Value_Description__c  = 'Migrated' Limit 1];
            if (drs.size() > 0){
                drFound = true;
                dr = drs[0];
            }
            else {
                dr = new ZVP_List_Request__c();
            }

        Integer Line_number = 1;
        for (String s: mapBundles.KeySet() ){
            List<ZVP_ClipperOrderETL__c> lstordEtlData = mapBundles.get(s);
            ZVP_ClipperOrderETL__c ordHeader = lstordEtlData[0];
            ZVP_ClipperOrderETL__c bundle = lstordEtlData[0];   // Cust + Ord + Print Date
            system.debug('bundle:' + bundle);
            ordNum = ordHeader.OrderNum__c;
            
            // Now Create Quote Header for Cust + Ord , so Each Print Date is Bunlde
            String quoteKey = ordHeader.CustomerNum__c + '-' + ordHeader.OrderNum__c;
            quoteKey = quoteKey.right(18);
            SBQQ__Quote__c qtReference;
            Opportunity optReference;
            if ( mapQts.get(quoteKey) != null){
                qtReference = mapQts.get(quoteKey);
                optReference = mapOppts.get(quoteKey);
            }
            else {
                qtReference = new SBQQ__Quote__c(ZVP_External_Id__c = quoteKey);
                optReference = new Opportunity(ZVP_Opportunity_External_ID__c = quoteKey);
                mapQts.put(quoteKey, qtReference);
                mapOppts.put(quoteKey, optReference);

                Opportunity parentOppt = new Opportunity( AccountId = act.Id,
                                                        OwnerId = act.OwnerId,
                                                        Name = 'Clipp Order: ' + ordHeader.OrderNum__c,
                                                        ZVP_Opportunity_External_ID__c = quoteKey,
                                                        StageName = 'Planning' ,
                                                        Type = 'Existing Business',
                                                        Pricebook2Id = act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c,
                                                        SBQQ__QuotePricebookId__c = act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c,
                                                        CloseDate = System.today() );
    
                // Create Parent QT Object with all Fields andinsert.
                SBQQ__Quote__c parentQt = new SBQQ__Quote__c(
                        SBQQ__Account__c = act.Id,
                        OwnerId = act.OwnerId,
                        SBQQ__Type__c = 'Quote',
                        SBQQ__Status__c = 'Draft',
                        SBQQ__StartDate__c = ordHeader.MailDate__c,
                        SBQQ__SubscriptionTerm__c = 12,
                        SBQQ__PriceBook__c = act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c,
                        SBQQ__PricebookId__c = act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c,
                        SBQQ__Primary__c = true,
                        ZVP_Frequency__c = 1,
                        SBQQ__PrimaryContact__c = act.blng__BillToContact__c,
                        ZVP_External_Id__c = quoteKey,
                        ZVP_Internal_Notes__c = ordHeader.Notes__c + ordHeader.InsertDescription__c);
                parentQt.SBQQ__Opportunity2__r = optReference;      // Assign Oppt Ref

                qtToCreate.add(parentQt);
                
                opptToCreate.add(parentOppt);

            }   // Header Create
            Decimal lineQty = 0;
            Decimal lineAmt = 0;
            Decimal distQty = 0;
            Date DistSt;
            Date DistEnd;
            Long currentTimeMillis = System.currentTimeMillis();
            String cloneId1 = quoteKey + '-' + currentTimeMillis + '-' + Line_number;
            
            SBQQ__ProductOption__c lineOpt = mapOpt.get(bundle.ZVP_Product__c);
            Product2 lineProd = (Product2) mapProduct2.get(bundle.ZVP_Product__c);
            PricebookEntry linepbe = mapPbe.get(act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c + '-' + lineProd.ProductCode);
            Product2 ParentProd;
            PricebookEntry Parentpbe;
            if ( lineProd.ProductCode != 'CL-MISC'){
            ParentProd = (Product2) mapProduct2.get(mapOpt.get(bundle.ZVP_Product__c).SBQQ__ConfiguredSKU__c);
            system.debug('ParentProd:' + ParentProd);
            Parentpbe = mapPbe.get(act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c + '-' + ParentProd.ProductCode);

            
            // Create SLH for Each Bundle If Required
            if ( ParentProd.ZVP_Line_Needs_Sales_Line_Header__c &&
                lineProd.ZVP_is_Desoto_Scenario_Req__c == false  ){
            salesLineHeadersToInsert.add(new ZVP_Sales_Line_Header__c(
                    ZVP_Franchise__c = act.ZVP_Franchise__c,
                    ZVP_Short_Name__c = act.Name + ' - ' +
                                Util.DatetoDateTime(bundle.MailDate__c).format('MMMMM') + ' - ' +
                                Util.DatetoDateTime(bundle.MailDate__c).format('YYYY'),
                    ZVP_HeaderCloneId__c  = cloneId1
                ));
            
            
                Map<String,String> dvGroupsMap = new Map<String,String>();
                Integer dvIndex = 1;

                for ( ZVP_ClipperOrderETL__c ord: lstordEtlData){   // All Issues for this Bundle

                    // Create One Version Per Bundle Key+PaentAdvertIssue, If Parent AdvertIssue Found
                    // If NO Parent AdvertIssue then Single Version per Bundle
                String versionKey = '';
                String cloneIddv =  '';
                String shortName = '';
                if ( ord.ParentAdvertIssueID__c != null){
                    versionKey = ord.ParentAdvertIssueID__c;
                }
                else {
                    versionKey = ord.ZVP_Bundle_Key__c;
                }
                // Use Same Version If already exists for the Key, if Not Create New One
                if (dvGroupsMap.get(versionKey) != null) {
                    cloneIddv = dvGroupsMap.get(versionKey);
                }
                else {
                    dvIndex++;
                    if ( ord.ParentAdvertIssueID__c != null){
                        cloneIddv =  ord.ParentAdvertIssueID__c + '-' + ord.OrderNum__c + '-' + Line_number + '-' + dvIndex ;
                        shortName = bundle.BookName__c.Left(20) + '-' + ord.ParentAdvertIssueID__c ;
                    }
                    else {
                        cloneIddv =  ord.AdvertIssueID__c + '-' + ord.OrderNum__c + '-' + Line_number + '-' + dvIndex ;
                        shortName = bundle.BookName__c.Left(20) + '-' + ord.AdvertIssueID__c ;
                    }
                    
                    distVersionsToInsert.add(new ZVP_Distribution_Version__c(
                    ZVP_Pending_Short_Name__c = shortName,
                    ZVP_Pending_Add__c = True,  
                    ZVP_Pending_Bulk_Quantity__c = 0,
                    ZVP_Pending_Supplements_Quantity__c = 0,
                    ZVP_VersionCloneId__c = cloneIddv,
                    ZVP_Sales_Line_Header__r = New ZVP_Sales_Line_Header__c(ZVP_HeaderCloneId__c = cloneId1)
                ));
                    dvGroupsMap.put(versionKey, cloneIddv);
                }
                    

                if ( ParentProd.ProductCode.contains('ONPAGE')){
                    string issueKey = ord.IssueCode__c;
                    if ( ord.BookName__c == 'Save Wrap' ){    // For Wrap Zones
                        issueKey = issueKey + '-' + ord.WrapProfileID__c;
                    }
                    ZVP_JobNTA__c jn = mapJNTAs.get(issueKey);
                
                    if ( jn <> null ){
                        jobNTAsToInsert.add ( new ZVP_Job_NTA_Selection__c (
                                ZVP_JobNTA__c = jn.id,      // Job NTA Id
                                ZVP_Product__c = lineProd.id,   // Product Outbound
                                ZVP_Distribution_Version__r = new ZVP_Distribution_Version__c(ZVP_VersionCloneId__c =  cloneIddv)
                        ));
                        distQty += jn.ZVP_Projected_Quantity__c;
                        if ( DistSt == null){
                            DistSt = jn.ZVP_Job__r.ZVP_MailDate__c;
                            DistEnd = jn.ZVP_Job__r.ZVP_MailDate__c;
                        }
                        if ( DistSt > jn.ZVP_Job__r.ZVP_MailDate__c)
                            DistSt = jn.ZVP_Job__r.ZVP_MailDate__c;     // EMD
                        if ( DistEnd < jn.ZVP_Job__r.ZVP_MailDate__c)
                            DistEnd = jn.ZVP_Job__r.ZVP_MailDate__c;    // Last Mail Date
                    }
                    else {
                        if ( ord.BookNum__c == '00829' || ord.BookNum__c == '00830' ){
                            // Skip Issue Not Found Validation, so that Quotes Will Create w/o Dist
                        }
                        else {
                        //anyError = true;      // Don't Raise Error , Proceed w/o Dist of this Issue
                        System.debug('   Job/NTA Not Found for Issue: ' + issueKey + '\n');
                        if ( !emailbody.contains(issueKey)){
                            if ( !emailbody.contains('No Job/NTA')){
                            emailbody += 'No Job/NTA: ' + issueKey + '\n';
                            }
                            else{
                                emailbody += ' ,' + issueKey + '\n';
                            }
                            }
                        }
                        
                    }   // Job NTA for Issue
                }   // On Page Dist
                // for Off-Pages Create a Job NTA Selection for Each Sub NTA if Found from Mailing Notes
                if ( (ParentProd.ProductCode.contains('OFFPAGE') || ParentProd.ProductCode.contains('CL-LDPP')) &&
                        lineOpt.ZVP_Distribution_Type__c == 'Outbound'){
                    if ( ord.MailingNotes__c != null && ord.MailingNotes__c.contains(',')){
                        for ( String sub: ord.MailingNotes__c.split(',')){
                            sub = sub.trim();
                            string subNtaKey = ord.IssueCode__c + '-' + sub;
                            system.debug('Mailing Notes Sub NTA:' + subNtaKey);
                            ZVP_JobNTA__c jSubNta = mapJNTAs.get(subNtaKey);
                            if ( jSubNta == null) {
                                if ( !emailbody.contains('No SubNTA')){
                                    emailbody += 'No SubNTA: ' + subNtaKey + '\n';
                                    }
                                    else{
                                        emailbody += ' ,' + subNtaKey + '\n';
                                    }
                                  Continue;   // No Sub NTA Skip
                                }
                            jobNTAsToInsert.add ( new ZVP_Job_NTA_Selection__c (
                                ZVP_JobNTA__c = jSubNta.id,      // Job NTA Id
                                ZVP_Product__c = lineProd.id,   // Product Outbound
                                ZVP_Distribution_Version__r = new ZVP_Distribution_Version__c(ZVP_VersionCloneId__c =  cloneIddv)
                        ));
                        distQty += jSubNta.ZVP_Projected_Quantity__c;
                        if ( DistSt == null){
                            DistSt = jSubNta.ZVP_Job__r.ZVP_MailDate__c;
                            DistEnd = jSubNta.ZVP_Job__r.ZVP_MailDate__c;
                        }
                        if ( DistSt > jSubNta.ZVP_Job__r.ZVP_MailDate__c)
                            DistSt = jSubNta.ZVP_Job__r.ZVP_MailDate__c;     // EMD
                        if ( DistEnd < jSubNta.ZVP_Job__r.ZVP_MailDate__c)
                            DistEnd = jSubNta.ZVP_Job__r.ZVP_MailDate__c;    // Last Mail Date

                        }   // Notes Sub-NTA loop
                    }   // Notes
    
                    
                }

                }   // For Each Issue

            }   // SLH
        }   // Not MISC 
            for ( ZVP_ClipperOrderETL__c ord: lstordEtlData){   // All Issues for this Bundle
                if ( ord.TotalMailQty__c != null && ord.TotalMailQty__c != 0 ){
                    lineQty += ord.TotalMailQty__c / 1000;
                }
                else if (  ord.desiredQuantity__c != null && ord.desiredQuantity__c != '0'){
                    if ( ParentProd.Family == 'Solo'){
                        lineQty += Decimal.valueOf(Util.cleanupString(ord.desiredQuantity__c));
                    }
                    else{
                        lineQty += Decimal.valueOf(Util.cleanupString(ord.desiredQuantity__c))  / 1000;
                    }
                    
                }
                else {
                    lineQty += ord.TargetQty__c;
                }
                
                lineAmt += ord.Price__c + ord.LineItems__c - ord.DiscountAmt__c - ord.TradeVal__c;
            }
            if ( lineQty == 0)  lineQty = 1;
            if ( lineAmt < 0 ) lineAmt = 0;
            if ( bundle.MapScenarioID__c == '0') bundle.MapScenarioID__c = null;
            if ( ParentProd != null ){
            SBQQ__QuoteLine__c newql = new SBQQ__QuoteLine__c(
                        SBQQ__StartDate__c =  bundle.MailDate__c,
                        SBQQ__Product__c = ParentProd.Id,    // Bundle Header
                        SBQQ__Quantity__c = 1,
                        SBQQ__ListPrice__c = 0,
                        ZVP_Do_Not_Fire__c = true,  // Not Replace with Rate Card
                        SBQQ__PricebookEntryId__c = Parentpbe.Id,
                        SBQQ__BillingFrequency__c = ParentProd.SBQQ__BillingFrequency__c,
                        SBQQ__BillingType__c = ParentProd.SBQQ__BillingType__c,
                        SBQQ__Bundle__c = false,
                        SBQQ__ChargeType__c = ParentProd.SBQQ__ChargeType__c,
                        SBQQ__PricingMethod__c = ParentProd.SBQQ__PricingMethod__c,
                        SBQQ__SubscriptionBase__c = ParentProd.SBQQ__SubscriptionBase__c,
                        SBQQ__SubscriptionType__c = parentProd.SBQQ__SubscriptionType__c,
                        SBQQ__ProductSubscriptionType__c = parentProd.SBQQ__SubscriptionType__c,
                        SBQQ__SubscriptionPricing__c = ParentProd.SBQQ__SubscriptionPricing__c,
                        SBQQ__PriceEditable__c = ParentProd.SBQQ__PriceEditable__c,
                        ZVP_Line_Needs_Sales_Line_Header__c = ParentProd.ZVP_Line_Needs_Sales_Line_Header__c,
                        ZVP_Non_Promotional_Price__c = parentProd.ZVP_Non_Promotional_Price__c,
                        ZVP_Quantity_Increments__c = parentProd.ZVP_Quantity_Increments__c,
                        ZVP_StartDateFromDistribution__c = distSt,
 //                       ZVP_EndDateFromDistribution__c = DistEnd, // Don't Populate End Date for Subsc
                        ZVP_Print_Dist_Qty__c = DistQty,
                        ZVP_Include_Markup_Down_Commissions__c = false,
                        ZVP_Versioning__c = ParentProd.ZVP_Versioning__c ,
                        ZVP_Bundle_Deal_Name__c = bundle.MapScenarioID__c,
                        SBQQ__SubscriptionTerm__c = 1   // ParentProd.SBQQ__SubscriptionTerm__c 
                );
                newql.ZVP_ParentCloneId__c = cloneId1;
                newql.SBQQ__Number__c = Line_number++;
                newql.SBQQ__Quote__r =  qtReference;
                if ( ParentProd.ZVP_Line_Needs_Sales_Line_Header__c &&
                    lineProd.ZVP_is_Desoto_Scenario_Req__c == false ){   // Only SLH Need assign SLH
                    newql.ZVP_Sales_Line_Header__r = new ZVP_Sales_Line_Header__c(ZVP_HeaderCloneId__c = cloneId1);        
                }
                if ( ParentProd.Family == 'Solo'){
                    newql.ZVP_Campaign_Type__c = 'B2B';
                    newql.ZVP_In_Blue_Envelope__c = 'Yes - New';
                }
                L1quoteLines.add(newql);
            }   // Parent Bundle

            Decimal listPrice = lineAmt / lineQty;
            Decimal listPricePostage = 0;
            if ( ParentProd != null ){
            if ( ParentProd.ProductCode == 'CL-LDPP' ){
                listPrice = listPrice + 10;         // Add 10/M 
                listPricePostage = listPrice * 0.11 ;
                listPrice = listPrice - listPricePostage;       // Remaining will be Print
            }
            else if ( ParentProd.ProductCode == 'CL-ONPAGE' ||  ParentProd.ProductCode == 'CL-OFFPAGE'){
                listPrice += listPrice  * 0.015;     // Add 1.5% 
            }
            else if ( ParentProd.Family == 'Solo' ){
                if ( bundle.InsertCode__c.startsWith('SOP') ){
                    listPricePostage = listPrice * 0.361 ;
                }
                else {
                    listPricePostage = listPrice * 0.201 ;  
                }
                listPrice = listPrice - listPricePostage;       // Remaining will be Print
            }
        }   // Parent Based
            listPrice = listPrice.setScale(3, System.RoundingMode.CEILING);
            if ( bundle.InsertCode__c == 'Open Opportunity'){ 
                listPrice = null;           // SO that Rate card will be Aplied for New Sales
            }
            SBQQ__QuoteLine__c newql2 = create_new_ql(bundle,lineProd,lineOpt, linepbe, lineQty, listPrice  );
            
                if ( listprice == 0){
                    newql2.ZVP_Rate_Card_Price__c = -1; // Set Diff Value so Rate Card Will Not Change List
                }
                if ( lineProd.ZVP_is_Desoto_Scenario_Req__c == true   && 
                            bundle.MapScenarioID__c != null) {  // Desoto Required
                    newql2.ZVP_Desoto_Scenario__c = Decimal.valueOf(bundle.MapScenarioID__c);
                }  
                if ( lineProd.ProductCode != 'CL-MISC')
                    newql2.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId1);

                newql2.SBQQ__Number__c = Line_number++;
                newql2.SBQQ__Quote__r =  qtReference;        
                L2quoteLines.add(newql2);
                // CCO Deal Add Additional Line
                if ( bundle.fd__c == 1){ 
                    
                    if ( drFound == false  ){
                        system.debug('Data Request for CCO Create');
                        dr.ZVP_Account__c = act.id;
                        dr.RecordTypeId = util.getRecordType('ZVP_CCO_Request');
                        dr.ZVP_List_Type__c = 'CCO';
                        dr.ZVP_Business_Highlights__c = 'ESP Data';
                        dr.ZVP_Deal_Write_Up__c = 'ESP Data';
                        dr.ZVP_Disclaimer__c = 'ESP Data';
                        dr.ZVP_Value_Description__c = 'Migrated';
                        dr.ZVP_Deal_Price__c = 0;
                        dr.ZVP_Deal_Value__c = 0;
                        dr.ZVP_Expiration_Length__c = '180 Days';
                        dr.ZVP_Valid_For_Days__c = 180;
                        dr.ZVP_Max_Gift_Qty_Per_Consumer__c = 3;
                        dr.ZVP_Max_Qty_Per_Consumer__c = 5;
                        dr.ZVP_List_Request_Status__c = 'Completed';
                        dr.ZVP_Deal_Title_Supplied__c = '0 For 0 Worth Of Migrated';
                        insert dr;
                        drFound = true;
                    }

                    SBQQ__ProductOption__c ccoOpt;
                    Product2 ccoProd = (Product2) mapProdCode.get('CL-CCODEAL');
                    // Find CCO Option Based on Parent Bundle 
                    
                    for ( SBQQ__ProductOption__c  opt: lstOpt){
                        if ( opt.SBQQ__OptionalSKU__r.ProductCode == ccoProd.ProductCode && 
                            opt.SBQQ__ConfiguredSKU__r.ProductCode == lineOpt.SBQQ__ConfiguredSKU__r.ProductCode ){
                                ccoOpt = opt;       // CCO Deal Configured Same Print Prod On-Page/Off-Page
                            }
                    }

                    PricebookEntry lineCCOpbe = mapPbe.get(act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c + '-' + ccoProd.ProductCode);
                    SBQQ__QuoteLine__c newql3 = create_new_ql(bundle,ccoProd,ccoOpt, lineCCOpbe, decimal.valueOf(bundle.NumCerts__c ),0  );
                    

                        newql3.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId1);
                        newql3.SBQQ__Number__c = Line_number++;
                        newql3.SBQQ__Quote__r =  qtReference;  
                        newql3.ZVP_CCO_Deal_Options__c = 'Custom';
                        if ( bundle.CertPrice__c != null){
                            newql3.ZVP_CCO_Deal_Price__c = bundle.CertPrice__c;
                        }
                        else {
                            newql3.ZVP_CCO_Deal_Price__c = ( bundle.NumCerts__c == '0') ? 0 : lineAmt /  decimal.valueOf(bundle.NumCerts__c );
                        }

                        newql3.ZVP_CCO_Deal_Value__c = newql3.ZVP_CCO_Deal_Price__c * 2; 
                        if ( newql3.ZVP_CCO_Deal_Value__c  == 10 ){ 
                            newql3.ZVP_CCO_Deal_Options__c = '10 For 20'; 
                        }
                        else if ( newql3.ZVP_CCO_Deal_Value__c  == 15 ){ 
                            newql3.ZVP_CCO_Deal_Options__c = '15 For 30';
                        }
                        else if ( newql3.ZVP_CCO_Deal_Value__c  == 20 ){ 
                            newql3.ZVP_CCO_Deal_Options__c = '20 For 40';
                        }
                        else if ( newql3.ZVP_CCO_Deal_Value__c  == 25 ){ 
                            newql3.ZVP_CCO_Deal_Options__c = '25 For 50'; 
                        }
                        newql3.ZVP_List_Request__c = dr.id;     // Fill CCO Data Req for CCO Deal
                        

                        L2quoteLines.add(newql3);       // Level 2 Line

                }   // CCO Deal 

                if ( ParentProd != null ){
                // Local Flavor Additional Line, If Option for Bundle is Selected as True

                    SBQQ__ProductOption__c lfvOpt;
                    Product2 lfvProd = (Product2) mapProdCode.get('CL-LOCFLAVOR');
                    system.debug('lfvProd:' + lfvProd);
                    // Find Local Flavor Option Based on Parent Bundle 
                    
                    for ( SBQQ__ProductOption__c  opt: lstOpt){
                        if ( opt.SBQQ__OptionalSKU__r.ProductCode == lfvProd.ProductCode && 
                            opt.SBQQ__ConfiguredSKU__r.ProductCode == lineOpt.SBQQ__ConfiguredSKU__r.ProductCode ){
                                lfvOpt = opt;       // Local Flv Configured Same Print Prod On-Page/Off-Page
                            }
                    }
                    
                    if ( lfvOpt <> null && lfvOpt.SBQQ__Selected__c == true ){
                    PricebookEntry linelfvpbe = mapPbe.get(act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c + '-' + lfvProd.ProductCode);
                    SBQQ__QuoteLine__c newql4 = create_new_ql(bundle,lfvProd,lfvOpt, linelfvpbe, 1,0  );
 
                        newql4.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId1);
                        newql4.SBQQ__Number__c = Line_number++;
                        newql4.SBQQ__Quote__r =  qtReference;  
                        L2quoteLines.add(newql4);       // Level 2 Line

                    }   // Local Flavor Def Selected 

                    // ---------------Solo Add Additional Lines ----------------------//
                if ( ParentProd.Family == 'Solo'){
                    // ------ Add Solo Postage -----------------------/
                    SBQQ__ProductOption__c soloPostOpt;
                    Product2 soloPostProd ;
                    if ( lineProd.ProductCode.contains('Saturated') ){
                        soloPostProd = (Product2) mapProdCode.get('SOLO_Postage_Saturated');
                    }
                    else {
                        soloPostProd = (Product2) mapProdCode.get('SOLO_Postage_Targeted');
                    }

                    for ( SBQQ__ProductOption__c  opt: lstOpt){
                        if ( opt.SBQQ__OptionalSKU__r.ProductCode == soloPostProd.ProductCode && 
                            opt.SBQQ__ConfiguredSKU__r.ProductCode == lineOpt.SBQQ__ConfiguredSKU__r.ProductCode ){
                                soloPostOpt = opt;        
                            }
                    }

                    PricebookEntry soloPostPbe = mapPbe.get(act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c + '-' + soloPostProd.ProductCode);
                    SBQQ__QuoteLine__c newql5 = create_new_ql(bundle,soloPostProd,soloPostOpt, soloPostPbe, lineQty, listPricePostage  );
 
                        newql5.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId1);
                        newql5.SBQQ__Number__c = Line_number++;
                        newql5.SBQQ__Quote__r =  qtReference;  

                        L2quoteLines.add(newql5);       // Level 2 Line
                    //------------ Add Solo Creative Design ----------------//
                    SBQQ__ProductOption__c soloCreDOpt;
                    Product2 soloCreDProd ;

                        soloCreDProd = (Product2) mapProdCode.get('SOLO_Creative_Design');
 
                    for ( SBQQ__ProductOption__c  opt: lstOpt){
                        if ( opt.SBQQ__OptionalSKU__r.ProductCode == soloCreDProd.ProductCode && 
                            opt.SBQQ__ConfiguredSKU__r.ProductCode == lineOpt.SBQQ__ConfiguredSKU__r.ProductCode ){
                                soloCreDOpt = opt;        
                            }
                    }

                    PricebookEntry soloCreDPbe = mapPbe.get(act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c + '-' + soloCreDProd.ProductCode);
                    SBQQ__QuoteLine__c newql6 = create_new_ql(bundle,soloCreDProd,soloCreDOpt, soloCreDPbe, 1,0  );

                        newql6.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId1);
                        newql6.SBQQ__Number__c = Line_number++;
                        newql6.SBQQ__Quote__r =  qtReference;  

                        L2quoteLines.add(newql6);       // Level 2 Line

                        //------------ Add Solo List ----------------//
                    SBQQ__ProductOption__c soloListOpt;
                    Product2 soloListProd ;

                        soloListProd = (Product2) mapProdCode.get('SOLO_Valpak_List');
 
                    for ( SBQQ__ProductOption__c  opt: lstOpt){
                        if ( opt.SBQQ__OptionalSKU__r.ProductCode == soloListProd.ProductCode && 
                            opt.SBQQ__ConfiguredSKU__r.ProductCode == lineOpt.SBQQ__ConfiguredSKU__r.ProductCode ){
                                soloListOpt = opt;        
                            }
                    }

                    PricebookEntry soloListPbe = mapPbe.get(act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c + '-' + soloListProd.ProductCode);
                    SBQQ__QuoteLine__c newql7 = create_new_ql(bundle,soloListProd,soloListOpt, soloListPbe, 1,0  );

                        newql7.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId1);
                        newql7.SBQQ__Number__c = Line_number++;
                        newql7.SBQQ__Quote__r =  qtReference;  

                        L2quoteLines.add(newql7);       // Level 2 Line

                }   // Solo 

                // ------ Add LDP Postage -----------------------/
                if ( ParentProd.ProductCode == 'CL-LDPP' ){
                SBQQ__ProductOption__c ldpPostOpt;
                Product2 ldpPostProd ;
                //if ( lineProd.ProductCode.contains('LDPV') ){
                //    ldpPostProd = (Product2) mapProdCode.get('CL-LDP-V_Postage');
                //}
                //else {
                    ldpPostProd = (Product2) mapProdCode.get('CL-LDP_Postage');
                //}

                for ( SBQQ__ProductOption__c  opt: lstOpt){
                    if ( opt.SBQQ__OptionalSKU__r.ProductCode == ldpPostProd.ProductCode && 
                        opt.SBQQ__ConfiguredSKU__r.ProductCode == lineOpt.SBQQ__ConfiguredSKU__r.ProductCode ){
                            ldpPostOpt = opt;        
                        }
                }

                PricebookEntry ldpPostPbe = mapPbe.get(act.ZVP_Franchise__r.ZVP_Quote_Price_Book__c + '-' + ldpPostProd.ProductCode);
                SBQQ__QuoteLine__c newql8 = create_new_ql(bundle,ldpPostProd,ldpPostOpt, ldpPostPbe, lineQty, listPricePostage  );

                    newql8.SBQQ__RequiredBy__r = new SBQQ__QuoteLine__c(ZVP_ParentCloneId__c = cloneId1);
                    newql8.SBQQ__Number__c = Line_number++;
                    newql8.SBQQ__Quote__r =  qtReference;  

                    L2quoteLines.add(newql8);       // Level 2 Line

                }   // LDP Bundle
            }   // Parent Check
        }   // Bundles

            List<sObject> objectsToInsert = new List<sObject>();
            objectsToInsert.addAll((List<sObject>)(opptToCreate));      // All Oppt
            objectsToInsert.addAll((List<sObject>)(qtToCreate));        // All QT
            //objectsToInsert.addAll((List<sObject>)(qtLinesToCreate));   // All QT Lines
    
            SBQQ.TriggerControl.disable();
            QuoteLineTriggerHandler.SaveFromDistribution = true;
                Database.SaveResult[] resultsQt ;
                Database.SaveResult[] resultsSLH ;
                Database.SaveResult[] resultsVer ;
                Database.SaveResult[] resultsjn ;
                Database.SaveResult[] resultsL1 ;
                Database.SaveResult[] resultsL2 ;
            try {
                resultsQt = Database.insert(objectsToInsert, true);
                resultsSLH = Database.insert(salesLineHeadersToInsert, true);
                resultsVer = Database.insert(distVersionsToInsert, true);
                resultsjn = Database.insert(jobNTAsToInsert, true);
                
                resultsL1 = Database.insert(L1quoteLines, true);
                resultsL2 = Database.insert(L2quoteLines, true);
            } catch(DmlException e) {
                System.debug('The following exception has occurred: ' + e.getMessage());
                    anyError = true;
                    System.debug('   The error to Create Oppt/Quote: '
                            + e.getMessage() + '\n');
                    emailbody += 'Error: ' + ordNum +
                        '==>' + + e.getMessage() + '\n';
                    
            }
            
            
            SBQQ.TriggerControl.enable();

            //system.debug('ETL Quote results:' + results);
            system.debug('ETL Quote results QT JSON:' + JSON.serialize(resultsQt) );
            system.debug('ETL Quote results L1 JSON:' + JSON.serialize(resultsL1) );
            system.debug('ETL Quote results L2 JSON:' + JSON.serialize(resultsL2) );

            // Rollback All if any Error Occured
            if ( anyError) {
                Database.rollback(sp);
                Database.releaseSavepoint(sp);
                for ( ZVP_ClipperOrderETL__c ord: lstOrds){
                    ord.ZVP_Status__c = 'Error';
                    ord.ZVP_Status_Message__c = emailbody.left(225);
                }
                update lstOrds;     // Update Error message, Don't Change Status
            }
            else {
                // Here Update the ETL Table Status to 'Quoted' for all Records
                List<SBQQ__Quote__c> qtsUpd = Database.Query('Select Id, Name,SBQQ__Opportunity2__c,ZVP_External_Id__c, ZVP_Run_Calculator_Now__c from SBQQ__Quote__c where SBQQ__Account__c  in :AcctIds ');
                Map<String,SObject> mapnewQts = CPQ_Utils.getMapByProp(qtsUpd, 'ZVP_External_Id__c');
                Set<Id> optIds = CPQ_Utils.getIdSetFromList(qtsUpd, 'SBQQ__Opportunity2__c' );
                List<Opportunity> optsUpd = [SELECT Id, SBQQ__PrimaryQuote__c FROM Opportunity where id in :optIds];

                // Update ETL Ord Status
                for ( ZVP_ClipperOrderETL__c ord: lstOrds){
                    String quoteKey = ord.CustomerNum__c + '-' + ord.OrderNum__c;
                    quoteKey = quoteKey.right(18);
                    SBQQ__Quote__c qt = (SBQQ__Quote__c) mapnewQts.get(quoteKey);
                    if (qt <> null){
                        ord.ZVP_Status__c = 'Quoted';
                        if ( ord.InsertCode__c == 'Open Opportunity'){  // ALl Steps Finished
                            ord.ZVP_Status__c = 'Finish';   // So thatAll Open Oppt Stay as Draft Quotes 
                        }
                        ord.ZVP_Quote__c = qt.id;
                        ord.ZVP_Status_Message__c = emailbody.left(225);
                    }
                    
                }
                for ( SBQQ__Quote__c qt: qtsUpd){
                    qt.ZVP_Run_Calculator_Now__c = true;    // Calc First Time While Save
                    for ( Opportunity opt: optsUpd){
                        if ( opt.Id == qt.SBQQ__Opportunity2__c)
                            opt.SBQQ__PrimaryQuote__c = qt.id;  // Assign Oppt Primary Qt
                    }
                }
                    
                update optsUpd;      // Update Oppt with Primary QT
                update lstOrds;     // Update Status of ETL Data
                update qtsUpd;      // Calculate Quotes
            }



            if ( emailbody <> ''){
                Util.sendMail(UserInfo.getUserEmail(), 'Clipp Ord ETL QT Failed:' + ordNum,
                            emailbody);
            }
            

            

    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Finished processing');
    }

    public SBQQ__QuoteLine__c create_new_ql( ZVP_ClipperOrderETL__c   bundle  ,
                                Product2 Prod,  SBQQ__ProductOption__c Opt, 
                                PricebookEntry Pbe, Decimal lineQty, Decimal listPrice  ){
    SBQQ__QuoteLine__c newql = new SBQQ__QuoteLine__c(
                                        SBQQ__StartDate__c =  bundle.MailDate__c,
                                        SBQQ__Quantity__c =  lineQty,
                                        SBQQ__ListPrice__c = listPrice,
                                        ZVP_Do_Not_Fire__c = true,  // Not Replace with Rate Card
                                        SBQQ__PricebookEntryId__c = Pbe.Id,
                                        SBQQ__Product__c = Prod.id,
                                        SBQQ__BillingFrequency__c = Prod.SBQQ__BillingFrequency__c,
                                        SBQQ__BillingType__c = Prod.SBQQ__BillingType__c,
                                        SBQQ__Bundle__c = false,
                                        SBQQ__ChargeType__c = Prod.SBQQ__ChargeType__c,
                                        SBQQ__PricingMethod__c = Prod.SBQQ__PricingMethod__c,
                                        SBQQ__SubscriptionBase__c = Prod.SBQQ__SubscriptionBase__c,
                                        SBQQ__SubscriptionType__c = Prod.SBQQ__SubscriptionType__c,
                                        SBQQ__ProductSubscriptionType__c = Prod.SBQQ__SubscriptionType__c,
                                        SBQQ__SubscriptionPricing__c = Prod.SBQQ__SubscriptionPricing__c,
                                        SBQQ__PriceEditable__c = Prod.SBQQ__PriceEditable__c,
                                        ZVP_Line_Needs_Sales_Line_Header__c = Prod.ZVP_Line_Needs_Sales_Line_Header__c,
                                        SBQQ__ProductOption__c = Opt?.id,
                                        SBQQ__OptionType__c = Opt?.SBQQ__Type__c,
                                        ZVP_Distribution_Type__c = Opt?.ZVP_Distribution_Type__c,
                                        ZVP_Aggregate_Quantity__c = Opt?.ZVP_Aggregate_Quantity__c,
                                        SBQQ__DynamicOptionId__c = Opt?.SBQQ__Feature__c,
                                        SBQQ__OptionLevel__c = 1,
                                        SBQQ__DefaultSubscriptionTerm__c = 1,
                                        ZVP_Non_Promotional_Price__c = Prod.ZVP_Non_Promotional_Price__c,
                                        ZVP_Quantity_Increments__c = Prod.ZVP_Quantity_Increments__c,
                                        ZVP_Include_Markup_Down_Commissions__c = false
                                );
                                if ( opt == null ){
                                    newql.ZVP_Aggregate_Quantity__c = false;
                                }
                                return newql;
    }

}