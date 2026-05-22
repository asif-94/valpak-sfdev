public without sharing class bkgjob_AccountProductRate implements Database.batchable<SObject> {
    Set<Id> AcctIds = new Set<ID>();

    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    public String query = 'select Id, Name From Account' +
                                ' where Id in :AcctIds ' ;


    public bkgjob_AccountProductRate() {
        current_datetime = datetime.now(); // Keep Cuurent Time

        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
        where Background_Job_Key__c  = 'AccountProductRate'];
            if ( bkgjobs.size() > 0) {
        last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
        }
        List<ZVP_Order_Product_Summary__c> lstOrdProd = [select Id, Name, ZVP_Contract__r.ContractNumber  ,
                                ZVP_Account__c, ZVP_Origin_Order_Product__r.Product2Id
                                from ZVP_Order_Product_Summary__c 
                                where LastModifiedDate >= :last_success_Datetime 
                                    and ZVP_Contract__c     <> null limit 10000];

        this.AcctIds = CPQ_Utils.getIdSetFromList(lstOrdProd, 'ZVP_Account__c');
    }
    public bkgjob_AccountProductRate(Set<Id> AcctIds) {
        this.AcctIds = AcctIds;
        
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Account> lstcts) {
        AccountProductRate(lstcts);
    }

    public static void AccountProductRate(List<Account> lstcts) {

        Set<Id> AcctIds = CPQ_Utils.getIdSetFromList(lstcts, 'Id');

        Map<String, ZVP_Account_Product_Rate__c> mapAPR = new Map<String, ZVP_Account_Product_Rate__c>();
        Map<String, ZVP_Order_Product_Summary__c> maxOps = new Map<String, ZVP_Order_Product_Summary__c>();
        // Read Existing Account Product Rate Data and Compare with new List

        for (ZVP_Account_Product_Rate__c ap: [select Id, ZVP_Account__c,ZVP_Product__c, ZVP_Product__r.ProductCode, 
                                                ZVP_Contract__c,
                                                ZVP_Start_Date__c, ZVP_Rate__c 
                                            from ZVP_Account_Product_Rate__c 
                                            where ZVP_Account__c in :AcctIds] ){
            String key1 = ap.ZVP_Account__c + '-' + ap.ZVP_Product__r.ProductCode;
           // system.debug('key1:' + key1);
            mapAPR.put(key1, ap);
        }
        // Find the Max Rate Line for Each Account+Product and save in Map
        for ( ZVP_Order_Product_Summary__c ops: [select Id, Name,    ZVP_Product_Code__c,  ZVP_Start_Date__c, 
                        ZVP_Quantity__c, ZVP_Rate__c,  ZVP_Total_Price__c,  
                        ZVP_Account__c, ZVP_Origin_Order_Product__r.Product2Id,
                        ZVP_Contract__c
                        from ZVP_Order_Product_Summary__c 
                        where ZVP_Account__c in :AcctIds
                        and ZVP_Quantity__c > 0 and ZVP_Total_Price__c > 0
                        order by ZVP_Account__c , ZVP_Origin_Order_Product__r.Product2Id , 
                        ZVP_Rate__c desc, ZVP_Start_Date__c Asc  ]){
            String key = ops.ZVP_Account__c + '-' + ops.ZVP_Product_Code__c;
            // First Line for Each Account+Product -> Heighest Rate, Oldest Date
            if ( maxOps.get(key) <> null )  continue;       // Alreay Have Acct+Prod Combo
            maxOps.put(key,ops);
        }
        if ( maxOps.isEmpty() )  return;        // No Data to Process
        
        // Now Compare the Values and Update
        List<ZVP_Account_Product_Rate__c> lstaprUpd = new List<ZVP_Account_Product_Rate__c>();
        List<ZVP_Account_Product_Rate__c> lstaprNew = new List<ZVP_Account_Product_Rate__c>();
        for (String key: maxOps.keySet() ){ 
            ZVP_Order_Product_Summary__c ops = maxOps.get(key);

            ZVP_Account_Product_Rate__c apr = new ZVP_Account_Product_Rate__c();

            if ( mapAPR.get(key) <> null){
                apr = mapAPR.get(key); 
            }
            if ( apr.id == null){   // New
                apr.ZVP_Account__c = ops.ZVP_Account__c;
                apr.ZVP_Product__c = ops.ZVP_Origin_Order_Product__r.Product2Id;
                apr.ZVP_Contract__c = ops.ZVP_Contract__c;
                apr.ZVP_Start_Date__c = ops.ZVP_Start_Date__c;
                apr.ZVP_Rate__c = ops.ZVP_Rate__c;

                lstaprNew.add(apr);
            }
            else {      // Update when Rate or Date Change
                if ( apr.ZVP_Start_Date__c != ops.ZVP_Start_Date__c  || apr.ZVP_Rate__c != ops.ZVP_Rate__c ){
                            apr.ZVP_Contract__c = ops.ZVP_Contract__c;
                            apr.ZVP_Start_Date__c = ops.ZVP_Start_Date__c;
                            apr.ZVP_Rate__c = ops.ZVP_Rate__c;
                            lstaprUpd.add(apr);
                    }
            }

            
            }   // For all Keys

            if ( lstaprNew.size() > 0)  insert lstaprNew;
            if ( lstaprUpd.size() > 0)  Update lstaprUpd;


    }   // Main Logic

    public void finish(Database.BatchableContext BC) {
        // Set the Last Run Datetime back to Scheduler to Keep track Processed Date Time
    if ( current_datetime != null) {
        List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where Background_Job_Key__c  = 'AccountProductRate'];
    for ( ZVP_Background_Job__c bkg : bkgjobs){
        bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
        }
        update bkgjobs;
    }
    System.debug('Finished processing');

    }

/*
	Set<Id> acctIds = new Set<Id>();
acctIds.add('001q000001HCNXWAA5');
Database.executeBatch(new bkgjob_AccountProductRate(acctIds), 1);
*/
}