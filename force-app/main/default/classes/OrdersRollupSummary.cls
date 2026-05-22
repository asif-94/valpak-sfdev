global class OrdersRollupSummary implements Database.Batchable<sObject>, Schedulable {
//----------------------------------------------------------------------------------------//
/*                          Class Document
/*
1. Orders Rollup Summary to Summarize Counts and Latest Graphic Links to Account Level
*/

/*                          Class History
SP120 - Orders Rollup Summary to Summarize Counts and Graphic Links to Account Level
SP128 - Past Graphic Links for Latest Ads Approved/RFO with Same Bill Date
SP130 - Order Rollup Last, Curr and Next Months and Improve Performance
*/

//----------------------------------------------------------------------------------------//
    //Invocable Method
    @InvocableMethod(label='Rollup Summary Orders')
    global static void rollupSumOrders(List<Order__c> Orders) {
        rollupOrders(Orders);
    }
//----------------------------------------------------------------------------------------//
    //Batchable Methods
    global Database.QueryLocator start(Database.BatchableContext bc) {

        return Database.getQueryLocator([SELECT Id, ZVP_Account__c FROM Order__c
          where RecordTypeId = :Util.getRecordType('ZVP_Franchise_Order')
                and ( ZVP_Earliest_Delivery_Date__c = LAST_N_DAYS:70 or
                    ZVP_Earliest_Delivery_Date__c = NEXT_N_DAYS:70  ) ] );              
 
    }
//----------------------------------------------------------------------------------------//
    global void execute(Database.BatchableContext context, List<Order__c> batch){
        Set<Id> accountIds = new Set<Id>();

        for (Order__c ord : batch) {
            accountIds.add(ord.ZVP_Account__c);
        }

        summarizeOrders(accountIds);
    }
//----------------------------------------------------------------------------------------//
    global void finish(Database.BatchableContext context) {}
//----------------------------------------------------------------------------------------//
    //Schedulable Methods
    global void execute(SchedulableContext context){
        OrdersRollupSummary batchJob = new OrdersRollupSummary();
        Database.executeBatch(batchJob);
    }
//----------------------------------------------------------------------------------------//
    //Static Methods
    public static void rollupOrders(List<Order__c> Orders) {
        Set<Id> accountIds = new Set<Id>();

        //Get account Ids from specified Orders
        for (Order__c ord : Orders) {
            accountIds.add(ord.ZVP_Account__c);
        }
        system.debug('Rollup Orders:' + Orders);
        if (accountIds.isEmpty() == false) {
            /*Execute as a future call so that the user doesn't have to wait around for
            the rollup to finish. Unless, already in a future or batch call state then
            just perform the rollup.*/
            if (System.isFuture() == false && System.isBatch() == false) {
                summarizeOrdersAsync(accountIds);
            }
            else {
                new OrdersRollupSummary().summarizeOrders(accountIds);
            }
        }
    }

//----------------------------------------------------------------------------------------//    
    @future
    public static void summarizeOrdersAsync(Set<Id> accountIds) {
        new OrdersRollupSummary().summarizeOrders(accountIds);
    }
//----------------------------------------------------------------------------------------//
    //Public Methods
    public void summarizeOrders(Set<Id> accountIds) {
        //Get Accounts to Update
        List<Account> accounts = queryAccountsById(accountIds);
        system.debug('Summarize Orders Accts:' + accounts);
        Map<Id, clsOrdersSummary> results = getOrderCountsByAccountId(accountIds);
        system.debug('Ord Sum Results:' + results);
        //Loop Accounts and set Summary Values
        List<Account> accountsToUpdate = new List<Account>();
        for (Account acct : accounts) {

            clsOrdersSummary ordsum = new clsOrdersSummary();
            if (results.containsKey(acct.Id)) {
                ordsum = results.get(acct.Id);
            }

            //Determine if Summary Values changed
            if (acct.ZVP_Last_30_Day_Orders__c != ordsum.LAST30DORDS ||
                    acct.ZVP_Next_30_Day_Orders__c != ordsum.NEXT30DORDS ||
                    acct.ZVP_Last_Month_Orders__c != ordsum.LASTMONTHORDS ||
                    acct.ZVP_Current_Month_Orders__c != ordsum.CURRMONTHORDS ||
                    acct.ZVP_Next_Month_Orders__c != ordsum.NEXTMONTHORDS ||
                    acct.ZVP_Past_Graphic_Links__c != ordsum.Past_GraphicLinks) {
                // Assign New Summary Values to Account Object        
                acct.ZVP_Last_30_Day_Orders__c = ordsum.LAST30DORDS;
                acct.ZVP_Next_30_Day_Orders__c = ordsum.NEXT30DORDS;
                acct.ZVP_Last_Month_Orders__c = ordsum.LASTMONTHORDS;
                acct.ZVP_Current_Month_Orders__c = ordsum.CURRMONTHORDS;
                acct.ZVP_Next_Month_Orders__c = ordsum.NEXTMONTHORDS;
                if ( ordsum.Past_GraphicLinks != '')    // Only Overwrite when new Orders
                    acct.ZVP_Past_Graphic_Links__c = ordsum.Past_GraphicLinks;
                accountsToUpdate.add(acct); //Add account to collection to be updated
            }
        }

        if(accountsToUpdate.isEmpty() == false) {
            Database.SaveResult[] saveResults = Database.update(accountsToUpdate, false);

            system.debug('Save Results:' + saveResults);
        }
    }
//----------------------------------------------------------------------------------------//
    public Map<Id, clsOrdersSummary> getOrderCountsByAccountId(Set<Id> accountIds) {
        Map<Id, clsOrdersSummary> resultsByAccountId = new Map<Id, clsOrdersSummary>();
        id prev_acct_id ;
        Date curr_ad_billDate ;
        //Summarize Won Order__c Counts by Account Id
        AggregateResult[] results = aggregateOrderCounts(accountIds);
        for (AggregateResult result : results) {
            Id accountId = (Id) result.get('Account');
            clsOrdersSummary ordsum = new clsOrdersSummary();
            ordsum.LAST30DORDS = (double) result.get('LAST30DORDS');
            ordsum.NEXT30DORDS = (double) result.get('NEXT30DORDS');
            ordsum.LASTMONTHORDS = (double) result.get('LASTMONTHORDS');
            ordsum.CURRMONTHORDS = (double) result.get('CURRMONTHORDS');
            ordsum.NEXTMONTHORDS = (double) result.get('NEXTMONTHORDS');
            ordsum.Past_GraphicLinks = '';
            resultsByAccountId.put(accountId, ordsum);
        }
        
// Read all Order ATPed/RFO with -20 to +30 Days with Bill Date in Reverse Order        
        for ( Order__c ord : [Select ZVP_Account__c, ZVP_Proof_URL__c, 
                                ZVP_Earliest_Delivery_Date__c, ZVP_Bill_Date__c
                                from order__c 
                             WHERE ZVP_Account__c IN :accountIds
                             and ZVP_Order_Status__c = 'Approved to Print [AP]'
                             and ZVP_Graphic_Status__c = 'RFO'
                             and ZVP_Order_Status__c != 'Canceled [C]' 
                             and ( ZVP_Earliest_Delivery_Date__c = LAST_N_DAYS:20
                             or ZVP_Earliest_Delivery_Date__c = NEXT_N_DAYS:30 )
                             order by ZVP_Account__c, ZVP_Bill_Date__c DESC ]){
            clsOrdersSummary orsum = new clsOrdersSummary();
            orsum = resultsByAccountId.get(ord.ZVP_Account__c);
            if ( prev_acct_id == null || prev_acct_id <> ord.ZVP_Account__c) {
                prev_acct_id = ord.ZVP_Account__c;
                curr_ad_billDate = ord.ZVP_Bill_Date__c;
            }
//  Add URL to Past URL Links for Same Bill Date Ads for Each Client            
            if ( curr_ad_billDate == ord.ZVP_Bill_Date__c ){
                if ( util.isBlank(orsum.Past_GraphicLinks) )
                 orsum.Past_GraphicLinks = ord.ZVP_Proof_URL__c;
                else
                    orsum.Past_GraphicLinks = orsum.Past_GraphicLinks + '<br/>' +
                                            ord.ZVP_Proof_URL__c;
            }
            
            resultsByAccountId.put(ord.ZVP_Account__c, orsum);                                 
        }
        system.debug('Ord Counts:' + resultsByAccountId);
        return resultsByAccountId;
    }
//----------------------------------------------------------------------------------------//
    //Query Methods
    private List<Account> queryAccountsById(Set<Id> accountIds) {
        return [SELECT 
                Id 
                ,ZVP_Last_30_Day_Orders__c  
                ,ZVP_Next_30_Day_Orders__c
                ,ZVP_Last_Month_Orders__c
                ,ZVP_Current_Month_Orders__c
                ,ZVP_Next_Month_Orders__c
                ,ZVP_Past_Graphic_Links__c
            FROM 
                Account 
            WHERE 
                Id IN :accountIds];
    }
//----------------------------------------------------------------------------------------//
    private AggregateResult[] aggregateOrderCounts(Set<Id> accountIds) {
        return [SELECT 
                 ZVP_Account__c Account
                , Sum(ZVP_Last_30_Days_Order__c) LAST30DORDS 
                , Sum(ZVP_Next_30_Days_Order__c) NEXT30DORDS 
                , Sum(ZVP_Last_Month_Order__c) LASTMONTHORDS 
                , Sum(ZVP_Current_Month_Order__c) CURRMONTHORDS 
                , Sum(ZVP_Next_Month_Order__c) NEXTMONTHORDS 
            FROM 
                Order__c
            WHERE ZVP_Account__c IN :accountIds
                and ZVP_Order_Status__c != 'Canceled [C]'
            GROUP BY 
                ZVP_Account__c];
    }
//----------------------------------------------------------------------------------------//    
   public class clsOrdersSummary {

        public Double LAST30DORDS;
        public Double NEXT30DORDS;
        public Double LASTMONTHORDS;
        public Double CURRMONTHORDS;
        public Double NEXTMONTHORDS;
        public String Past_GraphicLinks;
   }
//----------------------------------------------------------------------------------------//   
}       // End of Main Class