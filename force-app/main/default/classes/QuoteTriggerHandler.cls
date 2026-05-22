public class QuoteTriggerHandler extends TriggerHandler {
/* -----------------------------------------------------------------------------------------
 * Author: ATG
 * Created: 2018
 * Purpose:
 * Change Log:
 *
 * 07/15/2019   Elle Baird  Updated logic if creating Chargent Order set to Standard Payment
 * 11/22/2019	Elle Baird Commented out order.ChargentOrders__Payment_End_Date__c being set
 -----------------------------------------------------------------------------------------
 */
    //static to prevent duplicate processing on recursion
    @TestVisible private static Set<Id> quotesProcessedForOrders = new Set<Id>();
    @TestVisible private static Set<Id> quotesProcessedForTax = new Set<Id>();
//--------------------------------------------------------------------------------------------------------------------------//
    
    //constructors
    public QuoteTriggerHandler() {
        
    }
//--------------------------------------------------------------------------------------------------------------------------//

    //overrides
    protected override void beforeInsert(){
        System.debug('QuoteTriggerHandler beforeInsert()');
        defaultandCleanCNOA(Trigger.new);
        //(Trigger.new);
    }   // Before Insert
//--------------------------------------------------------------------------------------------------------------------------//

    protected override void beforeUpdate(){
        System.debug('QuoteTriggerHandler beforeUpdate()');
        defaultandCleanCNOA(Trigger.new);
    }   // Before Update

//--------------------------------------------------------------------------------------------------------------------------//
    

    protected override void afterInsert() {
        System.debug('QuoteTriggerHandler afterInsert()');
        AssociateToChargentOrders();
    }   // After Insert
//--------------------------------------------------------------------------------------------------------------------------//

    protected override void afterUpdate() {
        System.debug('QuoteTriggerHandler afterUpdate()');
    /*    for(SBQQ__Quote__c q: (List<SBQQ__Quote__c>)Trigger.new){
            system.debug('Quote: ' + q.Id + '-' + q.Name);
        }
       */ 
        
        AssociateToChargentOrders();

//----------------------quote was accepted, commit NTA selections------------------------------------------------//

        List<SBQQ__Quote__c> acceptedQuotes = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'SBQQ__Status__c', CPQ_Constants.QUOTE_STATUS_ACCEPTED);
        if(acceptedQuotes.size() > 0) {
            CPQ_NTASelectionHandler.commitDistribution(acceptedQuotes);
        }

//----------------------Revert Immedietly on Amendment Cancled------------------------------------------------//

        List<SBQQ__Quote__c> CanceledQuotes = CPQ_Utils.findRecsWithChangedValues(Trigger.new, Trigger.oldMap, 'SBQQ__Status__c', CPQ_Constants.QUOTE_STATUS_CANCELLED);
        if(CanceledQuotes.size() > 0) {
            List<SBQQ__Quote__c> AmendmentQuotes = CPQ_Utils.findRecsWithMatchingValue(CanceledQuotes, 'SBQQ__Type__c', CPQ_Constants.ORDER_TYPE_AMENDMENT );
            if ( AmendmentQuotes.size() > 0)
                CPQ_NTASelectionHandler.revertDistribution(CanceledQuotes);    
        }

        // Remove Link to QL->Renewal Subscription when Start Date Overlaps with Renewal Sub Dates
        remove_QLRenewalSub_whenOverlap(Trigger.New,Trigger.newMap, Trigger.oldMap);


//----------------------quote was Accepted, Auto Ad Requests Create------------------------------------------------//

        Set<Id> qtIds = new Set<Id>();
        for (SObject qtsobj: Trigger.new ){
            //String QtSts = (String) qt.get('SBQQ__Status__c');
            SBQQ__Quote__c Qt = (SBQQ__Quote__c) qtsobj;
            SBQQ__Quote__c oldQt = (SBQQ__Quote__c) Trigger.oldMap.get(qt.Id);
            
            if ( oldQt.SBQQ__Status__c == Qt.SBQQ__Status__c) continue; // no Status Change
 
            if ( Qt.SBQQ__Status__c == 'Accepted' ){
                    qtIds.add(qt.id);   
                }
        }   // QTs
        if(qtIds.size() > 0) {
            //Set<Id> qtIds = CPQ_Utils.getIdSetFromList(Quotes, 'Id');
            if ( Util.isAsyncProcess() || Test.isRunningTest() ) {
                AutoAdRequestCreate_Now(qtIds) ;
            }
            else {
                AutoAdRequestCreate(qtIds) ;
            }
        }
//--------------------------------------------------------------------------------------------------------------------------//


    }   // After Update
//--------------------------------------------Auto Renew------------------------------------------------------------------------------//
//
/*
private static void setQuoteAutoRenew(List<SBQQ__Quote__c> quotes) {

    if (quotes == null || quotes.isEmpty()) return;

    Set<Id> accountIds = new Set<Id>();
    for (SBQQ__Quote__c q : quotes) {
        if (q.SBQQ__Type__c == 'Amendment') continue;
        if (q.SBQQ__Account__c != null) {
            accountIds.add(q.SBQQ__Account__c);
        }
    }
    if (accountIds.isEmpty()) return;

    Map<Id, Account> accMap = new Map<Id, Account>([
        SELECT Id, ZVP_Franchise__r.ZVP_Franchise_Auto_Renew__c
        FROM Account
        WHERE Id IN :accountIds
    ]);

    for (SBQQ__Quote__c q : quotes) {
        if (q.SBQQ__Account__c == null) continue;
        if (q.SBQQ__Type__c == 'Amendment') continue;
        Account a = accMap.get(q.SBQQ__Account__c);
        if (a == null) continue;
        if (a.ZVP_Franchise__r != null && a.ZVP_Franchise__r.ZVP_Franchise_Auto_Renew__c == true) {
            q.ZVP_Auto_Renew__c = true;
        }
    }
}
    */
//--------------------------------------------------------------------------------------------------------------------------//


//--------------------------------------------------------------------------------------------------------------------------//

    private void remove_QLRenewalSub_whenOverlap(List<SBQQ__Quote__c> lstNew,Map<Id, SObject> newMap, Map<Id, SObject> oldMap){
    Set<Id> qtIds = new Set<ID>();
    for (SBQQ__Quote__c qt: lstNew ){
        SBQQ__Quote__c oldQt = (SBQQ__Quote__c)oldMap.get(qt.id);
        // For Renewals Up on Approval Status Change to NON-Null
        if ( qt.SBQQ__Type__c == 'Renewal' && 
            qt.ApprovalStatus__c != null &&
            oldQt.ApprovalStatus__c == null ){
            qtIds.add(qt.id);
        }
    }   // QTs
    if (qtIds.size() == 0)  return;

    List<SBQQ__QuoteLine__c> quoteLines = new List<SBQQ__QuoteLine__c>();
    for ( SBQQ__QuoteLine__c ql: [select Id, Name, SBQQ__Number__c, ZVP_Product_Display__c, 
            SBQQ__StartDate__c, SBQQ__ListPrice__c, SBQQ__Quantity__c, SBQQ__AdditionalDiscount__c,
            SBQQ__NetTotal__c, SBQQ__EffectiveStartDate__c,SBQQ__EffectiveEndDate__c,
            SBQQ__RenewedSubscription__c,
            SBQQ__RenewedSubscription__r.SBQQ__StartDate__c, 
            SBQQ__RenewedSubscription__r.SBQQ__EndDate__c
        from SBQQ__QuoteLine__c
        where SBQQ__Quote__c in :qtIds ]){
            if ( ql.SBQQ__RenewedSubscription__c != null &&
                ql.SBQQ__EffectiveStartDate__c >= ql.SBQQ__RenewedSubscription__r.SBQQ__StartDate__c ){
                    ql.SBQQ__RenewedSubscription__c = null;     // Remove Sub Link
                    quoteLines.add(ql);
                }

        }

    if (quoteLines.size() > 0)
        update quoteLines;


    }   // Overlap

//--------------------------------------------------------------------------------------------------------------------------//
    
    //list of new chargent orders to upsert
    @TestVisible
    private List<ChargentOrders__ChargentOrder__c> ordersToUpsert = new List<ChargentOrders__ChargentOrder__c>();
    private void AssociateToChargentOrders(){
        for(SBQQ__Quote__c q: (List<SBQQ__Quote__c>)Trigger.new) {
            if(qualifyNeedsOrder(q)) {
                if(primaryOrder(q) == null) {
                    System.debug('creating new chargent order');
                    createOrder(q);
                } else {
                    System.debug('Updating existing chargent order');
                    updateOrder(q);
                }
            }
        }
        if(ordersToUpsert.size() > 0) {
            System.debug('ordersToUpsert: ' + ordersToUpsert);
            upsert ordersToUpsert;
            // 11.9.18 (austin turner) - removed additional DML
            // There is not a comment explaining why this was done and it is non-standard, so not exactly sure what the reasoning behind this decisions was
            // update ordersToUpsert;
        }
    }
//--------------------------------------------------------------------------------------------------------------------------//

    //method to link a quote to an order
    @TestVisible
    private void updateOrder(SBQQ__Quote__c q) {
        quotesProcessedForOrders.add(q.Id);
        ChargentOrders__ChargentOrder__c order = primaryOrder(q);
        
        if(order.ZVP_Payment_Collection_Type__c <> 'Recurring Fixed Amount'){
            //get the latest bundle to set the charge amount
            List<SBQQ__QuoteLine__c> newestBundle = getNewestBundle(q);
            System.debug('newestBundle: ' + newestBundle);
            if(newestBundle.size() > 0) {
                order.ChargentOrders__Subtotal__c = newestBundle[0].SBQQ__PackageTotal__c;
                Decimal newestBundleTax = 0.0;
                for(SBQQ__QuoteLine__c quoteLine : newestBundle){
                    newestBundleTax += quoteLine.ZVP_Estimated_Tax__c;
                }
                order.ChargentOrders__Charge_Amount__c = newestBundle[0].SBQQ__PackageTotal__c + newestBundleTax;
            }
    
            if(!relatedActiveGatewaySet.contains(order.ChargentOrders__Gateway__c)) { //required to have an active gateway in order to save
                order.ChargentOrders__Gateway__c = null; 
            }
            
            ordersToUpsert.add(order);
        }    
    }
//--------------------------------------------------------------------------------------------------------------------------//

    //method to make a new order for a quote
    @TestVisible
    private void createOrder(SBQQ__Quote__c q) {
        System.debug('createOrder()');
        quotesProcessedForOrders.add(q.Id);
        ChargentOrders__ChargentOrder__c order = new ChargentOrders__ChargentOrder__c();
        order.ZVP_Primary__c = true;
        order.ChargentOrders__Tax__c = 0;
        order.ChargentOrders__Shipping__c = 0;
        order.ChargentOrders__Payment_Method__c = 'Credit Card';
        order.ChargentOrders__Status__c ='Initiated';
        order.ChargentOrders__Account__c = q.SBQQ__Account__c;
        order.ChargentOrders__Payment_Start_Date__c = q.SBQQ__StartDate__c;
       // order.ChargentOrders__Payment_End_Date__c = q.SBQQ__StartDate__c.addYears(5);
        order.ChargentOrders__Next_Transaction_Date__c = q.SBQQ__StartDate__c;
        order.ChargentOrders__Gateway__c = getDefaultCCGatewayId(q);
        order.ownerid = q.ZVP_Account_Owner_Id__c;        // Account Owner
        order.ZVP_Payment_Collection_Type__c = CPQ_Constants.PMT_COLL_TYPE_STANDARD;

        //get the latest bundle to set the charge amount
        List<SBQQ__QuoteLine__c> newestBundle = getNewestBundle(q);
        System.debug('newestBundle: ' + newestBundle);
        if(newestbundle.size() > 0) {
            System.debug('Setting charge amount from package total on quote line: ' + newestBundle);
            order.ChargentOrders__Subtotal__c = newestBundle[0].SBQQ__PackageTotal__c;
            Decimal newestBundleTax = 0.0;
            for(SBQQ__QuoteLine__c quoteLine : newestBundle){
                newestBundleTax += quoteLine.ZVP_Estimated_Tax__c;
            }
            order.ChargentOrders__Charge_Amount__c = newestBundle[0].SBQQ__PackageTotal__c + newestBundleTax;
            order.ownerid = q.ZVP_Account_Owner_Id__c;        // Account Owner
        } else {
            System.debug(LoggingLevel.ERROR, 'No newest bundle found, setting quote net total');
            order.ChargentOrders__Subtotal__c = q.SBQQ__NetAmount__c;
        }
        ordersToUpsert.add(order);
    }
//--------------------------------------------------------------------------------------------------------------------------//

    //method to determine if a quote qualifies and needs an order
    private Boolean qualifyNeedsOrder(SBQQ__Quote__c q) {
        if(
            q.SBQQ__Type__c != 'Amendment' &&
            q.SBQQ__Account__c != null &&
            isChanged(q, 'SBQQ__Status__c') && q.SBQQ__Status__c =='Accepted' &&
            !quotesProcessedForOrders.contains(q.Id)
        ){
            return true;
        }
        return false;
    }
//--------------------------------------------------------------------------------------------------------------------------//

    //method to return the primary order associated to a quote's account
    private ChargentOrders__ChargentOrder__c primaryOrder(SBQQ__Quote__c q) {
        if(q.SBQQ__Account__c != null && chargentOrdersByAccountId.get(q.SBQQ__Account__c) != null) {
            if(chargentOrdersByAccountId.get(q.SBQQ__Account__c).size() > 1) {
                //more than one primary order found - how do we handle this scenario?
            } else if (chargentOrdersByAccountId.get(q.SBQQ__Account__c).size() == 0) {
                //no primary order found
            } else {
                //one primary order found
                return chargentOrdersByAccountId.get(q.SBQQ__Account__c)[0];
            }
        }
        return null;
    }
//--------------------------------------------------------------------------------------------------------------------------//

    //map that gets all relevant orders for a given account Id
    @TestVisible
    private Map<Id, List<ChargentOrders__ChargentOrder__c>> chargentOrdersByAccountId {get {
        if(chargentOrdersByAccountId == null) {
            chargentOrdersByAccountId = new Map<Id, List<ChargentOrders__ChargentOrder__c>>();
            Set<Id> accountIds = pluckIds(Trigger.new, 'SBQQ__Account__c');
            List<ChargentOrders__ChargentOrder__c> orderList = [SELECT Id, ChargentOrders__Account__c, ChargentOrders__Gateway__c, ZVP_Payment_Collection_Type__c  //rich update missing value here
                                                                FROM ChargentOrders__ChargentOrder__c 
                                                                WHERE ZVP_Primary__c = true AND 
                                                                ChargentOrders__Account__c IN: accountIds];
            for(ChargentOrders__ChargentOrder__c order: orderList) {
                List<ChargentOrders__ChargentOrder__c> orderListForAccount = new List<ChargentOrders__ChargentOrder__c>();
                if(chargentOrdersByAccountId.get(order.ChargentOrders__Account__c) != null) {
                    orderListForAccount = chargentOrdersByAccountId.get(order.ChargentOrders__Account__c);
                }
                orderListForAccount.add(order);
                chargentOrdersByAccountId.put(order.ChargentOrders__Account__c, orderListForAccount);
            }
        }
        return chargentOrdersByAccountId;
    } set;}
//--------------------------------------------------------------------------------------------------------------------------//

    //query to pull back related quote lines sorted by start date, number
    @TestVisible
    private Map<Id, List<SBQQ__QuoteLine__c>> quoteLinesByQuote { get {
        if(quoteLinesByQuote == null) {
            quoteLinesByQuote = new Map<Id, List<SBQQ__QuoteLine__c>>();
            List<SBQQ__QuoteLine__c> quoteLineList = [SELECT Id, Name, SBQQ__Bundle__c, SBQQ__ComponentCost__c, SBQQ__ComponentListTotal__c,
                                                    SBQQ__ComponentTotal__c, SBQQ__EffectiveStartDate__c, SBQQ__Number__c, SBQQ__PackageCost__c, 
                                                    SBQQ__PackageListTotal__c, SBQQ__PackageProductCode__c, SBQQ__PackageProductDescription__c, 
                                                    SBQQ__PackageTotal__c, SBQQ__ProductName__c, SBQQ__Quote__c, SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, //Rich - Added SBQQ Primary Contact
                                                    SBQQ__StartDate__c, SBQQ__Quote__r.Name, ZVP_Estimated_Tax__c 
                                                    FROM SBQQ__QuoteLine__c 
                                                    WHERE SBQQ__Quote__c IN: Trigger.newMap.keySet() 
                                                    ORDER BY  SBQQ__EffectiveStartDate__c ASC, SBQQ__Number__c ASC];
            System.debug('quoteLineList: ' + quoteLineList);
            for(SBQQ__QuoteLine__c quoteLine: quoteLineList) {
                List<SBQQ__QuoteLine__c> quoteLineListForQuote = new List<SBQQ__QuoteLine__c>();
                if(quoteLinesByQuote.get(quoteLine.SBQQ__Quote__c) != null) {
                    quoteLineListForQuote = quoteLinesByQuote.get(quoteLine.SBQQ__Quote__c);
                }
                quoteLineListForQuote.add(quoteLine);
                quoteLinesByQuote.put(quoteLine.SBQQ__Quote__c, quoteLineListForQuote);
            }
            System.debug('quoteLinesByQuote: ' + quoteLinesByQuote);
        }
        return quoteLinesByQuote;
    } set;}
//--------------------------------------------------------------------------------------------------------------------------//

    //method to loop through the quote lines and return the first record with a package total from the sorted list in the map
    private List<SBQQ__QuoteLine__c> getNewestBundle(SBQQ__Quote__c q) {
        List<SBQQ__QuoteLine__c> bundle = new List<SBQQ__QuoteLine__c>();
        if(quoteLinesByQuote.get(q.Id) != null) {            
            for(SBQQ__QuoteLine__c quoteLine: quoteLinesByQuote.get(q.Id)) {
                if(bundle.size() == 0){
                    if(quoteLine.SBQQ__PackageTotal__c != 0 && quoteLine.SBQQ__RequiredBy__c == null) {
                        System.debug('getNewestBundle - found quoteline: ' + quoteLine);
                        //return quoteLine;
                        bundle.add(quoteLine);
                    }
                }else{
                    if(quoteLine.SBQQ__RequiredBy__c == bundle[0].Id || quoteLine.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c == bundle[0].Id){
                        bundle.add(quoteLine);
                    }
                }
            }
            
        }
        if(bundle.size() == 0) System.debug('NEWEST BUNDLE NOT FOUND!');
        return bundle;
    }
//--------------------------------------------------------------------------------------------------------------------------//

    //map queries the quotes related account and the franchise accounts as well pulls back the re
    @TestVisible
    private Map<Id, Account> accountById {get {
        if(accountById == null) {
            Set<Id> accountIds = pluckIds(Trigger.new, 'SBQQ__Account__c');
            //pull back accounts with franchise account information
            for(Account a: [SELECT Id, ZVP_Franchise__c FROM Account WHERE Id IN: accountIds]) {
                accountIds.add(a.ZVP_Franchise__c);
            }
            accountById = new Map<Id, Account>([SELECT Id, ZVP_Franchise__c, (SELECT Credit_Card__c, ChargentBase__Active__c , Is_Primary__c FROM Gateways__r) FROM Account WHERE Id IN: accountIds]);
        }
        return accountById;
    } set;}
//--------------------------------------------------------------------------------------------------------------------------//

    //get the franchise account associated to a quote
    private Account getFranchiseAccount(SBQQ__Quote__c q) {
        if(q != null && q.SBQQ__Account__c != null) {
            Account quoteAccount = accountById.get(q.SBQQ__Account__c);
            if(quoteAccount != null) {
                Account franchiseAccount = accountById.get(quoteAccount.ZVP_Franchise__c);
                if(franchiseAccount != null) {
                    return franchiseAccount;
                }
            }
        }
        return null;
    }
//--------------------------------------------------------------------------------------------------------------------------//

    //get the default CC gateway associated to quote
    private Id getDefaultCCGatewayId(SBQQ__Quote__c q) {
        Account franchiseAccount = getFranchiseAccount(q);
        if(franchiseAccount != null) {
            //match on active, primary and credit card first
            for(ChargentBase__Gateway__c gateway: franchiseAccount.Gateways__r) {
                if(gateway.Credit_Card__c == true &&  gateway.Is_Primary__c && gateway.ChargentBase__Active__c == true) {
                    return gateway.Id;
                }
            }
            //fall back matching requires CC and Active
            for(ChargentBase__Gateway__c gateway: franchiseAccount.Gateways__r) {
                if( gateway.Credit_Card__c == true && gateway.ChargentBase__Active__c) {
                    return gateway.Id;
                }
            }
        }
        return null;
    }
//--------------------------------------------------------------------------------------------------------------------------//

    //set of IDs for active gateways associated to the franchise accounts
    private Set<Id> relatedActiveGatewaySet { get{
        if(relatedActiveGatewaySet == null) {
            relatedActiveGatewaySet = new Set<Id>();
            for(Account a: accountById.values()) {
                if(a.Gateways__r != null && a.Gateways__r.size() > 0) {
                    for(ChargentBase__Gateway__c gateway: a.Gateways__r) {
                        if(gateway.ChargentBase__Active__c == true) {
                            relatedActiveGatewaySet.add(gateway.Id);
                        }
                    }
                }
            }
        }
        return relatedActiveGatewaySet;
    } set; }

//--------------------------------------------------------------------------------------------------------------------------//

    @future 
    public static void AutoAdRequestCreate(Set<Id> QuoteIds) {

        AutoAdRequestCreate_now(QuoteIds) ;
    }
    
    public static void AutoAdRequestCreate_now(Set<Id> QuoteIds) {
        // This Method will Create Ad Requests for Each Version and Parent for Each Bundle

        /*
    Quote/Renew
| **Scenario**       | **Parent Ad Req** | **Ad Req**                      | **Notes**                        |
| ------------------ | ----------------- | ------------------------------- | -------------------------------- |
| Desoto QL          | 1 Per Bundle      | 1 Per Bundle                    |                                  |
| Distribution QL    | 1 Per Bundle      |                                 |                                  |
| Versions           |                   | 1 Per Version                   |                                  |
| Solo Mail QL       |                   | 1 Per Bundle                    | (\*typo fixed: “Bunde” → Bundle) |
| Solo Life Event QL |                   | 1 Per Quote (assign to all QLs) |                                  |


Amendment Quote

| **Scenario**                   | **Parent Ad Req**   | **Ad Req**           | **Notes / Conditions**     |
| ------------------------------ | ------------------- | -------------------- | -------------------------- |
| Decomm – Desoto QL             | Cancel              | Cancel               | 0 Qty Line                 |
| Update Rep – Desoto QL         | Update 1 Per Bundle | Update 1 Per Bundle  | 0 Qty Line, Non-0 Qty Line |
| Decomm – Distribution QL       | Cancel              |                      | 0 Qty Line                 |
| Versions                       |                     | Cancel               |                            |
| Update Rep – Distribution QL   | Update 1 Per Bundle |                      | 0 Qty Line, Non-0 Qty Line |
| Versions – Add                 |                     | New 1 Per Version    |                            |
| Versions – Update              |                     | Update 1 Per Version |                            |
| Versions – Delete              |                     | Delete Ver Case      | Flow on DV                 |
| Decomm – Solo Mail QL          |                     | Cancel               | 0 Qty Line                 |
| Upsell/Downsell – Solo Mail QL |                     | Update 1 Per Bundle  | 0 Qty Line, Non-0 Qty Line |
| Decomm – Solo Life Event QL    |                     | Cancel               | 0 Qty Line                 |
| Upsell/Downsell – Solo LE QL   |                     | Update 1 Per Quote   | 0 Qty Line, Non-0 Qty Line |


        */
        List<SBQQ__QuoteLine__c> quoteLinesUpd = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> LifeEventquoteLinesUpd = new List<SBQQ__QuoteLine__c>();
        List<SBQQ__QuoteLine__c> SoloquoteLinesUpd = new List<SBQQ__QuoteLine__c>();
        List<ZVP_Distribution_Version__c> distVerUpd = new List<ZVP_Distribution_Version__c>();
        Map<Id,Id> MapCCODeadlQl = new Map<Id,Id>();
        map<Id, string> caseReasonMap = new map<Id, string>();
        Set<Id> DecommissionCaseIds = new Set<Id>();

        List<SBQQ__Quote__c> lstQt = [select id, Name from SBQQ__Quote__c where id in :QuoteIds];
        // Read All the QL Lines, so that We Can Process Ad Req, Support Level Moving from One Case -> Future Case, Cancel Decommissions
        List<SBQQ__QuoteLine__c> quoteLinesFull = [select Id, Name, SBQQ__Number__c,  SBQQ__StartDate__c,  
                                                ZVP_Product_Display__c,SBQQ__Quote__r.SBQQ__Account__c,  SBQQ__Quote__r.SBQQ__Account__r.Name,
                                                SBQQ__Product__c, SBQQ__ProductCode__c,ZVP_Discount_Promotion__c,ZVP_Ad_Req_Material_Code__c,
                                                ZVP_Desoto_Scenario__c,SBQQ__ProductFamily__c,SBQQ__RequiredBy__c,
                                                SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,
                                                ZVP_Distribution_Type__c, ZVP_is_Desoto_Scenario_Req__c,
                                                    ZVP_Ad_Request__c, ZVP_Ad_Request__r.IsClosed, ZVP_Ad_Request__r.ZVP_Record_Type__c, ZVP_Ad_Request__r.ParentId,
                                                    ZVP_Ad_Request__r.ZVP_Earliest_Service_Date__c, ZVP_Ad_Request__r.ZVP_Support_Level_Reason__c,
                                                    SBQQ__Quantity__c, ZVP_Sales_Line_Header__c,ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c, 
                                                    SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, 
                                                    SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c,
                                                    SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c, 
                                                    SBQQ__EffectiveQuantity__c  ,ZVP_Quote_Line_Type__c,
                                                    SBQQ__Quote__r.SBQQ__Type__c,SBQQ__Quote__r.ZVP_Client_Name_on_Artwork__c,
                                                    SBQQ__Quote__r.SBQQ__Account__r.OwnerId,
                                                    SBQQ__Quote__r.SBQQ__Account__r.Owner.Email, 
                                                    SBQQ__Quote__r.SBQQ__Account__r.Owner.Phone, 
                                                    SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_Full_Name__c,
                                                    SBQQ__Quote__r.SBQQ__Account__r.Owner.IsActive,
                                                    SBQQ__Quote__r.SBQQ__Account__r.ZVP_Standard_Art_Setup__c,
                                                    SBQQ__Source__c,ZVP_Decommission_Button_Used__c,
                                                   SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c,
                                                   SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Issue_Code__c,
                                                   SBQQ__Quote__r.SBQQ__Account__r.ZVP_Override_Expiration_Date_Option__c,
                                                    ( select SBQQ__QuoteLine__c from SBQQ__OpportunityProducts__r  
                                                        where SBQQ__QuoteLine__r.SBQQ__Quote__c in :QuoteIds
                                                        and ZVP_is_Auto_Ad_Request_Allowed__c = true )
                                                From SBQQ__QuoteLine__c
                                                where SBQQ__Quote__c in :QuoteIds 
                                                order by SBQQ__StartDate__c];
        if(quoteLinesFull.size() == 0)  return;

        Datetime currentTimePlus2Days = Util.addBusinessDays(system.now(), 2);

        SBQQ.TriggerControl.disable();
        
        try {
            
        
//----------------------QLs that are Allowed to Create Auto Ad Request/ already have open ad request-----------------//        
        List<SBQQ__QuoteLine__c> quoteLines = new List<SBQQ__QuoteLine__c>();
        for(SBQQ__QuoteLine__c ql1 : quoteLinesFull){
            If ( ql1.SBQQ__ProductCode__c == 'CL-CCODEAL'){
                MapCCODeadlQl.put(ql1.SBQQ__RequiredBy__c, ql1.id);     // Parent Id-> QL ID CCO Deal
                if ( ql1.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c != null)
                    MapCCODeadlQl.put(ql1.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c, ql1.id); // Grand Parent Id -> QL Id CCO Deal 
            }
            // Collect the N Parent Ad Req Cases for Amendment Quote, so that Premimum Cases can be updated
            // Example: Decommision the 1st Bundle has Premium Ad Req Case then 2nd Bundle should get the Premium
            if(ql1.ZVP_Ad_Request__c != null ){
                quoteLines.add(ql1);        // Already had Ad Req Case
            } 
            // Any Lines that are touched w/ Quote or Amendment Process that has Auto Ad Req Create flag on
            else if(ql1.SBQQ__OpportunityProducts__r.size()>0) {
               quoteLines.add(ql1);         // Allow to Have Auto Ad Req Case
            }

            if(ql1.ZVP_Ad_Request__c !=null){
                caseReasonMap.put(ql1.ZVP_Ad_Request__c, ql1.ZVP_Ad_Request__r.ZVP_Support_Level_Reason__c); 
            }
        }

        if(quoteLines.size() == 0)  return;

//---------------------------------------get artwork initiation fee quote lines-------------------------------------//
        map<Id, Date> quoteFeeDate = new map<Id, Date>();
        List<SBQQ__QuoteLine__c> artFeeLines = new List<SBQQ__QuoteLine__c>([
                                                        SELECT Id, SBQQ__StartDate__c, SBQQ__Quote__c
                                                        FROM SBQQ__QuoteLine__c  
                                                        WHERE SBQQ__Quote__c in :QuoteIds
                                                        and SBQQ__Quantity__c > 0
                                                        and SBQQ__ProductCode__c = 'Artwork_Initiation_Fee'
                                                        ORDER BY SBQQ__Quote__c, SBQQ__StartDate__c DESC
                                            ]);
        for(SBQQ__QuoteLine__c ql : artFeeLines){
            //assumes only 1 per quote
            quoteFeeDate.put(ql.SBQQ__Quote__c, ql.SBQQ__StartDate__c);
        }
         
//---------------------------------------get Distribution by SLH/Version-------------------------------------//
        Set<Id> SLHIds =  new  Set<Id> ();
        for ( SBQQ__QuoteLine__c ql0: quoteLines){
            if ( ql0.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null)
                SLHIds.add(ql0.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
            if ( ql0.ZVP_Sales_Line_Header__c != null)
                SLHIds.add(ql0.ZVP_Sales_Line_Header__c);
        }
        
        List<ZVP_Distribution_Version__c> lstDistVer = [select Id, Name, ZVP_Sales_Line_Header__c,  
            ZVP_Short_Name__c, ZVP_Pending_Short_Name__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c,
            ZVP_Pending_Bulk_Quantity__c,
            ZVP_Ad_Request__c,  ZVP_Ad_Request__r.Status, ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c,
            ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c,
        ( select Id, Name, ZVP_JobNTA__r.Name,ZVP_JobNTA__r.ZVP_Job__c, ZVP_Mail_Date__c, ZVP_Approved_Prf_Deadline__c,
                ZVP_JobNTA__r.ZVP_Legacy_Issue__c
            from Job_NTA_Selections__r 
            where  ZVP_Pending_Delete__c = false 
            order by ZVP_Approved_Prf_Deadline__c, ZVP_Mail_Date__c  ) 
        from ZVP_Distribution_Version__c
            where ZVP_Sales_Line_Header__c IN :SLHIds ];
          //  and ZVP_Pending_Delete__c = false];       // Commented so that DVs that are 0 Job-NTAs will be Processed
        Set<Id> dvAdReqIds = CPQ_Utils.getIdSetFromList(lstDistVer, 'ZVP_Ad_Request__c');
        for ( SBQQ__QuoteLine__c ql : quoteLines) {
            if ( ql.ZVP_Ad_Request__c !=  null) {
                dvAdReqIds.add(ql.ZVP_Ad_Request__c);
            }
        }
        Map<String, List<ZVP_Distribution_Version__c>> distVerBySLH = (Map<String, List<ZVP_Distribution_Version__c>>) CPQ_Utils.getMapWithListFromSObjectListPropAny(lstDistVer, 'ZVP_Sales_Line_Header__c');

        List<Case> parentCases = new List<Case>();
        List<Case> lifeEventCases = new List<Case>();
        List<Case> AdReqCases = new List<Case>();
        map<Id,Case> updateAdReqCaseMap = new map<Id,Case>();
        List<Case> UpdateAdReqCases = new List<Case>();
        List<Case> DesotoAdReqCases = new List<Case>();
       
        Set<Id> QlParentCasesJustCreated = New Set<Id>();
        set<Id> premiumParentIds = new set<Id>();
//---------------------------------------get Ad Req Cases Already There-------------------------------------//
        //also check parent bc DV deleted for decom and need child cases to be updated
        Map<String,SObject> mapdvCase = CPQ_Utils.getMapByProp([select id, CaseNumber, ParentId,Status,
                                                                ZVP_Earliest_Service_Date__c, ZVP_Earliest_Approved_Prf_Deadline__c, 
                                                                ZVP_Support_Level__c, ZVP_Support_Level_Reason__c ,
                                                                ZVP_Expiration_Date_Option__c, ZVP_Earliest_Exp_Date__c, 
                                                                ZVP_New_Expiration_Date__c,
                                                                ZVP_Client_Name_on_Artwork__c 
                                                    from Case 
                                                    where id in :dvAdReqIds or 
                                                        ParentId in :dvAdReqIds], 'Id');

        
//-----------------------create parent child map of cases in case parent support level changes---------------//
        
        map<Id, list<Case>> parentChildCaseMap = new map<Id, list<Case>>();
        for(sObject obj : mapdvCase.values()){
            case cs = (Case)obj;
            system.debug('case number: '+ cs.CaseNumber);
            if(cs.ParentId <> null){
                list<Case> tempList = new list<Case>();
                if(parentChildCaseMap.containsKey(cs.ParentId) ){
                    tempList = parentChildCaseMap.get(cs.ParentId);
                }
                tempList.add(cs);
                parentChildCaseMap.put(cs.ParentId, tempList);
            }
        }
//-----------------------Create Parent Ad Request for Each QL Bundle---------------//

            
            // create map of AdRequest  Earliest Active Start Date - 15. Sales View Life Event Deadlines Update
            Map<Id, Date> adReqToEarliestDate = new Map<Id, Date>();
            
            // find the Earliest Actiuve Bundle Start Date for Each Adreq Case from Quote Lines
            // If All Decommisioned this Map could be null (No Value)
            for (SBQQ__QuoteLine__c ql : quoteLines) {
                if (ql.ZVP_Ad_Request__c != null && ql.SBQQ__Quantity__c > 0) {
                    Date startDate = ql.SBQQ__StartDate__c;
                    if (!adReqToEarliestDate.containsKey(ql.ZVP_Ad_Request__c) || 
                        startDate < adReqToEarliestDate.get(ql.ZVP_Ad_Request__c)) {
                            adReqToEarliestDate.put(ql.ZVP_Ad_Request__c, startDate);
                        }
                }
            }
    
        for ( SBQQ__QuoteLine__c ql : quoteLines) {
            if (ql.ZVP_Ad_Request__c != null ) {   // Already Have Ad Req , so Update If Req
                  
                    Case cs = (Case) mapdvCase.get(ql.ZVP_Ad_Request__c);
                    if (cs != null) {
                       
                        //cs.ZVP_Earliest_Service_Date__c = ql.SBQQ__StartDate__c;// this not updating earliest date in amend quote
                        Boolean isLifeEvent = ql.SBQQ__Quantity__c != 0 && ql.SBQQ__ProductCode__c != null && ql.SBQQ__ProductCode__c.endsWith('_Life_Event');
                        //Only skip when Case.Status == 'Completed' and it's Life Event
                        /*if (cs.Status != null && cs.Status.trim().equalsIgnoreCase('Completed') && isLifeEvent) {
                            System.debug('Skipping update for Life Event completed case: ' + cs.Id);
                            continue;
                        }*/

                        // For Life Event Update the Case Earliest Service Date from Quote Active Bundle Earliest Service Date
                        if (!(cs.Status != null && cs.Status.trim().equalsIgnoreCase('Completed'))) {
                            if ( isLifeEvent &&  adReqToEarliestDate != null ){ // Active Bundle Found for Life Event 
                                Date earliestStartDate = adReqToEarliestDate.get(ql.ZVP_Ad_Request__c);
                                if (earliestStartDate != null)  {
                                    cs.ZVP_Earliest_Service_Date__c = earliestStartDate;
                                }
                            }   // LE
                        
                       }    // if (!(cs.Status != null && cs.Status.trim().equalsIgnoreCase('Completed') && isLifeEvent))
                     

                        //update solo deadline
                        if(ql.SBQQ__ProductFamily__c == 'Solo'){
                             Integer daysToSubtract = 8; // 336:15. Sales View Life Event Deadlines Update
                            // if ProductCode ends with '_Life_Event'
                            if (isLifeEvent) {
                                daysToSubtract = 16;
                            }


                            cs.ZVP_Earliest_Approved_Prf_Deadline__c = Util.addBusinessDays(
                                                        Datetime.newInstance(cs.ZVP_Earliest_Service_Date__c.Year(), 
                                                        cs.ZVP_Earliest_Service_Date__c.Month(), 
                                                        cs.ZVP_Earliest_Service_Date__c.Day(), 14, 0, 0)  ,-daysToSubtract);    // Subtract 8 or 16 Business Days
                        }// Solo St Date Change
                        cs.ZVP_Validation_Bypass_DateTime__c = system.Now(); // So It can skip Validations
                        updateAdReqCaseMap.put(cs.Id, cs);
                    }       // Ad Req Found

               

                //update support level flags
               
                system.debug('quoteFeeDate.containsKey(ql.SBQQ__Quote__c): ' + quoteFeeDate.containsKey(ql.SBQQ__Quote__c));
                system.debug('ql.SBQQ__ProductFamily__c: ' + ql.SBQQ__ProductFamily__c);
                
                if(quoteFeeDate.containsKey(ql.SBQQ__Quote__c) && (ql.SBQQ__ProductFamily__c == 'Valpak Print' || ql.SBQQ__ProductFamily__c == 'Clipper Print')){

                    cs = (Case) mapdvCase.get(ql.ZVP_Ad_Request__c);

                    if ( updateAdReqCaseMap.get(ql.ZVP_Ad_Request__c) != null ) // Use the Previous Case Updated Record if Found
                        cs = updateAdReqCaseMap.get(ql.ZVP_Ad_Request__c);

					system.debug('cs id: ' + cs.Id);
                    system.debug('cs ZVP_Support_Level__c: ' + cs.ZVP_Support_Level__c);
                    system.debug('quoteFeeDate.get(ql.SBQQ__Quote__c): ' + quoteFeeDate.get(ql.SBQQ__Quote__c));
                    


                    //newly premium due to amendment on art fee, Art Fee Date is Same as QT Start Date and Account->Standard Setup is OFF 
                    if (cs != null && cs.ZVP_Support_Level__c == 'Standard' && 
                        ql.SBQQ__StartDate__c == quoteFeeDate.get(ql.SBQQ__Quote__c) && 
                        ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Standard_Art_Setup__c == false  ) {
                        system.debug('newly premium due to amendment on art fee');
                        cs.ZVP_Support_Level__c = 'Premium';
                        cs.ZVP_Support_Level_Reason__c = 'New Client';
                        updateAdReqCaseMap.put(cs.Id, cs);
                        premiumParentIds.add(cs.Id);
                        caseReasonMap.put(cs.Id, 'New Client');
                        if(parentChildCaseMap.containsKey(cs.Id)){
                            for(case child : parentChildCaseMap.get(cs.Id)){
                                if(child.ZVP_Support_Level__c == 'Standard'){ 
                                    child.ZVP_Support_Level__c = 'Premium';
                                    child.ZVP_Support_Level_Reason__c = 'New Client';
                                    updateAdReqCaseMap.put(child.Id, child);
                                }
                            }
                        }
                    }
                    //newly standard due to amendment on art fee, Art Fee Date Not Same as QT Start Date or Account->Standard Setup is ON 
                    else if (cs != null && cs.ZVP_Support_Level__c == 'Premium' && 
                         ( ql.SBQQ__StartDate__c != quoteFeeDate.get(ql.SBQQ__Quote__c) || ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Standard_Art_Setup__c == true ) ) {
                        system.debug('newly standard due to amendment on art fee');
                        cs.ZVP_Support_Level__c = 'Standard';
                        cs.ZVP_Support_Level_Reason__c = null;
                        updateAdReqCaseMap.put(cs.Id, cs);
                        caseReasonMap.put(cs.Id, null);
                        if(parentChildCaseMap.containsKey(cs.Id)){
                            for(case child : parentChildCaseMap.get(cs.Id)){
                                if(child.ZVP_Support_Level__c == 'Premium'){ 
                                    child.ZVP_Support_Level__c = 'Standard';
                                    child.ZVP_Support_Level_Reason__c = null;
                                    updateAdReqCaseMap.put(child.Id, child);
                                }
                            }
                        }
                    }
                    //else if premium and no change - still need to add to premium parent ids so children can be updated
                    else if(cs != null && cs.ZVP_Support_Level__c == 'Premium'){
                        premiumParentIds.add(cs.Id);
                    }
                } 

                continue;   // Ad Req Already There so no New Ad Req 
            }   // Ad Req Already Exists
//------------------------Create a New Parent Ad Req Case ---------------------------------//
            Case pc = new Case();
            if ( ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.IsActive )    // Assign Active Account Owner
                pc.Ownerid = ql.SBQQ__Quote__r.SBQQ__Account__r.OwnerId;
            pc.ZVP_Requestor_User__c = ql.SBQQ__Quote__r.SBQQ__Account__r.OwnerId ;
            pc.ZVP_Requestor_Email__c = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.Email; 
            pc.ZVP_Requestor_Phone__c = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.Phone; 
            pc.ZVP_Requestor_Name__c = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_Full_Name__c;               
            pc.subject = ql.ZVP_Ad_Req_Material_Code__c + ' ' + ql.ZVP_Discount_Promotion__c;
            pc.Type = 'Artwork - Ad Request';
            pc.AccountId = ql.SBQQ__Quote__r.SBQQ__Account__c;
            pc.ZVP_Earliest_Service_Date__c = ql.SBQQ__StartDate__c;
            pc.ZVP_Quote__c = ql.SBQQ__Quote__c;
            pc.ZVP_Material_Codes__c = ql.ZVP_Ad_Req_Material_Code__c;
            pc.ZVP_Quote_Line__c = ql.id;
            pc.ZVP_CCO_Quote_Line__c = MapCCODeadlQl.get((ql.SBQQ__RequiredBy__c == null) ? ql.id : ql.SBQQ__RequiredBy__c );
            
                
            // Find the Quote is Accepted with in 2 Business Days of Earliest Order Deadline, if So Don't Assign to Premium
            Boolean isQuoteAcceptedwithin2BusDays = false;
            if ( ( ql.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c != null && ql.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c <= currentTimePlus2Days )  || 
               (ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c != null &&
                 ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c <= currentTimePlus2Days) ) {
                isQuoteAcceptedwithin2BusDays = true;
                system.debug('isQuoteAcceptedwithin2BusDays True ' + ql.Name);
               }
            //set premium support for art fee
            if(quoteFeeDate.containsKey(ql.SBQQ__Quote__c)  && (ql.SBQQ__ProductFamily__c == 'Valpak Print' || ql.SBQQ__ProductFamily__c == 'Clipper Print')){
                system.debug('ql start date: ' + ql.SBQQ__StartDate__c + ' quoteFeeDate: ' + quoteFeeDate.get(ql.SBQQ__Quote__c) );
                if(ql.SBQQ__StartDate__c == quoteFeeDate.get(ql.SBQQ__Quote__c)){
                    if(ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Standard_Art_Setup__c == true){
                        system.debug('ql parent case date match but standard setup true:' + ql.Id);
                        pc.ZVP_Support_Level__c = 'Standard';
                        pc.ZVP_Support_Level_Reason__c = 'Client Standard Art Setup';
                    } else if(isQuoteAcceptedwithin2BusDays == true){
                        system.debug('ql parent case date match but deadline too close:' + ql.Id);
                        pc.ZVP_Support_Level__c = 'Standard';
                        pc.ZVP_Support_Level_Reason__c = 'Deadline Too Close';
                    } else {
                        system.debug('ql parent case date match:' + ql.Id);
                        pc.ZVP_Support_Level__c = 'Premium';
                        pc.ZVP_Support_Level_Reason__c = 'New Client';
                    }
                }
            } //end set premium support for art fee

            if ( ql.SBQQ__ProductFamily__c == 'Solo' ){
                Integer daysToSubtract = 8; // default

                pc.RecordTypeId = Util.getRecordType('ZVP_AD_Request_Record_Type');
                pc.Status = 'Pending Rep Action';
                // if ProductCode ends with '_Life_Event' - 336:15. Sales View Life Event Deadlines Update
                            if (ql.SBQQ__ProductCode__c  != null && ql.SBQQ__ProductCode__c.endsWith('_Life_Event')) {
                                daysToSubtract = 16;
                            }

                pc.ZVP_Earliest_Approved_Prf_Deadline__c = Util.addBusinessDays(
                                                        Datetime.newInstance(ql.SBQQ__StartDate__c.Year(), 
                                                        ql.SBQQ__StartDate__c.Month(), 
                                                        ql.SBQQ__StartDate__c.Day(), 14, 0, 0)  ,-daysToSubtract);    // Subtract 8 or 16 Business Days
                pc.ZVP_Requestor_User__c = ql.SBQQ__Quote__r.SBQQ__Account__r.OwnerId ;
                pc.ZVP_Requestor_Email__c = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.Email; 
                pc.ZVP_Requestor_Phone__c = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.Phone; 
                pc.ZVP_Requestor_Name__c = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_Full_Name__c; 
               

                if ( ql.SBQQ__ProductCode__c.contains('_Life_Event') ){
                    LifeEventquoteLinesUpd.add(ql);
                    if ( lifeEventCases.size() == 0)    // Only One Case per Quote
                        lifeEventCases.add(pc);
                }
                else {
                    parentCases.add(pc);
                    quoteLinesUpd.add(ql);
                }
                
            }
            else {
                pc.RecordTypeId = Util.getRecordType('ZVP_AD_Request_Parent');
                parentCases.add(pc);
                quoteLinesUpd.add(ql);
            }

                      
            
            QlParentCasesJustCreated.add(ql.id);
            
        }   // QL Bundles

        Integer index = -1;
        // Create Parent Cases and Assign Ad Requests to QL Bundles
       
        if ( parentCases.size() > 0){
            system.debug('parentCases Create:' + parentCases);
            insert parentCases; 
            
            
            for ( SBQQ__QuoteLine__c qlb: quoteLinesUpd){
                index++;
                qlb.ZVP_Ad_Request__c = parentCases[index].id;
                if(parentCases[index].ZVP_Support_Level__c == 'Premium'){
                    premiumParentIds.add(parentCases[index].id);
                }
                //qlb.ZVP_Ad_Request_Case_Num_Entry__c = parentCases[index].CaseNumber;
                
                //map of parent case id to parent case support level reason 
                caseReasonMap.put(parentCases[index].id, parentCases[index].ZVP_Support_Level_Reason__c);


            }
            update quoteLinesUpd;   // Update QLs
        }   // Parent Cases

        // Insert that One Life Event Case
        if ( lifeEventCases.size() > 0){
            system.debug('lifeEventCases Create:' + lifeEventCases);
            insert lifeEventCases;

            // 1st Life Event Case to All Life Event Lines
            for ( SBQQ__QuoteLine__c leql: LifeEventquoteLinesUpd){
                leql.ZVP_Ad_Request__c = lifeEventCases[0].id;
                //leql.ZVP_Ad_Request_Case_Num_Entry__c = lifeEventCases[index].CaseNumber;
            }
            update LifeEventquoteLinesUpd;  // Update LE QLs 
        }   // LE Cases
//---------------Create a Ad Request Case for Each Version within QL/SLH, one for Each Desoto--------------//
        
        for ( SBQQ__QuoteLine__c ql2 : quoteLines) {
           
            if (ql2.SBQQ__Quantity__c == 0 ) continue;   // Skip the QL that are Decomissioned, no Update/Create

            if ( ql2.ZVP_is_Desoto_Scenario_Req__c  ){   // Create 1 Ad Req for Desoto/Solo
               
                if ( QlParentCasesJustCreated.contains(ql2.id) == true) {
                Case c = new Case();
                c = fill_CaseFields(c, ql2, null, MapCCODeadlQl, caseReasonMap , premiumParentIds);
                
                c.Status = 'Pending Rep Action';
                DesotoAdReqCases.add(c);
                continue;
                }
                // Update Desoto Ad Req Case
                if(parentChildCaseMap.containsKey(ql2.ZVP_Ad_Request__c)){
                    for(case child : parentChildCaseMap.get(ql2.ZVP_Ad_Request__c)){
                        Case csupd = (Case) mapdvCase.get( child.id);  
                        if ( updateAdReqCaseMap.get(child.Id) != null)  // Use the Ad Req From Memory if Found
                            csupd = updateAdReqCaseMap.get(child.Id);
                         csupd = fill_CaseFields(csupd, ql2, null, MapCCODeadlQl, caseReasonMap , premiumParentIds);
                         csupd.ZVP_Validation_Bypass_DateTime__c = system.Now(); // So It can skip Validations 
                        updateAdReqCaseMap.put(csupd.Id, csupd);
                    }
                }
                
            }

            // Create Ad Req for Each Dist That did not have Ad-Req Cases
            List<ZVP_Distribution_Version__c> lstDvs = distVerBySLH.get(ql2.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
            if ( lstDvs == null )
                lstDvs = distVerBySLH.get(ql2.ZVP_Sales_Line_Header__c);

            if ( lstDvs == null) continue;

                for (ZVP_Distribution_Version__c dv: lstDvs ){
                    // If DV already have Ad Req Case and Earliest Service Date is Diffirent then Update Case 
                    if ( dv.ZVP_Ad_Request__c != null){
                        Case csupd = (Case) mapdvCase.get( dv.ZVP_Ad_Request__c);           

                        if ( updateAdReqCaseMap.get(dv.ZVP_Ad_Request__c) != null)  // Use the Ad Req From Memory if Found
                            csupd = updateAdReqCaseMap.get(dv.ZVP_Ad_Request__c);

                        csupd = fill_CaseFields(csupd, ql2, dv, MapCCODeadlQl, caseReasonMap , premiumParentIds);
                        
                        if ( dv.Job_NTA_Selections__r.size() == 0){
                            csupd.status = 'Canceled';
                        }
                        else if (csupd.status == 'Canceled') { // NTAs Found for Canceled Case
                            csupd.status = 'Pending Rep Action';    // Bring the Case Back
                        }
                        
                        // Update All the Time when Quote Amended with Changes 
                            csupd.ZVP_Validation_Bypass_DateTime__c = system.Now(); // So It can skip Validations 
                            updateAdReqCaseMap.put(csupd.Id, csupd);

                        continue;       // Already Ad Req for DV skip
                    }   // DV Ad Req Case
                    // New Ad Request Case for Dist Version w/ Non-Del Jb NTAs or Bulk
                    if ( dv.Job_NTA_Selections__r.size() > 0 || dv.ZVP_Pending_Bulk_Quantity__c > 0){
                        Case c = new Case();
                        c = fill_CaseFields(c, ql2, dv, MapCCODeadlQl, caseReasonMap , premiumParentIds);
                        
                        c.Status = 'Pending Rep Action';
                        AdReqCases.add(c);
                        distVerUpd.add(dv);
                    }   // Ver->Job NTAs Exists

                }   // dv
            
            }   // QL

            if ( DesotoAdReqCases.size() > 0){  // Desoto Child Records already have Parent Link
                insert DesotoAdReqCases;
            }
            

            if ( updateAdReqCaseMap.size() > 0){    // Update Ad Req Child Records already have Parent Link
                UpdateAdReqCases = updateAdReqCaseMap.values();
                update UpdateAdReqCases;
            }    
                
            if ( AdReqCases.size() > 0){    // New Ad Req Child Records already have Parent Link
                insert AdReqCases;
                index = -1;
                for (ZVP_Distribution_Version__c dvu : distVerUpd){
                    index++;
                    dvu.ZVP_Ad_Request__c = AdReqCases[index].id;   // Assign AdReq to Dist Ver
                }
                update distVerUpd;      // Update Dist Ver Link to Ad Req Case
            }
//-------------------------Decommision Bundles-------------------------------//
 
            // Find Amendment -> Decommission Bundles Ad Req Cases and Cancel , Exlcude Update->Repalced bundles
            for ( SBQQ__QuoteLine__c ql3 : quoteLines) {
                if ( ql3.SBQQ__Quote__r.SBQQ__Type__c == 'Amendment' && ql3.SBQQ__Quantity__c == 0 && ql3.ZVP_Ad_Request__c != null) {
                    Boolean updateReplace = false;
                    for ( SBQQ__QuoteLine__c qlRep : quoteLines) {
                        if ( qlrep.SBQQ__Source__c == ql3.Id ) updateReplace = true;
                    }
                    if ( updateReplace == false){
                        DecommissionCaseIds.add(ql3.ZVP_Ad_Request__c);
                    }
                        
                }   // Amendment Ad Req w/ 0 Qty
            }   // QL
            if ( DecommissionCaseIds.size() > 0){
                List<Case> DecommissionCases = [select id, Status, ZVP_Validation_Bypass_DateTime__c
                                                    from Case where id in :DecommissionCaseIds 
                                                        or ParentId in :DecommissionCaseIds];
                 for(Case cs: DecommissionCases){
                    cs.Status = 'Canceled';
                    cs.ZVP_Validation_Bypass_DateTime__c = System.now();
                 }
                 if ( DecommissionCases.size() > 0) update DecommissionCases;   // Now Cancel Ad Req Cases Both Parent + Children 
            }

        } catch (Exception e) {
            Util.sendMail('salesforcecrm@valpak.com', 'Auto Ad Request Fail: ' + lstQt[0].Name, e.getMessage() );
        }
    }       // Auto Ad Req Create
          
//--------------------------------------------------------------------------------------------------------------------------//

    public static Case fill_CaseFields(Case c, SBQQ__QuoteLine__c ql, ZVP_Distribution_Version__c dv, 
                                    Map<Id,Id> MapCCODeadlQl, map<Id, string> caseReasonMap, set<Id> premiumParentIds ){

        if ( ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.IsActive )    // Assign Active Account Owner
            c.ownerid = ql.SBQQ__Quote__r.SBQQ__Account__r.OwnerId;
        c.ZVP_Requestor_User__c = ql.SBQQ__Quote__r.SBQQ__Account__r.OwnerId ;
        c.ZVP_Requestor_Email__c = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.Email; 
        c.ZVP_Requestor_Phone__c = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.Phone; 
        c.ZVP_Requestor_Name__c = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_Full_Name__c;  
        if ( c.ZVP_Client_Name_on_Artwork__c == null ){     // First time on Case Fill from Quote 
            c.ZVP_Client_Name_on_Artwork__c = ql.SBQQ__Quote__r.ZVP_Client_Name_on_Artwork__c;
        }
        
        
        c.Type = 'Artwork - Ad Request';
        c.AccountId = ql.SBQQ__Quote__r.SBQQ__Account__c;
        c.ZVP_Earliest_Service_Date__c = ql.SBQQ__StartDate__c;
        
        c.ZVP_Quote__c = ql.SBQQ__Quote__c;
        c.RecordTypeId = Util.getRecordType('ZVP_AD_Request_Record_Type');
        c.ZVP_Material_Codes__c = ql.ZVP_Ad_Req_Material_Code__c;
        c.ZVP_Quote_Line__c = ql.Id;
        c.ZVP_CCO_Quote_Line__c = MapCCODeadlQl.get((ql.SBQQ__RequiredBy__c == null) ? ql.id : ql.SBQQ__RequiredBy__c );
        
        
        if ( ql.ZVP_Desoto_Scenario__c != null ){
            c.subject = ql.ZVP_Ad_Req_Material_Code__c + ' ' + ql.ZVP_Discount_Promotion__c;
            c.ZVP_Earliest_Service_Date__c = ql.SBQQ__StartDate__c;
            //added on 2/3 - CP
            c.ZVP_Earliest_Approved_Prf_Deadline__c = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c;
            c.Description = 'Desoto#:' + ql.ZVP_Desoto_Scenario__c.format();
            c.ZVP_Issue_Code__c = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Issue_Code__c;
        }
        if ( dv != null ){
            if ( dv.ZVP_Short_Name__c != null )
                c.subject = dv.ZVP_Short_Name__c + ' ' + ql.ZVP_Ad_Req_Material_Code__c + ' ' +  ql.ZVP_Discount_Promotion__c;
            else if ( dv.ZVP_Pending_Short_Name__c != null )
                c.subject = dv.ZVP_Pending_Short_Name__c + ' ' + ql.ZVP_Ad_Req_Material_Code__c + ' ' +  ql.ZVP_Discount_Promotion__c;
            else 
                c.subject = ql.ZVP_Ad_Req_Material_Code__c + ' ' + ql.ZVP_Discount_Promotion__c;

            c.ZVP_Earliest_Approved_Prf_Deadline__c = dv.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c;
            if ( dv.Job_NTA_Selections__r.size() > 0){
                c.ZVP_Earliest_Service_Date__c = dv.Job_NTA_Selections__r[0].ZVP_Mail_Date__c;
                if (  ql.SBQQ__ProductCode__c.contains('CL-')) {   // For Clipper Earliest Deadline by Version
                        c.ZVP_Earliest_Approved_Prf_Deadline__c = dv.Job_NTA_Selections__r[0].ZVP_Approved_Prf_Deadline__c;
                    }
                
                c.ZVP_JobID__c = dv.Job_NTA_Selections__r[0].ZVP_JobNTA__r.ZVP_Job__c;
                c.ZVP_Issue_Code__c = dv.Job_NTA_Selections__r[0].ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
            }
        }   // dv
        c.ParentId = ql.ZVP_Ad_Request__c;
        if(premiumParentIds.contains(ql.ZVP_Ad_Request__c)){ 
            c.ZVP_Support_Level__c = 'Premium';
            c.ZVP_Support_Level_Reason__c = 'New Client';
        } else if(caseReasonMap.containsKey(ql.ZVP_Ad_Request__c)){
            c.ZVP_Support_Level__c = 'Standard'; 
            c.ZVP_Support_Level_Reason__c = caseReasonMap.get(ql.ZVP_Ad_Request__c);
        } else{
            c.ZVP_Support_Level__c = 'Standard';
        }
        // Assign Default Exp Date from SLH, if Blank use 8 weeks Default , skip Already Set w/Custom Date
        if ( c.ZVP_Expiration_Date_Option__c != 'Custom Date' ){
            switch on ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Override_Expiration_Date_Option__c {
                when '30 days after ESD' {
                     c.ZVP_Earliest_Exp_Date__c = c.ZVP_Earliest_Service_Date__c.addDays(30);
                }
                when '45 days after ESD' {
                     c.ZVP_Earliest_Exp_Date__c = c.ZVP_Earliest_Service_Date__c.addDays(45);
                }
                when '60 days after ESD' {
                     c.ZVP_Earliest_Exp_Date__c = c.ZVP_Earliest_Service_Date__c.addDays(60);
                }
                when 'End of Next Month after ESD' {
                    c.ZVP_Earliest_Exp_Date__c = Util.getEndOfNextMonth(c.ZVP_Earliest_Service_Date__c);
                }
                when else {
                    if ( ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c != null){
                        c.ZVP_Earliest_Exp_Date__c = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c;
                    }
                    else{         
                        c.ZVP_Earliest_Exp_Date__c = c.ZVP_Earliest_Service_Date__c.addDays(56);  // Default Exp Date is 8 Weeks after Earliest Service Date
                    }
                }
            }
            
            c.ZVP_New_Expiration_Date__c = c.ZVP_Earliest_Exp_Date__c;
        }
        
        c.ZVP_Validation_Bypass_DateTime__c = System.now();   // By Pass any Validations 

        return c;
    }
//-------------------------------------------------------------------------------//
    public static void defaultandCleanCNOA( List<SBQQ__Quote__c> newList){
        // Collect Account Ids (Quotes use SBQQ__Account__c)
        Set<Id> accountIds = new Set<Id>();
        for (SBQQ__Quote__c q : newList) {
            if (q.SBQQ__Account__c != null && q.ZVP_Client_Name_on_Artwork__c == null) {   // Only Collect Account Name if CNOA is Blank, so we can default and clean it
                accountIds.add(q.SBQQ__Account__c);
            }
        }

        // Query Accounts once
        Map<Id, Account> acctMap = new Map<Id, Account>();
        if (!accountIds.isEmpty()) {
            acctMap = new Map<Id, Account>([
                SELECT Id, Name
                FROM Account
                WHERE Id IN :accountIds
            ]);
        }

        for (SBQQ__Quote__c q : newList) {
            if ( q.SBQQ__Status__c != 'Draft' ) continue;   // Only Default/Clean CNOA for Draft Quote, once Quote is Submitted, CNOA should not be changed
            // Choose source text
            String source = q.ZVP_Client_Name_on_Artwork__c;

            if ( util.isBlank(source)  && q.SBQQ__Account__c != null) {
                Account a = acctMap.get(q.SBQQ__Account__c);
                if (a != null) {
                    source = a.Name;
                }
            }

            // If still blank, nothing to do
            if (util.isBlank(source)) {
                continue;
            }

            // Clean text
           // 1) Remove everything except letters, numbers, space
        source = source.replaceAll('[^A-Za-z0-9 ]', '');

        // 2) Collapse multiple spaces to single
        String cleaned = source.replaceAll(' +', ' ');

        // 3) Trim
        cleaned = cleaned.trim();

        // 4) LEFT 25
        if (cleaned.length() > 25) {
            cleaned = cleaned.substring(0, 25);
        }

            // Assign back
            q.ZVP_Client_Name_on_Artwork__c = cleaned;
        }   // End Loop
    }   // CNOA Default and Clean




//-------------------------End of Code-------------------------------//    

}