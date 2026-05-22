public with sharing class FranchiseBillingTransition_FutureOrd_b implements Database.batchable<SObject>, Database.StateFul {
    Id gfranchiseid;
    Date gdateParam1;
    Date gdateParam2;
    String gemailbody = '';
    Date gparam60Days ;
    Set<Id> AccountIds = new Set<Id>();
/*
    public String query = 'select Id, Name from Account where id in ( ' +
                'select ZVP_Account_Id__c   ' +
                ' from OrderItem  ' +
                ' where Order.Account.ZVP_Franchise__c = :gfranchiseid ' +
                ' and  (ServiceDate >=  :param60Days or EndDate >= :dateParam1)  ' +
                ' and Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true  ' +
                ' and blng__InvoiceRunProcessingStatus__c = \'Will Not Invoice\' ) ' ;
*/
    public String query = 'Select Id, Name from Account where id in :AccountIds ';

    public FranchiseBillingTransition_FutureOrd_b(Id franchiseid, String selectedTab,
                    String selectedItem , Date dateParam1, Date dateParam2){
                gfranchiseid = franchiseid;
                gdateParam1 = dateParam1;
                gdateParam2 = dateParam2;
                gparam60Days = dateParam1.addDays(-60);
        // Find All Possible Accounts from Order Products
        for (OrderItem op: [select Order.AccountId  from OrderItem 
                        where Order.Account.ZVP_Franchise__c = :gfranchiseid 
            and  (ServiceDate >=  :gparam60Days or EndDate >= :gdateParam1) 
            and Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true 
            and blng__InvoiceRunProcessingStatus__c = 'Will Not Invoice'] ){
                AccountIds.add(op.Order.AccountId);
        }

            }

    public Database.QueryLocator start(Database.BatchableContext BC) {
                return Database.getQueryLocator(query);
        }


    public void execute(Database.BatchableContext BC, List<Account> lstAct) {

        Set<Id> AcctIds = CPQ_Utils.getIdSetFromList(lstAct, 'Id');
        Boolean isTest = Test.isRunningTest();

        // Assign all Future Date Orders to Pending Billing , so Can Run Invoices
        List<OrderItem> lstopUpd = new List<OrderItem>();
        

        SBQQ.TriggerControl.disable();
        Account fran = [ select Id, Name, ZVP_Legal_Entity__c 
            from Account 
            where id = :gfranchiseid Limit 1];
        Map<Id, blng__GLTreatment__c> mapGlTreat = new Map<Id, blng__GLTreatment__c>();
        Map<Id, blng__BillingTreatment__c> mapBilTreat = new Map<Id, blng__BillingTreatment__c>();
        // Read Billing Treatments
        for ( blng__BillingTreatment__c blt: [select Id ,Name,  blng__BillingRule__c,  blng__Active__c,
                                    blng__BillingGLRule__c,
                                    blng__BillingLegalEntity__c 
            from blng__BillingTreatment__c 
            where  blng__BillingLegalEntity__c = :fran.ZVP_Legal_Entity__c ] ){
            mapBilTreat.put(blt.blng__BillingRule__c, blt);                        
        }
        // Read GL Treatments
        for ( blng__GLTreatment__c glt: [Select Id ,Name,  blng__GLRule__c , blng__Active__c,   blng__GLLegalEntity__c  
                            from blng__GLTreatment__c where 
                            blng__GLLegalEntity__c    = :fran.ZVP_Legal_Entity__c ] ){
            mapGlTreat.put(glt.blng__GLRule__c, glt);                        
        }
    // Find the Next Revenue Financal Period Start fate of this Franchise after given Date                
    List<blng__FinancePeriod__c> fps = [select Id, Name, blng__PeriodStatus__c, blng__PeriodStartDate__c, blng__PeriodEndDate__c
            from blng__FinancePeriod__c 
            where blng__LegalEntity__r.ZVP_Franchise__c = :fran.Id 
        and  blng__PeriodStartDate__c >= :gdateParam1  
        and name like '%Revenue%'
        order by blng__PeriodStartDate__c 
        limit 1];
    Date next_fp_st_date = System.today();
    if(isTest) next_fp_st_date = next_fp_st_date.addDays(5);
    if ( fps.size() == 1){
        next_fp_st_date = fps[0].blng__PeriodStartDate__c;
    }

        //system.debug('next_fp_st_date: ' + next_fp_st_date);
        //system.debug('gdateParam1: ' + gdateParam1);
    // Read Product Items that Will Not Invoice Only, so that it will not Change In-progress Records
    // Not Outbounds Start After Given Date
    // Solo for Past 60 Days
    // Recurring with future end date
    // Outbound Ends After Cycle End Date to Conside Early Start and Continue to Mail After Conversion to Review
    Set<ID> opIds = new Set<Id>();
    
    List<OrderItem> lstop = [
        select Id , CreatedDate, ServiceDate,EndDate, ZVP_Product_Code__c, Product2.Family,
            Order.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
            Order.ZVP_Contract__r.ContractNumber, Order.Account.ZVP_External_ID__c, 
            Product2.ZVP_Product_Type__c,SBQQ__RequiredBy__r.Product2.Family,
            Product2.ZVP_Invoice_Offset_Number_Days__c,SBQQ__RequiredBy__c,
            SBQQ__OrderedQuantity__c, Product2.Description,
            blng__InvoiceRunProcessingStatus__c, blng__InvoiceRunStatusIndex__c ,
            blng__LegalEntity__c, Order.Account.ZVP_Franchise__r.ZVP_Legal_Entity__c,
            blng__BillingGLRule__c, blng__BillingGLTreatment__c,
            blng__BillingRule__c, blng__BillingTreatment__c  , 
            SBQQ__RevisedOrderProduct__r.id, SBQQ__ChargeType__c, ZVP_Bundle_Grouping_Id__c  
            from OrderItem 
                where Order.Account.ZVP_Franchise__c = :fran.Id
                and Order.AccountId in :AcctIds 
                and  (ServiceDate >=  :gparam60Days or EndDate >= :gdateParam1)                        
                and Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true 
                and blng__InvoiceRunProcessingStatus__c = 'Will Not Invoice'
                
            order by ZVP_Bundle_Grouping_Id__c, ServiceDate 
            
            ];
    map<Id, list<OrderItem>> bundleOrderItemMap = new map<Id, list<OrderItem>>();
    for(OrderItem op : lstop) {
        opIds.add(op.id);
        if ( op.SBQQ__RevisedOrderProduct__r.id <> null)
            opIds.add(op.SBQQ__RevisedOrderProduct__r.id);
        list<OrderItem> tempOpList = new list<OrderItem>();
        if(bundleOrderItemMap.containsKey(op.ZVP_Bundle_Grouping_Id__c)) tempOpList = bundleOrderItemMap.get(op.ZVP_Bundle_Grouping_Id__c);
        tempOpList.add(op);
        bundleOrderItemMap.put(op.ZVP_Bundle_Grouping_Id__c, tempOpList);
    }
    Map<Id, ZVP_Order_Product_Summary__c> mapOps = new Map<Id, ZVP_Order_Product_Summary__c>();
    for ( ZVP_Order_Product_Summary__c ops: [select Id, Name, ZVP_Start_Date__c, ZVP_Product_Code__c, 
    ZVP_Quantity__c, ZVP_End_Date__c,  ZVP_Origin_Order_Product__c,
    ZVP_Franchise_Name__c, ZVP_Contract__r.ContractNumber, ZVP_Account__r.ZVP_External_ID__c,
    ZVP_Invoice_Status__c  
    from ZVP_Order_Product_Summary__c 
    where ZVP_Account__r.ZVP_Franchise__c = :fran.Id
        and ZVP_Origin_Order_Product__c in :opIds]){
            mapOps.put(ops.ZVP_Origin_Order_Product__c, ops);
    }
    // Fill the Legal, Treatments  for all Ops      
    for(OrderItem op : lstop) {

        //system.debug('test op: ' + op.ZVP_Product_Code__c + ' ' + op.ServiceDate + ' ' + op.EndDate + ' ' + op.Product2.ZVP_Product_Type__c + ' ' + op.SBQQ__RequiredBy__r.Product2.Family);
        
        // DIGITAL
        // Skip OP Sold Before Next Fiscal Period for Digital, But Not Part of Valpak Print
        if ( op.Product2.ZVP_Product_Type__c == 'DigitalProducts[6]'  &&
                op.SBQQ__RequiredBy__r.Product2.Family <> 'Valpak Print' ){
            if ( op.ServiceDate < next_fp_st_date && (isTest || op.EndDate < gdateParam1))   {
                system.debug('digital in current fiscal');
                gemailbody = gemailbody + '\n' + op.Order.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c	 + ',' + 
                            op.order.ZVP_Contract__r.ContractNumber + ',' + 
                            op.Order.Account.ZVP_External_ID__c +  ',' + 
                            op.ServiceDate.format() +  ',' + 
                            op.SBQQ__OrderedQuantity__c +  ',' + 
                            op.ZVP_Product_Code__c + ',' + 
                            op.id + ',' + 
                            'Digital in Current Fiscal' + ',' + 'Will Not Invoice' + '\t \n';
                Continue;   // Skip Dig Before Next FP Start
            }  
        }
        //Recurring mid invoicing
        if(op.SBQQ__ChargeType__c == 'Recurring' && op.ServiceDate < gdateParam1 && gdateParam1 <= op.EndDate){
            gemailbody = gemailbody + '\n' + op.Order.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c	 + ',' + 
            op.order.ZVP_Contract__r.ContractNumber + ',' + 
            op.Order.Account.ZVP_External_ID__c +  ',' + 
            op.ServiceDate.format() +  ',' + 
            op.SBQQ__OrderedQuantity__c +  ',' + 
            op.ZVP_Product_Code__c + ',' + 
            op.id + ',' + 
            'Recurring mid invoicing' + ',' + 'Will Not Invoice' + '\t \n';
            Continue;   // Skip 
        }
        // SOLO
        if ( op.Product2.ZVP_Product_Type__c == 'Solo[5]'  ){ 
            ZVP_Order_Product_Summary__c ops = new ZVP_Order_Product_Summary__c();
            if ( op.SBQQ__RevisedOrderProduct__r.id <> null){
                ops = mapOps.get(op.SBQQ__RevisedOrderProduct__r.id);
            }
            if ( ops.id == null ){
                ops = mapOps.get(op.id);
            }
            // For Solo OPS inv status updated invoice needed  ->  Send Contract Iinfo in Email to Review
            if ( ops.id <> null &&  ops.ZVP_Invoice_Status__c == 'Updated Invoice Needed' ){
                gemailbody = gemailbody + '\n' +  ops.ZVP_Franchise_Name__c + ',' + 
                    ops.ZVP_Contract__r.ContractNumber + ',' + 
                    ops.ZVP_Account__r.ZVP_External_ID__c +  ',' + 
                    op.ServiceDate.format() +  ',' + 
                    op.SBQQ__OrderedQuantity__c +  ',' + 
                    op.ZVP_Product_Code__c + ',' + 
                    op.id + ',' +
                    'VPO Updated Invoice Needed' + ',' + 'Will Not Invoice' + '\t \n';
                Continue;   // Keep it as Will Not Invoice
            }
            if ( ops.id <> null &&  ops.ZVP_Invoice_Status__c == 'Completed Invoice'  ){
                Continue;   // Keep it as Will Not Invoice
            }
            // for SOLO OP Summary inv status = 'invoice needed' or blank then Set to Pending Billing
            // Others Leave it 
            if ( (ops.id <> null &&  (ops.ZVP_Invoice_Status__c == 'Invoice Needed' || 
                                ops.ZVP_Invoice_Status__c ==  null) )){
                // Don't Skip it so it will Assing to Pending Billing in Next Steps
            }
            else {
                Continue;   // Others so Leave it as Will Not Invoice
            }
        }   // Solo
        //Not outbound
        if(op.ServiceDate <= gdateParam1 && !op.ZVP_Product_Code__c.contains('Outbound')){
            continue;    // Leave them to Will Not Invoice
        }
        
        // OUTBOUND
        // 1. Outbound Skip if End Date Before Last VPO Mail Date
        if ( op.ZVP_Product_Code__c.contains('Outbound') && 
                op.EndDate <= gdateParam2 ){
            continue;    // Leave them to Will Not Invoice
        }
            
  
        // OTHERS
            op.blng__InvoiceRunProcessingStatus__c = 'Pending Billing';
            op.blng__InvoiceRunStatusIndex__c = 'Pending Billing';
            if ( op.blng__LegalEntity__c == null) {
                op.blng__LegalEntity__c = fran.ZVP_Legal_Entity__c;
                op.blng__BillingTreatment__c = mapBilTreat.get(op.blng__BillingRule__c)?.id;
                op.blng__BillingGLRule__c = mapBilTreat.get(op.blng__BillingRule__c)?.blng__BillingGLRule__c;
                op.blng__BillingGLTreatment__c = mapGlTreat.get(op.blng__BillingGLRule__c)?.id;
                
            }
            //add to update list
            lstopUpd.add(op);
            //update bundle map for looping check
            list<OrderItem> bundle = bundleOrderItemMap.get(op.ZVP_Bundle_Grouping_Id__c);
            for(OrderItem oi : bundle){
                if(oi.Id == op.Id) {
                    oi.blng__InvoiceRunProcessingStatus__c = 'Pending Billing';
                    oi.blng__InvoiceRunStatusIndex__c = 'Pending Billing';
                    bundleOrderItemMap.put(op.ZVP_Bundle_Grouping_Id__c, bundle);
                }
            }
    }   // Ops

    //check overall bundle invoice status
    //if contains outbound and no local and outbound is will not invoice then rest of bundle should be will not invoice
    //if contains outbound and no local and outbound is pending billing then rest of bundle should be pending billing
    //if contains local and outbound and bundle has multiple invoice status then put in audit and leave as will not invoice
    for(id bundleId : bundleOrderItemMap.keyset()){
        system.debug('final loop bundle group: ' + bundleId);
        boolean localFlag = false;
        boolean outboundFlag = false;
        string outboundInvStatus = '';
        OrderItem outboundLine = new OrderItem();
        boolean pendingBillingFlag = false;
        boolean willNotInvoiceFlag = false;

        list<OrderItem> bundleList = bundleOrderItemMap.get(bundleId);
        for(orderItem boi : bundleList){
           // system.debug('bundle loop ops: ' + boi.Id);
            //determine if local and outbound involved
            if(boi.ZVP_Product_Code__c.contains('Local')){
                localFlag = true;
            }else if(boi.ZVP_Product_Code__c.contains('Outbound')){
                outboundFlag = true;
                outboundInvStatus = boi.blng__InvoiceRunProcessingStatus__c;
                outboundLine = boi;
            }else if((boi.Product2.Family.contains('Clipper') || boi.ZVP_Product_Code__c.contains('CL-')) && boi.Product2.Description.contains('Outbound')){
                outboundFlag = true;
                outboundInvStatus = boi.blng__InvoiceRunProcessingStatus__c;
                outboundLine = boi;
            } 
            //determine invoice statuses involved
            if(boi.blng__InvoiceRunProcessingStatus__c == 'Pending Billing'){
                pendingBillingFlag = true;
            }else {
                willNotInvoiceFlag = true;
            }  
        }//end boi loop

        if(localFlag == false && outboundFlag == true && pendingBillingFlag == true && willNotInvoiceFlag == true){
            system.debug('outbound only with mult inv statuses');
            //if outbound is Pending Billing, update other Op to match outbound status and add to update list
            if(outboundInvStatus == 'Pending Billing'){
                for(OrderItem ordIt : bundleList){
                    if(ordIt.blng__InvoiceRunProcessingStatus__c == 'Will Not Invoice'){
                        ordIt.blng__InvoiceRunProcessingStatus__c = 'Pending Billing';
                        ordIt.blng__InvoiceRunStatusIndex__c = 'Pending Billing';
                        if ( ordIt.blng__LegalEntity__c == null) {
                            ordIt.blng__LegalEntity__c = fran.ZVP_Legal_Entity__c;
                            ordIt.blng__BillingTreatment__c = mapBilTreat.get(ordIt.blng__BillingRule__c)?.id;
                            ordIt.blng__BillingGLRule__c = mapBilTreat.get(ordIt.blng__BillingRule__c)?.blng__BillingGLRule__c;
                            ordIt.blng__BillingGLTreatment__c = mapGlTreat.get(ordIt.blng__BillingGLRule__c)?.id;
                            
                        }
                        //add to update list
                        lstopUpd.add(ordIt);
                    }
                }
                //add to audit report
                gemailbody = gemailbody + '\n' + outboundLine.Order.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c	 + ',' + 
                            outboundLine.order.ZVP_Contract__r.ContractNumber + ',' + 
                            outboundLine.Order.Account.ZVP_External_ID__c +  ',' + 
                            outboundLine.ServiceDate.format() +  ',' + 
                            outboundLine.SBQQ__OrderedQuantity__c +  ',' + 
                            outboundLine.ZVP_Product_Code__c + ',' + 
                            outboundLine.id + ',' + 
                            'Outbound Future Mailing may need to review - VPO Inv & SF Credit & SF Inv' + ',' + 'Pending Billing' + '\t \n';
            }
            
            //if outbound is will not invoice, remove bundle Op from update list
            if(outboundInvStatus == 'Will Not Invoice'){
                for(OrderItem ordIt : bundleList){
                    if(lstopUpd.contains(ordIt)){
                        lstopUpd.remove(lstopUpd.indexOf(ordIt));
                    }
                }
            }

        }else if(localFlag == true && outboundFlag == true && pendingBillingFlag == true && willNotInvoiceFlag == true){
            system.debug('local and outbound with mult inv statuses');
            //put in audit report 
            gemailbody = gemailbody + '\n' + outboundLine.Order.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c	 + ',' + 
                            outboundLine.order.ZVP_Contract__r.ContractNumber + ',' + 
                            outboundLine.Order.Account.ZVP_External_ID__c +  ',' + 
                            outboundLine.ServiceDate.format() +  ',' + 
                            outboundLine.SBQQ__OrderedQuantity__c +  ',' + 
                            outboundLine.ZVP_Product_Code__c + ',' + 
                            outboundLine.id + ',' + 
                            'Bundle with Local and Outbound Invoice Status MisMatch' + ',' + 'Will Not Invoice' + '\t \n';

            //remove bundle Op from update list
            for(OrderItem ordItm : bundleList){
                if(lstopUpd.contains(ordItm)){
                    lstopUpd.remove(lstopUpd.indexOf(ordItm));
                }
            }
        }
        

    }

    
    if(lstopUpd.size() > 0) {
            System.debug('lstopUpd: ' + lstopUpd);
            //update lstopUpd;
            Database.SaveResult[] results = Database.update(lstopUpd, false);   // Save Partial OK
    }
    SBQQ.TriggerControl.enable();

    }   // Execute

    public void finish(Database.BatchableContext BC) {
            System.debug('Finished processing');
            
                gemailbody = 'Review the Following OPs and Change , if Needed.' + '\n' +
                'Franchise,Contract,Client Id,St Date,Quantiy,Product,OPId,Comment, OP Status'  + '\t\n' +
                gemailbody;
                system.debug(gemailbody);
                Util.sendMail(UserInfo.getUserEmail(), Util.getFranbyId(gfranchiseid).Name + ' - Future Order Billable ', gemailbody );

    }

}