public without sharing class bkgjob_Batch_OPSAmountPaid implements Database.batchable<SObject> {
    public datetime last_success_Datetime;
    public Datetime  current_datetime;
    public String query;

public bkgjob_Batch_OPSAmountPaid() {

    current_datetime = datetime.now(); // Keep Cuurent Time

    List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
        from ZVP_Background_Job__c
    where ZVP_Apex_Class_Name__c  = 'bkgjob_Batch_OPSAmountPaid'];
    if ( bkgjobs.size() > 0) {
        last_success_Datetime = bkgjobs[0].ZVP_Last_Run_Data_Processed__c;
    } else{
        last_success_Datetime = datetime.now().addDays(-1); //test class
    }
    query = 'SELECT Id, (SELECT Id, blng__OrderProduct__r.Order.ZVP_Contract__c FROM blng__InvoiceInvoiceLines__r) ' +
            'FROM blng__Invoice__c  ' +
            'WHERE blng__InvoiceStatus__c IN (\'Posted\', \'Rebilled\') ' + 
            'AND LastModifiedDate  >= :last_success_Datetime ' ;
            
}

public Database.QueryLocator start(Database.BatchableContext BC) {
    system.debug('Query' + query);
    return Database.getQueryLocator(query);
}

public void execute(Database.BatchableContext BC, List<blng__Invoice__c> lstInv ) {

    //get list of contracts affected
    set<Id> contractIds = new set<Id>();
    for(blng__Invoice__c inv : lstInv){
        for(blng__InvoiceLine__c childLine : inv.blng__InvoiceInvoiceLines__r){
            contractIds.add(childLine.blng__OrderProduct__r.Order.ZVP_Contract__c);
        }
    }

    //requery all related invoice lines
    list<blng__InvoiceLine__c> lstInvLines = new list<blng__InvoiceLine__c>([SELECT Id, blng__InvoiceLineStatus__c,  blng__Invoice__r.Name, 
                                                                            blng__OrderProduct__c, blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c,  
                                                                            blng__OrderProduct__r.Order.ZVP_Contract__c, blng__StartDate__c, blng__TotalAmount__c, 
                                                                            blng__Debits__c, blng__Payments__c,  blng__Credits__c,  blng__NegativeLineConversion__c,  
                                                                            blng__Balance__c, ZVP_Contract_Impact_Amount__c
                                                                            FROM blng__InvoiceLine__c 
                                                                            WHERE blng__OrderProduct__r.Order.ZVP_Contract__c IN :contractIds
                                                                            AND blng__Invoice__r.blng__InvoiceStatus__c IN ('Posted', 'Rebilled') ]);


    //sum impact amount by origin order products AND by contract
    map<Id, Decimal> originOpImpactMap = new map<Id, Decimal>();
    map<Id, Decimal> contractImpactMap = new map<Id, Decimal>();
    For(blng__InvoiceLine__c invLine : lstInvLines){
        Id originOp;
        if(invLine.blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c <> null){
            originOp = invLine.blng__OrderProduct__r.SBQQ__RevisedOrderProduct__c;
        } else{
            originOp = invLine.blng__OrderProduct__c;
        }
        //system.debug('origin Op: ' + originOp);

        //add to OPS map
        Decimal opImpAmount = invLine.ZVP_Contract_Impact_Amount__c;
        if(originOpImpactMap.containsKey(originOp)){
            opImpAmount = opImpAmount + originOpImpactMap.get(originOp);
        }
        system.debug(originOp + ' opImpAmount: ' + opImpAmount);
        originOpImpactMap.put(originOp, opImpAmount);

        //add to Contract map
        Decimal conImpAmount = invLine.ZVP_Contract_Impact_Amount__c;
        if(contractImpactMap.containsKey(invLine.blng__OrderProduct__r.Order.ZVP_Contract__c)){
            conImpAmount = conImpAmount + contractImpactMap.get(invLine.blng__OrderProduct__r.Order.ZVP_Contract__c);
        }
        contractImpactMap.put(invLine.blng__OrderProduct__r.Order.ZVP_Contract__c, conImpAmount);
    }

    //query OPS
    list<ZVP_Order_Product_Summary__c> lstOps = new list<ZVP_Order_Product_Summary__c>([SELECT Id, ZVP_Start_Date__c, ZVP_Origin_Order_Product__c, ZVP_Total_Amount_Paid__c, ZVP_Account__r.ZVP_Franchise__r.ZVP_Billing_Start_Date__c
                                                                                        FROM ZVP_Order_Product_Summary__c 
                                                                                        WHERE ZVP_Origin_Order_Product__c IN :originOpImpactMap.keySet()
                                                                                        ]);

    //query contracts
    list<Contract> lstContract = new list<Contract>([SELECT Id, ZVP_Contract_Amount__c, ZVP_Contract_Balance__c, StartDate, Account.ZVP_Franchise__r.ZVP_Billing_Start_Date__c
                                                    FROM Contract 
                                                    WHERE Id IN :contractIds
                                                    ]);

    //check if OPS ABS paid amount different than calculated
    list<ZVP_Order_Product_Summary__c> updateOps = new list<ZVP_Order_Product_Summary__c>();
    for(ZVP_Order_Product_Summary__c ops : lstOps){
        system.debug('ops: ' + ops.Id);
        Decimal currAmountPaid;
        Decimal calcAmountPaid;

        //IF OP START DATE BEFORE FRANCHISE CONVERSION + 1 MONTH THEN SKIP (COULD BE PARTIALLY INVOICED IN VPO)
        if(ops.ZVP_Account__r.ZVP_Franchise__r.ZVP_Billing_Start_Date__c == null) continue; //sandboxes missing data
        else if(ops.ZVP_Start_Date__c < ops.ZVP_Account__r.ZVP_Franchise__r.ZVP_Billing_Start_Date__c.addMonths(1)) continue;

        if(ops.ZVP_Total_Amount_Paid__c != null){
            currAmountPaid = ops.ZVP_Total_Amount_Paid__c;
        } else {
            currAmountPaid = 0;
        }
        system.debug('ops currAmountPaid: ' + currAmountPaid);

        if(originOpImpactMap.containsKey(ops.ZVP_Origin_Order_Product__c)){ 
            calcAmountPaid = -1 * originOpImpactMap.get(ops.ZVP_Origin_Order_Product__c); //curr impact amount which means payments are negative. OPS needs as positive amount paid
        } else{
            calcAmountPaid = 0;
        }
        system.debug('ops calcAmountPaid: ' + calcAmountPaid);

        //if yes, add to list for update with -1*calculated
        if(math.abs(currAmountPaid) != math.abs(calcAmountPaid)){
            system.debug(ops.Id + ' update Ops amount paid');
            ops.ZVP_Total_Amount_Paid__c = calcAmountPaid;
            updateOps.add(ops);
        }
    }

    
    //check if contract balance differs from calculated balance (total + impact amount)
    list<Contract> updateContract = new list<Contract>();
    for(Contract con : lstContract){
        system.debug('contract ' + con.Id);
        Decimal currBalance;
        Decimal calcBalance;

        //IF CONTRACT START DATE BEFORE FRANCHISE CONVERSION + 1 MONTH THEN SKIP (COULD BE PARTIALLY INVOICED IN VPO)
        if(con.Account.ZVP_Franchise__r.ZVP_Billing_Start_Date__c == null) continue;  //sandboxes missing data
        else if(con.StartDate < con.Account.ZVP_Franchise__r.ZVP_Billing_Start_Date__c.addMonths(1)) continue; 
        else if(con.ZVP_Contract_Amount__c == null) continue;  //unable to calculate balance

        if(con.ZVP_Contract_Balance__c != null){
            currBalance = con.ZVP_Contract_Balance__c;
        } else {
            currBalance = con.ZVP_Contract_Amount__c;
        }
        system.debug('contract currBalance: ' + currBalance);

        if(contractImpactMap.containsKey(con.Id)){ 
            calcBalance = con.ZVP_Contract_Amount__c + contractImpactMap.get(con.Id); //curr impact amount which means payments are negative so add
        } else{
            calcBalance = con.ZVP_Contract_Amount__c;
        }
        system.debug('contract calcBalance: ' + calcBalance);

         //if yes, add to list for contract update
        if(currBalance != calcBalance){
            system.debug(con.Id + ' update contract balance');
            con.ZVP_Contract_Balance__c = calcBalance;
            updateContract.add(con);
        }
    }

    //update OPS
    if(updateOps.size()>0) update updateOps;

    //update contracts
    if(updateContract.size()>0) update updateContract;
   
}    
                    
public void finish(Database.BatchableContext BC) {
     // Set the Last Run Datetime back to Scheduler to Keep track Processed Date Time
     List<ZVP_Background_Job__c> bkgjobs = [select Id, Name, ZVP_Last_Run_Data_Processed__c
            from ZVP_Background_Job__c
            where ZVP_Apex_Class_Name__c  = 'bkgjob_Batch_OPSAmountPaid'];
        for ( ZVP_Background_Job__c bkg : bkgjobs){
            bkg.ZVP_Last_Run_Data_Processed__c = current_datetime;
            }
        update bkgjobs;

    System.debug('Finish process Started');
}

}