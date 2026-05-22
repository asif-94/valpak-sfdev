/**
 * Created by Adi K on 1/7/2020.
 * Calculate Estimates from Quote Lines
 * Change Estimated Records to Earned
 * Calculate Actual Commission Records
 * Change Status of Actuals and maintain Delta as needed.
 */

public without sharing class CommissionCalculator {

    public static Id system_comp_recordTypeId = Util.getRecordType('ZVP_System_Comp_Calculation');
  /*  public static list<ZVP_Promotion_Commission_Adjustment__mdt> promoCommList = new list<ZVP_Promotion_Commission_Adjustment__mdt>([
        SELECT Id, Label, ZVP_Product_Code__c, ZVP_Discount_Promotion__c, ZVP_Start_Date__c, ZVP_End_Date__c, ZVP_Commission_Adjustment__c
        FROM ZVP_Promotion_Commission_Adjustment__mdt
    ]);
    */
//-----------------------------------------------------------------------//
    // Class Constructions to do any Initializations
    public static void CommissionCalculator(){

    }
//-----------------------------------------------------------------------//
    // *******************Main Calculation Engine Wrapper Class***************************************//

    public static void CalculateCommissions(Set<Id> sshIds, String action, String source, Set<Id> Ids){

        List<ZVP_Compensation_Calculations__c> lstcompCalc = new List<ZVP_Compensation_Calculations__c>();
        List<SBQQ__QuoteLine__c> quoteLines = new List<SBQQ__QuoteLine__c>();

        Map<String, List<ZVP_Commission_Component__c>> commissionPlans = new Map<String, List<ZVP_Commission_Component__c>>();

        system.debug('action:' + action);
        system.debug('SSH:' + sshIds);
        system.debug('Source:' + source);
        system.debug('Ids:' + Ids);


        // No Values Passed
        if(sshIds.size() == 0)       return;

        //get


        system.debug('action:' + action);

        switch on action {
            when 'Estimate' {
                // Find All SSD Record for the given SSH Ids and Get Commission Plan Map
                List<ZVP_Staff_Sales_Detail__c> details = [ SELECT Id, ZVP_UserStaff__c, ZVP_Override_Commission__c,
                        ZVP_Staff_Sales_Header__c, ZVP_Percentage_Responsible__c,ZVP_Notes__c,
                        ZVP_UserStaff__r.ZVP_Account__c, ZVP_UserStaff__r.ZVP_User__c
                FROM ZVP_Staff_Sales_Detail__c
                WHERE ZVP_Staff_Sales_Header__c IN : sshIds
                and ZVP_UserStaff__r.ZVP_Account__r.ZVP_Franchise_Using_Billing__c = true];

                if ( details.size()  == 0)  return;

                // Get Commission Plans
                Set<Id> userStaffIds = new Set<Id>();
                userStaffIds = cpq_utils.getIdSetFromList(details,'ZVP_UserStaff__c');
                Set<Id> userIds = new Set<Id>();
                userIds = cpq_utils.getIdSetFromList(details, 'ZVP_UserStaff__r.ZVP_User__c');
                commissionPlans = getCommissionPlans(userIds, userStaffIds);


                // get quotelines for given SSH
                quoteLines = [ select Id, Name, SBQQ__Quote__r.SBQQ__Type__c,  SBQQ__Quote__r.SBQQ__Status__c,
                        SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c,
                        SBQQ__StartDate__c,SBQQ__RequiredBy__r.SBQQ__StartDate__c,	ZVP_Number_Terms__c,ZVP_Rate_Card_Price__c, 
                        SBQQ__ListPrice__c,ZVP_Include_Markup_Down_Commissions__c,
                        SBQQ__AdditionalDiscount__c,
                        SBQQ__NetPrice__c, SBQQ__NetTotal__c, ZVP_Net_Monthly_Unit_Price__c,
                        SBQQ__Quantity__c, SBQQ__EffectiveQuantity__c,  SBQQ__ProductCode__c,
                        ZVP_Commission_Group__c , ZVP_Staff_Sales_Header__c, ZVP_Discount_Promotion__c,
                        SBQQ__Quote__r.SBQQ__MasterContract__c, SBQQ__Quote__c,
                        SBQQ__Quote__r.SBQQ__MasterContract__r.ZVP_Commission_Lock_Date__c
                from SBQQ__QuoteLine__c  
                where ZVP_Commission_Group__c <> null
                and SBQQ__StartDate__c <> null
                and ZVP_Staff_Sales_Header__c <> null
                and ZVP_Staff_Sales_Header__c in :sshIds
                and SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true
                ];
                if ( quoteLines.size() == 0) return;


                Set<Id> qlIds = CPQ_Utils.getIdSetFromList(quoteLines,'ZVP_Staff_Sales_Header__c');

                // Delete existing Comm Records for Estimates
                deleteCommissions(sshIds, 'Estimated/Earned');
                deleteCommissions(qlIds, 'Estimated/Earned');

                lstcompCalc = CalculateCommissionsForHeader(details,quoteLines, commissionPlans);
                //system.debug('lstcompCalc:' + lstcompCalc);
                if ( lstcompCalc.size() > 0)
                    insert lstcompCalc;         // Create new Comp Calc Records
            }
            when 'Earned' {

                List<OrderItem> orderItems = [ select Id,  SBQQ__QuoteLine__c, Order.ZVP_Contract__c, Order.ZVP_Contract__r.ZVP_Commission_Lock_Date__c
                                        from OrderItem
                                        where  SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c in :sshIds
                                    and Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true ];
                if ( orderItems.size() == 0) return;

                Map<String, SObject> mapOrderItems = CPQ_Utils.getMapByProp(orderItems,'SBQQ__QuoteLine__c');

                lstcompCalc = [select Id, ZVP_Quote_Line__c,ZVP_Staff_Sales_Header__c, ZVP_Order_Product__c, ZVP_Contract__c
                                        from ZVP_Compensation_Calculations__c
                                        where ZVP_Staff_Sales_Header__c in :sshIds
                                            and ZVP_Calculation_Type__c = 'Estimated/Earned'
                                            and recordtypeid = :system_comp_recordTypeId];
                for(ZVP_Compensation_Calculations__c compcalc :lstcompCalc ){
                    OrderItem oi = (OrderItem) mapOrderItems.get(string.Valueof(compcalc.ZVP_Quote_Line__c));
                    if (oi == null ) continue;
                    compcalc.ZVP_Order_Product__c = oi.id;
                    compcalc.ZVP_Contract__c  = oi.Order.ZVP_Contract__c;
                    compcalc.ZVP_Compensation_Status__c = 'Earned' ;
                }
                if ( lstcompCalc.size() > 0)
                    update lstcompCalc;        // Update Same Data with Order Product/ Contract



            }
            when 'ActualPost' {


               // Delete System Calc Records That Not Submitted and Not Delta Records
               List<ZVP_Compensation_Calculations__c> lstcmpcalcnew = New List<ZVP_Compensation_Calculations__c>();
               List<ZVP_Compensation_Calculations__c> lstcmpcalcdel = New List<ZVP_Compensation_Calculations__c>();
               List<ZVP_Compensation_Calculations__c> lstactcalc = [
                    select Id, RecordTypeId, ZVP_Account__c,  ZVP_Staff_Sales_Header__c,
                    ZVP_Calculation_Type__c, ZVP_Compensation_Type__c,
                    ZVP_MarkUpDown_Used__c,  ZVP_Compensation_Status__c,  ZVP_Calculated_Net_Total__c,
                    ZVP_Contract__c, ZVP_Percentage_Responsible__c, ZVP_Calculated_Comm_Rate__c,
                    ZVP_Calculated_Compensation_Amount__c, ZVP_Commission_Component__c,
                    ZVP_Invoice_Line__r.ZVP_Commission_Group__c,  ZVP_Compensation_Date__c ,
                    ZVP_User_Staff__c  , ZVP_Aging_Days__c , ZVP_Invoice_Line__c, ZVP_Invoice_Line__r.blng__Invoice__r.blng__Account__r.Name
                    from ZVP_Compensation_Calculations__c
                    where ZVP_Staff_Sales_Header__c in :sshIds
                        and ZVP_Invoice_Line__r.blng__Invoice__c in :Ids
                        and recordtypeid = :system_comp_recordTypeId
                        and ZVP_Calculation_Type__c = 'Actual'
                       // and (ZVP_Compensation_Status__c <> 'Submitted' OR ZVP_Invoice_Line__r.blng__Invoice__r.blng__Account__r.Name = 'CCO Accounts Receivable')
                       // and ZVP_Related_Record__c = null
                        ];

                set<Id> ccoInvLin = new set<Id>();

                for ( ZVP_Compensation_Calculations__c calc : lstactcalc){

                    if ( calc.ZVP_Compensation_Status__c ==  'Submitted' ) {
                        ccoInvLin.add(calc.ZVP_Invoice_Line__c);
                        // Do Delta Records Here for Approval
                        ZVP_Compensation_Calculations__c ccnew = calc.clone();
                        ccnew.ZVP_Calculated_Compensation_Amount__c = 0 - ccnew.ZVP_Calculated_Compensation_Amount__c;
                        ccnew.ZVP_Calculated_Net_Total__c = 0 - ccnew.ZVP_Calculated_Net_Total__c;
                        ccnew.ZVP_Compensation_Status__c = 'Eligible for Approval' ;
                        ccnew.ZVP_Related_Record__c = calc.id;      // Link to Original
                        lstcmpcalcnew.add(ccnew);
    
                    }
                    else {
                        lstcmpcalcdel.add(calc);
                        }
                    }


                    try{
    
                        if ( lstcmpcalcdel.size() > 0)
                        delete lstcmpcalcdel;

                        if (lstcmpcalcnew.size() > 0)
                        insert lstcmpcalcnew;         // new delta records
        
                    }
                    catch(DmlException e) { 
                        System.debug('The following exception has occurred: ' + e.getMessage());
                    }                            
        

                lstcompCalc =  CalculateActuals(sshIds, Ids);   // Actual Calculations

                //set CCO to eligible upon actual post
                for ( ZVP_Compensation_Calculations__c calc : lstcompCalc){
                    if(ccoInvLin.contains(calc.ZVP_Invoice_Line__c) && calc.ZVP_Invoice_Line__r.blng__Invoice__r.blng__Account__r.Name == 'CCO Accounts Receivable') calc.ZVP_Compensation_Status__c = 'Eligible for Approval' ;
                }   

                try{
                    if (lstcompCalc.size() > 0)
                    insert lstcompCalc;         // Create new Delta Records + New Pending Invoice paid Records
                }
                catch(DmlException e) { 
                    System.debug('The following exception has occurred: ' + e.getMessage());
                } 

                                
            }



            when 'ActualPaid' {         // P A I D

                // Delete System Calc Records That Not Submitted and Not Delta Records
                List<ZVP_Compensation_Calculations__c> lstcmpcalcnew = New List<ZVP_Compensation_Calculations__c>();
                List<ZVP_Compensation_Calculations__c> lstcmpcalcdel = New List<ZVP_Compensation_Calculations__c>();
                List<ZVP_Compensation_Calculations__c> lstactcalc = [select Id, RecordTypeId, ZVP_Account__c,  ZVP_Staff_Sales_Header__c,
                        ZVP_Calculation_Type__c, ZVP_Compensation_Type__c,
                        ZVP_MarkUpDown_Used__c,  ZVP_Compensation_Status__c,  ZVP_Calculated_Net_Total__c,
                        ZVP_Contract__c, ZVP_Percentage_Responsible__c, ZVP_Calculated_Comm_Rate__c,
                        ZVP_Calculated_Compensation_Amount__c, ZVP_Commission_Component__c,
                        ZVP_Invoice_Line__r.ZVP_Commission_Group__c,  ZVP_Compensation_Date__c ,
                        ZVP_User_Staff__c  , ZVP_Aging_Days__c
                from ZVP_Compensation_Calculations__c
                where ZVP_Staff_Sales_Header__c in :sshIds
                and ZVP_Invoice_Line__r.blng__Invoice__c in :Ids
                and ZVP_Calculation_Type__c = 'Actual'
                and recordtypeid = :system_comp_recordTypeId];

                for ( ZVP_Compensation_Calculations__c calc : lstactcalc){

                  if ( calc.ZVP_Compensation_Status__c ==  'Submitted' ) {
                      // Do Delta Records Here for Approval
                      ZVP_Compensation_Calculations__c ccnew = calc.clone();
                      ccnew.ZVP_Calculated_Compensation_Amount__c = 0 - ccnew.ZVP_Calculated_Compensation_Amount__c;
                      ccnew.ZVP_Calculated_Net_Total__c = 0 - ccnew.ZVP_Calculated_Net_Total__c;
                      ccnew.ZVP_Compensation_Status__c = 'Eligible for Approval' ;
                      ccnew.ZVP_Related_Record__c = calc.id;      // Link to Original
                      lstcmpcalcnew.add(ccnew);

                  }
                  else {
                      lstcmpcalcdel.add(calc);
                    }
                }
                try{

                    if ( lstcmpcalcdel.size() > 0)
                    delete lstcmpcalcdel;

                    if (lstcmpcalcnew.size() > 0)
                    insert lstcmpcalcnew;         // Create new Delta Records + New Pending Invoice paid Records
                }
                catch(DmlException e) { 
                    System.debug('The following exception has occurred: ' + e.getMessage());
                } 
            

                


                // Recalculate and Set the Status to Eligible for Approval
                lstcompCalc =  CalculateActuals(sshIds, Ids);   // Actual Calculations
                system.debug('ActualPaid Calc List...' + lstcompCalc);

                for ( ZVP_Compensation_Calculations__c calc : lstcompCalc){
                        calc.ZVP_Compensation_Status__c = 'Eligible for Approval' ;
                }   // All Calc

                if (lstcompCalc.size() > 0)
                    insert lstcompCalc;


            }

            when 'ActualUnPaid' {   // U N P A I D
                // Change Comp Calc Record Status Back to 'Pending Paid Invoice', Create Delta for Submitted
                List<ZVP_Compensation_Calculations__c> lstcmpcalcnew = New List<ZVP_Compensation_Calculations__c>();
                List<ZVP_Compensation_Calculations__c> lstcmpcalcupd = New List<ZVP_Compensation_Calculations__c>();
                List<ZVP_Compensation_Calculations__c> lstactcalc = [select Id, RecordTypeId, ZVP_Account__c,  ZVP_Staff_Sales_Header__c,
                        ZVP_Calculation_Type__c, ZVP_Compensation_Type__c,
                        ZVP_MarkUpDown_Used__c,  ZVP_Compensation_Status__c,  ZVP_Calculated_Net_Total__c,
                        ZVP_Contract__c, ZVP_Percentage_Responsible__c, ZVP_Calculated_Comm_Rate__c,
                        ZVP_Calculated_Compensation_Amount__c, ZVP_Commission_Component__c,
                        ZVP_Invoice_Line__r.ZVP_Commission_Group__c,  ZVP_Compensation_Date__c ,
                        ZVP_User_Staff__c  , ZVP_Aging_Days__c
                from ZVP_Compensation_Calculations__c
                                where ZVP_Staff_Sales_Header__c in :sshIds
                                 and ZVP_Invoice_Line__r.blng__Invoice__c in :Ids
                                 and ZVP_Calculation_Type__c = 'Actual'
                                 and recordtypeid = :system_comp_recordTypeId];
                for ( ZVP_Compensation_Calculations__c calc : lstactcalc){


                    if ( calc.ZVP_Compensation_Status__c <>  'Submitted' && calc.ZVP_Compensation_Status__c <>'Rejected' ){
                        calc.ZVP_Compensation_Status__c = 'Pending Paid Invoice' ;
                        lstcmpcalcupd.add(calc);
                    }
                    else  if ( calc.ZVP_Compensation_Status__c == 'Submitted' ) {

                        // Do Delta Records Here for Approval
                        ZVP_Compensation_Calculations__c ccnew = calc.clone();
                        ccnew.ZVP_Calculated_Compensation_Amount__c = 0 - ccnew.ZVP_Calculated_Compensation_Amount__c;
                        ccnew.ZVP_Calculated_Net_Total__c = 0 - ccnew.ZVP_Calculated_Net_Total__c;
                        ccnew.ZVP_Compensation_Status__c = 'Eligible for Approval' ;
                        ccnew.ZVP_Related_Record__c = calc.id;      // Link to Original
                        lstcmpcalcnew.add(ccnew);


                        // Do New Set of Records for Pending Paid Invoice
                        ZVP_Compensation_Calculations__c ccnew2 = calc.clone();
                        ccnew2.ZVP_Compensation_Status__c = 'Pending Paid Invoice' ;
                        ccnew2.ZVP_Related_Record__c = calc.id;      // Link to Original
                        lstcmpcalcnew.add(ccnew2);

                    }
                }

                if (lstcmpcalcnew.size() > 0)
                    insert lstcmpcalcnew;         // Create new Delta Records + New Pending Invoice paid Records

                if (lstcmpcalcupd.size() > 0)
                    update lstcmpcalcupd;

            }
            when 'ActualUnPost' {       // U N P O S T - Cancel/Rebill
                // Delete All Records Except Submitted. Created -ve Records for Submitted as 'Eligible for Approval'
                List<ZVP_Compensation_Calculations__c> lstcmpcalcnew = New List<ZVP_Compensation_Calculations__c>();
                List<ZVP_Compensation_Calculations__c> lstcmpcalcdel = New List<ZVP_Compensation_Calculations__c>();

                List<ZVP_Compensation_Calculations__c> lstactcalc = [select Id, RecordTypeId, ZVP_Account__c,  ZVP_Staff_Sales_Header__c,
                        ZVP_Calculation_Type__c, ZVP_Compensation_Type__c,
                        ZVP_MarkUpDown_Used__c,  ZVP_Compensation_Status__c,  ZVP_Calculated_Net_Total__c,
                        ZVP_Contract__c, ZVP_Percentage_Responsible__c, ZVP_Calculated_Comm_Rate__c,
                        ZVP_Calculated_Compensation_Amount__c, ZVP_Commission_Component__c,
                        ZVP_Invoice_Line__r.ZVP_Commission_Group__c,  ZVP_Compensation_Date__c ,
                        ZVP_User_Staff__c  , ZVP_Aging_Days__c
                from ZVP_Compensation_Calculations__c
                where ZVP_Staff_Sales_Header__c in :sshIds
                and ZVP_Invoice_Line__r.blng__Invoice__c in :Ids
                and ZVP_Calculation_Type__c = 'Actual'
                and recordtypeid = :system_comp_recordTypeId];

                for ( ZVP_Compensation_Calculations__c calc : lstactcalc){


                    if ( calc.ZVP_Compensation_Status__c <>  'Submitted' ){
                        lstcmpcalcdel.add(calc);
                    }
                    else  if ( calc.ZVP_Compensation_Status__c == 'Submitted' ) {
                        // Do -ve Records  Here for Approval
                        ZVP_Compensation_Calculations__c ccnew = calc.clone();
                        ccnew.ZVP_Calculated_Compensation_Amount__c = 0 - ccnew.ZVP_Calculated_Compensation_Amount__c;
                        ccnew.ZVP_Calculated_Net_Total__c = 0 - ccnew.ZVP_Calculated_Net_Total__c;
                        ccnew.ZVP_Compensation_Status__c = 'Eligible for Approval' ;
                        ccnew.ZVP_Related_Record__c = calc.id;      // Link to Original
                        lstcmpcalcnew.add(ccnew);
                    }
                }

                if (lstcmpcalcnew.size() > 0)
                    insert lstcmpcalcnew;         // Create new -ve Records

                try{
                        if (lstcmpcalcdel.size() > 0)
                        delete lstcmpcalcdel;
                    }
                catch(DmlException e) {
                    System.debug('The following exception has occurred: ' + e.getMessage());
                 } 

                
            }
            when 'Actual' {

                // Find any Commisions that are Submitted/ rejected and Collec Invoices to Exclude from Recalc Process
                Set<Id> submittedInvIds = new Set<Id> ();
                if ( source == 'Contract') {
                    List<ZVP_Compensation_Calculations__c> lstcmpcalcsub = [select id, ZVP_Invoice_Line__r.blng__Invoice__c
                        from ZVP_Compensation_Calculations__c
                        where ZVP_Staff_Sales_Header__c in :sshIds
                        and recordtypeid = :system_comp_recordTypeId
                        and ZVP_Calculation_Type__c = 'Actual'
                        and ZVP_Compensation_Status__c IN (  'Submitted', 'Rejected') ];
                    submittedInvIds = CPQ_Utils.getIdSetFromList(lstcmpcalcsub, 'ZVP_Invoice_Line__r.blng__Invoice__c');
                    submittedInvIds.remove(null);
                }

                // Final All Invoices Posted for the Given SSH and Calc Commission as Actual Post

                List<blng__InvoiceLine__c> lstInvlines1 = [select Id, Name , ZVP_Product_Code__c, blng__OrderProduct__r.Order.ZVP_Contract__r.ZVP_Commission_Lock_Date__c,
                                        blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c  ,
                                        blng__Invoice__c  from blng__InvoiceLine__c
                                                        where blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c  in :sshIds
                                                        and blng__Invoice__r.blng__InvoiceStatus__c = 'Posted'
                                                        and blng__Invoice__r.blng__Balance__c <> 0
                                            and  blng__OrderProduct__r.Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true
                                            and blng__Invoice__c NOT in :submittedInvIds];
                Set<Id> InvidsPosted = CPQ_Utils.getIdSetFromList(lstInvlines1,'blng__Invoice__c');
                if ( InvidsPosted.size() > 0)
                    CalculateCommissions( sshIds,  'ActualPost',  source, InvidsPosted);

                // Final All Invoices Paid for the Given SSH and Calc Commission as Actual Paid

                List<blng__InvoiceLine__c> lstInvlines2 = [select Id, Name ,ZVP_Product_Code__c, blng__OrderProduct__r.Order.ZVP_Contract__r.ZVP_Commission_Lock_Date__c,
                                        blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c  ,
                                        blng__Invoice__c  from blng__InvoiceLine__c
                 where blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c  in :sshIds
                                and blng__Invoice__r.blng__InvoiceStatus__c = 'Posted'
                                and blng__Invoice__r.blng__Balance__c = 0
                                and  blng__OrderProduct__r.Order.Account.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true
                                and blng__Invoice__c NOT in :submittedInvIds];
                Set<Id> InvidsPaid = CPQ_Utils.getIdSetFromList(lstInvlines2,'blng__Invoice__c');
                if ( InvidsPaid.size() > 0)
                    CalculateCommissions( sshIds,  'ActualPaid',  source, InvidsPaid);

            }
            when else {		  // default block, optional
                // code block 4
            }
        }       // action case statement 

 

    }   // Calculation Core Function
//-----------------------------------------------------------------------//

//dependencies failing for older code
public static Map<String, List<ZVP_Commission_Component__c>> getCommissionPlans(Set<Id> userStaffIds){
    list<ZVP_UserStaff__c> userStaffs = new list<ZVP_UserStaff__c>([select Id, ZVP_User__c
                                from ZVP_UserStaff__c
                                where Id IN :userStaffIds ]);
    set<Id> userIds = cpq_utils.getIdSetFromList(userStaffs, 'ZVP_User__c');
    Map<String, List<ZVP_Commission_Component__c>> commissionPlans = getCommissionPlans(userIds, userStaffIds);
    return commissionPlans;

}


// *******************Get Commision Plans Map***************************************//
    public static Map<String, List<ZVP_Commission_Component__c>> getCommissionPlans(Set<Id> userIds, Set<Id> userStaffIds){
        Map<String, List<ZVP_Commission_Component__c>> commissionPlans = new Map<String, List<ZVP_Commission_Component__c>>();

        List<ZVP_Commission_Component__c> allComponents = [ SELECT Id, ZVP_User_Staff__c, ZVP_User__c, ZVP_Plan_Type__c, ZVP_Commission_Group__c,
                                    ZVP_Start_Date__c,  ZVP_End_Date__c, ZVP_Effective_End_Date__c, ZVP_Commission_Percentage__c , CreatedDate,
                                (SELECT Id, Name, ZVP_Aging_Days_From__c, ZVP_Aging_Days_To__c,
                                        ZVP_Markup_or_MarkDown__c,
                                        ZVP_MarkUpDown_From_Percentage__c, ZVP_MarkUpDown_To_Percentage__c,
                                        ZVP_Effective_Markupdown_To_Percentage__c,
                                        ZVP_Commission_Percentage__c, ZVP_Discount_Promotion__c
                                FROM Commission_Component_Details__r order by ZVP_Aging_Days_From__c, ZVP_MarkUpDown_From_Percentage__c  )
        FROM ZVP_Commission_Component__c
            WHERE 
            ZVP_User__c IN :userIds
            AND (ZVP_User_Staff__c = NULL OR ZVP_User_Staff__c IN :userStaffIds) //user level or only for desired userstaffs
            ORDER BY ZVP_User_Staff__c, ZVP_Plan_Type__c, ZVP_Commission_Group__c, ZVP_Start_Date__c DESC]; //sort order matters 
 


        // Organize Compensation Plans
          for(ZVP_Commission_Component__c cc : allComponents){
              String mapkey = cc.ZVP_User__c + ':' + cc.ZVP_User_Staff__c + ':' + cc.ZVP_Plan_Type__c + ':' + cc.ZVP_Commission_Group__c;
            List<ZVP_Commission_Component__c> lstcc = commissionPlans.remove(mapkey);
            if(lstcc == null){
                lstcc = new List<ZVP_Commission_Component__c>();
            }

            lstcc.add(cc);
            commissionPlans.put(mapkey, lstcc);

        }

        return commissionPlans;

    }
//-----------------------------------------------------------------------//
    public static List<ZVP_Compensation_Calculations__c> CalculateActuals(Set<Id> sshIds, Set<Id> InvIds){

        List<blng__InvoiceLine__c > invoiceLines = new List<blng__InvoiceLine__c >();
        List<ZVP_Compensation_Calculations__c> lstcompCalc = New List<ZVP_Compensation_Calculations__c>();
        Map<String, List<ZVP_Commission_Component__c>> commissionPlans = new Map<String, List<ZVP_Commission_Component__c>>();

        // Find All SSD Record for the given SSH Ids and Get Commission Plan Map
        List<ZVP_Staff_Sales_Detail__c> details = [
                SELECT Id, ZVP_UserStaff__c, ZVP_Override_Commission__c,
                        ZVP_Staff_Sales_Header__c, ZVP_Percentage_Responsible__c, ZVP_Notes__c, ZVP_UserStaff__r.ZVP_User__c
                FROM ZVP_Staff_Sales_Detail__c
                WHERE ZVP_Staff_Sales_Header__c IN :sshIds
                and ZVP_UserStaff__r.ZVP_Account__r.ZVP_Franchise_Using_Billing__c = true ];

        if (details.size() == 0) return null;

        // Get Commission Plans
        Set<Id> userStaffIds = new Set<Id>();
        userStaffIds = cpq_utils.getIdSetFromList(details, 'ZVP_UserStaff__c');
        Set<Id> userIds = new Set<Id>();
        userIds = cpq_utils.getIdSetFromList(details, 'ZVP_UserStaff__r.ZVP_User__c');
        commissionPlans = getCommissionPlans(userIds, userStaffIds);



        // get Invoice Lines for given SSH
        invoiceLines = [
                select Id, name, blng__Invoice__r.blng__InvoiceStatus__c,
                        blng__Invoice__r.blng__PaymentStatus__c,
            			blng__Invoice__r.blng__Balance__c,
                        blng__StartDate__c, 
                        ZVP_Commissionable_Subtotal__c,
                        ZVP_Product_Code__c,
                        blng__Product__r.ZVP_Default_Commission_Group__c,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c,
                        blng__OrderProduct__r.Order.ZVP_Contract__c,
                        blng__Invoice__r.blng__Account__c, blng__Invoice__r.blng__Account__r.ZVP_Franchise__c,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Price__c,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Include_Markup_Down_Commissions__c,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__NetPrice__c,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Net_Monthly_Unit_Price__c,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__ListPrice__c,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__AdditionalDiscount__c,
                        ZVP_Order_Product_Discount_Promotion__c,
                        blng__OrderProduct__r.Order.ZVP_Contract__r.ZVP_Commission_Lock_Date__c
                from blng__InvoiceLine__c
                where blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c in :sshIds
                and blng__Invoice__c in :InvIds
                and blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c <> null
                and blng__Invoice__r.blng__InvoiceStatus__c = 'Posted'
                and blng__Product__r.ZVP_Default_Commission_Group__c <> null
                and blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.ZVP_Franchise_Using_Billing__c = true
                //new - skip if $0 inv line
                and blng__TotalAmount__c <> 0
        ];


        lstcompCalc = CalculateCommissionsForHeader(details, invoiceLines, commissionPlans);
        return lstcompCalc;
    }
// *******************Commission Calculations Based on Invoice Lines***************************************//
    public static List<ZVP_Compensation_Calculations__c> CalculateCommissionsForHeader(List<ZVP_Staff_Sales_Detail__c> details,
                                List<blng__InvoiceLine__c> invoiceLines,
                                Map<String, List<ZVP_Commission_Component__c>> commissionPlans){

        List<ZVP_Compensation_Calculations__c> calculations = new List<ZVP_Compensation_Calculations__c>();


        Map<String, List<SObject>> ssdmap = CPQ_Utils.getMapWithListFromSObjectListPropAny(details, 'ZVP_Staff_Sales_Header__c');

        // for each Invoice line
        for (blng__InvoiceLine__c invoiceLine : invoiceLines) {
          List<ZVP_Staff_Sales_Detail__c> lstssd = (List<ZVP_Staff_Sales_Detail__c>)ssdmap.get(String.valueOf(invoiceLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Staff_Sales_Header__c));
            if ( lstssd.size() == 0) continue;
            // for each rep with a resp
            for(ZVP_Staff_Sales_Detail__c detail : lstssd) {
                if ( invoiceLine.ZVP_Product_Code__c == 'Go_Live_Balance_Forward'){
                    detail.ZVP_Percentage_Responsible__c = 100; // Use 100% all time for AR Balance
                }

                    //Date termDate = invoiceLine.blng__Invoice__r.blng__DueDate__c;
                    Date termDate = invoiceLine.blng__StartDate__c;     // Use Inv Li->St Date to Calc Comm when Serv Provided
                    
                   // if ( termDate == null)  // When Inv Due Date is Null Use Inv Date
                   //     termDate = invoiceLine.blng__Invoice__r.blng__InvoiceDate__c;
               // Decimal lineItemAmountForTerm = invoiceLine.blng__TotalAmount__c;
                    Decimal lineItemAmountForTerm = invoiceLine.ZVP_Commissionable_Subtotal__c;

                    // Calculate flat rate
                    ZVP_Compensation_Calculations__c compCalcFlat = CalculateFlatRateCommission(detail, commissionPlans,
                            invoiceLine.blng__Product__r.ZVP_Default_Commission_Group__c, termDate, lineItemAmountForTerm, 
                            invoiceLine.ZVP_Product_Code__c, invoiceLine.ZVP_Order_Product_Discount_Promotion__c,  invoiceLine.blng__OrderProduct__r.Order.ZVP_Contract__r.ZVP_Commission_Lock_Date__c);


                    if ( compCalcFlat ==  null) continue;
                    compCalcFlat.ZVP_Invoice_Line__c = invoiceLine.Id;
                    compCalcFlat.ZVP_Calculation_Type__c = 'Actual';
                    compCalcFlat.ZVP_Compensation_Type__c = 'Sales';
                    compCalcFlat.ZVP_Account__c = invoiceLine.blng__Invoice__r.blng__Account__c;
                	system.debug('inv line ' + invoiceLine.Id + ' invoices balance : ' + invoiceLine.blng__Invoice__r.blng__Balance__c);
                    if ( invoiceLine.blng__Invoice__r.blng__Balance__c == 0 || invoiceLine.ZVP_Order_Product_Discount_Promotion__c == 'CCO' ){
                        compCalcFlat.ZVP_Compensation_Status__c = 'Eligible for Approval';
                    } else{
                        compCalcFlat.ZVP_Compensation_Status__c = 'Pending Paid Invoice';
                    }
					
                	compCalcFlat.ZVP_Contract__c = invoiceLine.blng__OrderProduct__r.Order.ZVP_Contract__c;
                	system.debug('compcalcflat: ' + compCalcFlat);
                    calculations.add(compCalcFlat);

                    // Calculate retail Markupdown Comm if Rate Card Value > 0 & Excl Mark up/Down Flag Un-checked

                    Decimal Markupdown_percentage  ;
                    //if ( invoiceLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Price__c > 0 ) {

                    if ( invoiceLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Price__c > 0 &&
                        invoiceLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Include_Markup_Down_Commissions__c == true) {


                        Markupdown_percentage = ((invoiceLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Net_Monthly_Unit_Price__c -
                                invoiceLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Price__c) /
                                invoiceLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Rate_Card_Price__c ) * 100.00;
                        Markupdown_percentage = Markupdown_percentage.setScale(2, RoundingMode.CEILING);
                        system.debug('Actual Markupdown_percentage:' + Markupdown_percentage);

                        ZVP_Compensation_Calculations__c compCalcMarkupdown = CalculateRetailMarkupdownCommission(detail,
                                commissionPlans, invoiceLine.blng__Product__r.ZVP_Default_Commission_Group__c ,
                                termDate, lineItemAmountForTerm, Markupdown_percentage,  invoiceLine.blng__OrderProduct__r.Order.ZVP_Contract__r.ZVP_Commission_Lock_Date__c);
                        if (compCalcMarkupdown == null)  continue;
                        compCalcMarkupdown.ZVP_Invoice_Line__c = invoiceLine.Id;
                        compCalcMarkupdown.ZVP_Calculation_Type__c = 'Actual';
                        compCalcMarkupdown.ZVP_Compensation_Type__c = 'Mark Up/Down';
                        compCalcMarkupdown.ZVP_Account__c = invoiceLine.blng__Invoice__r.blng__Account__c;
                       // compCalcMarkupdown.ZVP_Compensation_Status__c = 'Pending Paid Invoice';
                        if ( invoiceLine.blng__Invoice__r.blng__Balance__c == 0 || invoiceLine.ZVP_Order_Product_Discount_Promotion__c == 'CCO' ){
                            compCalcMarkupdown.ZVP_Compensation_Status__c = 'Eligible for Approval';
                        } else{
                            compCalcMarkupdown.ZVP_Compensation_Status__c = 'Pending Paid Invoice';
                        }
                        compCalcMarkupdown.ZVP_Contract__c = invoiceLine.blng__OrderProduct__r.Order.ZVP_Contract__c;
                        // Comm Markdown is More than Flat Sale don't create -ve Net Value, so Cap to Flat Sale as Markupdown Reduction
                        if (lineItemAmountForTerm > 0) {
                            if ((compCalcFlat.ZVP_Calculated_Compensation_Amount__c + compCalcMarkupdown.ZVP_Calculated_Compensation_Amount__c) < 0) {
                                compCalcMarkupdown.ZVP_Calculated_Compensation_Amount__c = 0 - compCalcFlat.ZVP_Calculated_Compensation_Amount__c;
                            }
                        } else {      // Amedment Lines with Qty Reduce
                            if ((compCalcFlat.ZVP_Calculated_Compensation_Amount__c + compCalcMarkupdown.ZVP_Calculated_Compensation_Amount__c) > 0) {
                                compCalcMarkupdown.ZVP_Calculated_Compensation_Amount__c = 0 - compCalcFlat.ZVP_Calculated_Compensation_Amount__c;
                            }
                        }
                        if ( compCalcMarkupdown.ZVP_Calculated_Compensation_Amount__c <> 0) // Only Save Non Zero for Makup/Donw
                            calculations.add(compCalcMarkupdown);

                    }   // Rate Card Value > 0


            }   // SSD

        }       // Inv Lines

        return calculations;

    }
//-----------------------------------------------------------------------//
// *******************Commission Calculations Based on Quote Lines***************************************//

    public static List<ZVP_Compensation_Calculations__c> CalculateCommissionsForHeader(List<ZVP_Staff_Sales_Detail__c> details,
                                                                                        List<SBQQ__QuoteLine__c> quoteLines,
                                                                                        Map<String, List<ZVP_Commission_Component__c>> commissionPlans){

        List<ZVP_Compensation_Calculations__c> calculations = new List<ZVP_Compensation_Calculations__c>();

        Map<String, List<SObject>> ssdmap = CPQ_Utils.getMapWithListFromSObjectListPropAny(details, 'ZVP_Staff_Sales_Header__c');

        // for each quote line
        for (SBQQ__QuoteLine__c quoteLine : quoteLines) {
            //if ( detail.ZVP_Staff_Sales_Header__c <> quoteLine.ZVP_Staff_Sales_Header__c ) continue;
            //new - skip if $0 quote line
            if( quoteLine.SBQQ__NetTotal__c == 0) continue;

            List<ZVP_Staff_Sales_Detail__c> lstssd = (List<ZVP_Staff_Sales_Detail__c>)ssdmap.get(String.valueOf(quoteLine.ZVP_Staff_Sales_Header__c));
            if ( lstssd.size() == 0) continue;
            //get contract info if applicable
            Date contractLockDate;
            if(quoteLine.SBQQ__Quote__r.SBQQ__MasterContract__c <> null) contractLockDate = quoteLine.SBQQ__Quote__r.SBQQ__MasterContract__r.ZVP_Commission_Lock_Date__c;

            // for each rep with a resp
            for(ZVP_Staff_Sales_Detail__c detail : lstssd) {
                if ( quoteLine.SBQQ__ProductCode__c == 'Go_Live_Balance_Forward'){
                    detail.ZVP_Percentage_Responsible__c = 100; // Use 100% all time for AR Balance
                }
                List<monthlyTerms> lineItemAmountsByTerm = getLineItemAmountsByTerm(quoteLine);
                if ( lineItemAmountsByTerm == null) continue;
                // Iterate calculation for each term
                for (monthlyTerms term : lineItemAmountsByTerm) {
                    Date termDate = term.TermDate;
                    Decimal lineItemAmountForTerm = term.TermAmount;

                    // Calculate flat rate
                    ZVP_Compensation_Calculations__c compCalcFlat = CalculateFlatRateCommission(detail, commissionPlans, quoteLine.ZVP_Commission_Group__c, 
                    termDate, lineItemAmountForTerm, quoteLine.SBQQ__ProductCode__c, quoteLine.ZVP_Discount_Promotion__c, contractLockDate);
                    if ( compCalcFlat ==  null) continue;
                    compCalcFlat.ZVP_Quote_Line__c = quoteLine.Id;
                    compCalcFlat.ZVP_Calculation_Type__c = 'Estimated/Earned';
                    compCalcFlat.ZVP_Compensation_Type__c = 'Sales';
                    compCalcFlat.ZVP_Compensation_Status__c = 'Draft';
                    compCalcFlat.ZVP_Account__c = quoteLine.SBQQ__Quote__r.SBQQ__Account__c;
                    calculations.add(compCalcFlat);

                    // Calculate retail Markupdown Comm if Rate Card Value > 0

                    Decimal Markupdown_percentage ;
                    if ( quoteLine.ZVP_Rate_Card_Price__c > 0 && lineItemAmountForTerm <> 0 && quoteLine.ZVP_Include_Markup_Down_Commissions__c == true ) { 

                        Markupdown_percentage = ((quoteLine.ZVP_Net_Monthly_Unit_Price__c - 
                        quoteLine.ZVP_Rate_Card_Price__c) / quoteLine.ZVP_Rate_Card_Price__c ) * 100.00;
                        Markupdown_percentage = Markupdown_percentage.setScale(2, RoundingMode.CEILING);
                        system.debug('Markupdown_percentage:' + Markupdown_percentage);

                        ZVP_Compensation_Calculations__c compCalcMarkupdown = CalculateRetailMarkupdownCommission(detail, commissionPlans, quoteLine.ZVP_Commission_Group__c, termDate, lineItemAmountForTerm, Markupdown_percentage, contractLockDate);
                        if (compCalcMarkupdown == null)  continue;
                        compCalcMarkupdown.ZVP_Quote_Line__c = quoteLine.Id;
                        compCalcMarkupdown.ZVP_Calculation_Type__c = 'Estimated/Earned';
                        compCalcMarkupdown.ZVP_Compensation_Type__c = 'Mark Up/Down';
                        compCalcMarkupdown.ZVP_Compensation_Status__c = 'Draft';
                        compCalcMarkupdown.ZVP_Account__c = quoteLine.SBQQ__Quote__r.SBQQ__Account__c;
                        // Comm Markdown is More than Flat Sale don;t create -ve Net Value, so Cap to Flat Sale as Markupdown Reduction
                        if (quoteLine.SBQQ__EffectiveQuantity__c > 0) {    // All New or Add Qty on Amendments
                            if ((compCalcFlat.ZVP_Calculated_Compensation_Amount__c + compCalcMarkupdown.ZVP_Calculated_Compensation_Amount__c) < 0) {
                                compCalcMarkupdown.ZVP_Calculated_Compensation_Amount__c = 0 - compCalcFlat.ZVP_Calculated_Compensation_Amount__c;
                            }
                        } else {      // Amedment Lines with Qty Reduce
                            if ((compCalcFlat.ZVP_Calculated_Compensation_Amount__c + compCalcMarkupdown.ZVP_Calculated_Compensation_Amount__c) > 0) {
                                compCalcMarkupdown.ZVP_Calculated_Compensation_Amount__c = 0 - compCalcFlat.ZVP_Calculated_Compensation_Amount__c;
                            }
                        }
                        if ( compCalcMarkupdown.ZVP_Calculated_Compensation_Amount__c <> 0) // Save Markup/Down when Non Zero
                            calculations.add(compCalcMarkupdown);

                    }   // Rate Card Value > 0

                    // Add calls to new commission plan calculations here
                }   // Each Date Term
            }   // SSD

        }       // QL

        return calculations;

    }
//-----------------------------------------------------------------------//
// *******************Split # Terms Dates and Amounts***************************************//
    private static List<monthlyTerms> getLineItemAmountsByTerm(SBQQ__QuoteLine__c quoteLine) {

        List<monthlyTerms> lineItemAmountsByTerm = new List<monthlyTerms>();
        Decimal fullTermAmount = (quoteLine.SBQQ__NetTotal__c == null) ? 0 : quoteLine.SBQQ__NetTotal__c ;
        Decimal monthlyAmount = (quoteLine.SBQQ__NetPrice__c == null) ? 0 : 
                        ( quoteLine.SBQQ__ListPrice__c - quoteLine.SBQQ__AdditionalDiscount__c ) * (Integer) quoteLine.SBQQ__EffectiveQuantity__c;
        Date termDueDate;
        // Assign Each Month with Monthly Total and Subtract from Full Amount, at the end Assgn remaining to Last Month
        Decimal lastTermAmount = fullTermAmount;
        Date Est_calc_Date;
        if (  quoteLine.SBQQ__RequiredBy__r.SBQQ__StartDate__c != null)
            Est_calc_Date = quoteLine.SBQQ__RequiredBy__r.SBQQ__StartDate__c;  // Use Bundle Start Date so Loc + Outbound together
        else
            Est_calc_Date = quoteLine.SBQQ__StartDate__c;

                // if ( fullTermAmount == 0 ) return null;     // Zero $ Sale Line

        for (Integer i = 0; i < quoteLine.ZVP_Number_Terms__c - 1; i++) {
            //EMB termDueDate = getbillingDueDate(quoteLine.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c, Est_calc_Date.addMonths(i));
            termDueDate = Est_calc_Date.addMonths(i);
            lineItemAmountsByTerm.add(new monthlyTerms(termDueDate, monthlyAmount));
            lastTermAmount = lastTermAmount - monthlyAmount;
        }
        //EMB termDueDate = getbillingDueDate(quoteLine.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c, Est_calc_Date.addMonths((Integer) quoteLine.ZVP_Number_Terms__c - 1));
        termDueDate = Est_calc_Date.addMonths((Integer) quoteLine.ZVP_Number_Terms__c - 1);
        lineItemAmountsByTerm.add(new monthlyTerms(termDueDate, lastTermAmount));
        return lineItemAmountsByTerm;
    }

  
//-----------------------------------------------------------------------//
    // *******************F L A T  S A L E Module***************************************//
    private static ZVP_Compensation_Calculations__c CalculateFlatRateCommission(ZVP_Staff_Sales_Detail__c detail,
                                                Map<String, List<ZVP_Commission_Component__c>> plan,
                                                String commissionGroup, Date termDate, Decimal lineItemAmount, 
                                                string productCode, string discPromo, Date contractLockDate) {
        // default to 0%
        Decimal lineItemCommissionPercentage = 0;
        Id commCompId;
        ZVP_Commission_Component__c flatSaleComponent;
        
        // Find the Plan amd Rate for this User Staff and Commission Group
        // First try userstaff level then user level
        String mapkey1 = detail.ZVP_UserStaff__r.ZVP_User__c + ':' + detail.ZVP_UserStaff__c + ':Flat Sale:' + commissionGroup;
        String mapkey2 = detail.ZVP_UserStaff__r.ZVP_User__c + ':' + null + ':Flat Sale:' + commissionGroup;

        //try key 1
        List<ZVP_Commission_Component__c> planlines = plan.get(mapkey1);
        if ( planlines <> null) {       
            for (ZVP_Commission_Component__c cc : planlines) {
                // loop through each component until you find the one that matches the commission group
                if (IsCorrectTerm(cc, termDate, contractLockDate)) {
                    flatSaleComponent = cc;
                    lineItemCommissionPercentage = cc.ZVP_Commission_Percentage__c;
                    commCompId = cc.Id;
                    break; //assumes exactly 1 component for commission group and term
                }
            }
        } 
        
        //try key 2 
        if(flatSaleComponent == null) {
            planlines = plan.get(mapkey2);
            if ( planlines <> null) {       
                for (ZVP_Commission_Component__c cc : planlines) {
                    // loop through each component until you find the one that matches the commission group
                    if (IsCorrectTerm(cc, termDate, contractLockDate)) {
                        flatSaleComponent = cc;
                        lineItemCommissionPercentage = cc.ZVP_Commission_Percentage__c;
                        commCompId = cc.Id;
                        break; //assumes exactly 1 component for commission group and term
                    }
                }
            }

        }

        if ( planlines == null) return null; 

        
        //process promotion adjustments before SSD override %
        //skip if plan is 0%
        system.debug('lineItemCommissionPercentage: ' + lineItemCommissionPercentage);
        if(lineItemCommissionPercentage <> 0 && flatSaleComponent <> null){
            if(flatSaleComponent.Commission_Component_Details__r.size() > 0){
                for(ZVP_Commission_Component_Details__c ccd: flatSaleComponent.Commission_Component_Details__r){
                    if(ccd.ZVP_Discount_Promotion__c == discPromo){
                        system.debug('discount promo % added: ' + discPromo + ' ' + ccd.ZVP_Commission_Percentage__c);
                        lineItemCommissionPercentage = lineItemCommissionPercentage + ccd.ZVP_Commission_Percentage__c;
                        break;
                    }
                }
            }
        }
 

 // Use override% if set (Zero Value is Override as Zero)
        if (detail.ZVP_Override_Commission__c != null) {
            lineItemCommissionPercentage = detail.ZVP_Override_Commission__c;
        }

        ZVP_Compensation_Calculations__c compCalc = CreateCompensationCalculationRecord(detail, lineItemAmount, lineItemCommissionPercentage, termDate, contractLockDate);
        compCalc.ZVP_Commission_Component__c = commCompId;
        return compCalc;
    }


// *******************F L A T  S A L E Module***************************************//
//called by staff tab to display flat sale %
    public static decimal CalculateFlatRatePlanPercent(ZVP_Staff_Sales_Detail__c detail,
                                                Map<String, List<ZVP_Commission_Component__c>> plan,
                                                String commissionGroup, Date termDate, Date contractLockDate) {
        // default to 0%
        Decimal lineItemCommissionPercentage = 0;
        Id commCompId;
        ZVP_Commission_Component__c flatSaleComponent;
        
        // Find the Plan amd Rate for this User Staff and Commission Group
        // First try userstaff level then user level
        String mapkey1 = detail.ZVP_UserStaff__r.ZVP_User__c + ':' + detail.ZVP_UserStaff__c + ':Flat Sale:' + commissionGroup;
        String mapkey2 = detail.ZVP_UserStaff__r.ZVP_User__c + ':' + null + ':Flat Sale:' + commissionGroup;

        //try key 1
        List<ZVP_Commission_Component__c> planlines = plan.get(mapkey1);
        if ( planlines <> null) {       
            for (ZVP_Commission_Component__c cc : planlines) {
                // loop through each component until you find the one that matches the commission group
                if (IsCorrectTerm(cc, termDate, contractLockDate)) {
                    flatSaleComponent = cc;
                    lineItemCommissionPercentage = cc.ZVP_Commission_Percentage__c;
                    commCompId = cc.Id;
                    break; //assumes exactly 1 component for commission group and term
                }
            }
        } 
        
        //try key 2 
        if(flatSaleComponent == null) {
            planlines = plan.get(mapkey2);
            if ( planlines <> null) {       
                for (ZVP_Commission_Component__c cc : planlines) {
                    // loop through each component until you find the one that matches the commission group
                    if (IsCorrectTerm(cc, termDate, contractLockDate)) {
                        flatSaleComponent = cc;
                        lineItemCommissionPercentage = cc.ZVP_Commission_Percentage__c;
                        commCompId = cc.Id;
                        break; //assumes exactly 1 component for commission group and term
                    }
                }
            }

        }

        if ( planlines == null){ 
            return null; 
        } else{
            return lineItemCommissionPercentage;
        }

   
    }

//-----------------------------------------------------------------------//
    // *******************M A R K U P  / M A R K D O W N Module***************************************//
    private static ZVP_Compensation_Calculations__c CalculateRetailMarkupdownCommission( ZVP_Staff_Sales_Detail__c detail,
                                                        Map<String, List<ZVP_Commission_Component__c>> plan,
                                                        String commissionGroup, Date termDate, Decimal lineItemAmount,
                                                        Decimal Markupdown_percentage, Date contractLockDate) {
        Decimal lineItemCommissionPercentage;
        Id commCompId ;
        ZVP_Commission_Component__c MarkupdownComponent;

        if ( Markupdown_percentage == 0) return null;     // No Comm for Sales W/o any Rate Changes

        // First try userstaff level then user level
        String mapkey1 = detail.ZVP_UserStaff__r.ZVP_User__c + ':' + detail.ZVP_UserStaff__c + ':Mark Up/Down:' + commissionGroup;
        String mapkey2 = detail.ZVP_UserStaff__r.ZVP_User__c + ':' + null + ':Mark Up/Down:' + commissionGroup;

        //try key 1
        List<ZVP_Commission_Component__c> planlines = plan.get(mapkey1);
        if ( planlines <> null) {       
            for (ZVP_Commission_Component__c cc : planlines) {
                if(IsCorrectTerm(cc, termDate, contractLockDate)){
                    MarkupdownComponent = cc;
                    commCompId = cc.Id;
                    break; // assumes only one component of type 'Markupdown' for this term
                }
            }
        }

        //try key 2 
        if(MarkupdownComponent == null) {
            planlines = plan.get(mapkey2);
            if ( planlines <> null) {       
                for (ZVP_Commission_Component__c cc : planlines) {
                    if(IsCorrectTerm(cc, termDate, contractLockDate)){
                        MarkupdownComponent = cc;
                        commCompId = cc.Id;
                        break; // assumes only one component of type 'Markupdown' for this term
                    }
                }
            }
        }

        //if both null exist
        if ( planlines == null) return null;        // No Planfor Group

        if(MarkupdownComponent == null)  return null;
        if(MarkupdownComponent.Commission_Component_Details__r.size() == 0) return null;

        system.debug('Comm Scales:' + MarkupdownComponent.Commission_Component_Details__r);
        for ( ZVP_Commission_Component_Details__c ccd: MarkupdownComponent.Commission_Component_Details__r){
            if ( isCorrectPercentage(ccd, Markupdown_percentage)) {
                lineItemCommissionPercentage = ccd.ZVP_Commission_Percentage__c;
                break;          // Only one Line of CC Details for this Disc% Range
            }

        }

        if ( lineItemCommissionPercentage == null) return null;

        ZVP_Compensation_Calculations__c compCalc = CreateCompensationCalculationRecord(detail, lineItemAmount, lineItemCommissionPercentage, termDate, contractLockDate);
        compCalc.ZVP_Commission_Component__c = commCompId;
        compCalc.ZVP_MarkUpDown_Used__c = Markupdown_percentage;
        system.debug('Markupdown compCalc:' + compCalc);
        return compCalc;
    }
//-----------------------------------------------------------------------//
    private static Boolean IsCorrectTerm(ZVP_Commission_Component__c commComp, Date termDate, Date contractLockDate){
        //no lock
        if(contractLockDate == null){
            return commComp.ZVP_Start_Date__c <= termDate && termDate <= commComp.ZVP_Effective_End_Date__c;
        //lock but userstaff level plan so has to fall in date ranges
        } else if(commComp.ZVP_User_Staff__c != null) {
            return commComp.ZVP_Start_Date__c <= termDate && termDate <= commComp.ZVP_Effective_End_Date__c && commComp.ZVP_Start_Date__c <= contractLockDate;
        //lock and user level plan
        }else{
            return commComp.ZVP_Start_Date__c <= termDate && commComp.ZVP_Start_Date__c <= contractLockDate;
        }
    }

    private static Boolean isCorrectPercentage(ZVP_Commission_Component_Details__c ccd, Decimal Markupdowngiven){

        return Markupdowngiven >= ccd.ZVP_Markupdown_From_Percentage__c &&
                Markupdowngiven < ccd.ZVP_Effective_Markupdown_To_Percentage__c;
    }

//-----------------------------------------------------------------------//
    private static ZVP_Compensation_Calculations__c CreateCompensationCalculationRecord(ZVP_Staff_Sales_Detail__c detail,
            decimal lineItemAmount, decimal lineItemCommissionPercentage, Date term, Date contractLockDate) {
        //create new compensation calculation
        ZVP_Compensation_Calculations__c compCalc = new ZVP_Compensation_Calculations__c();
        compCalc.ZVP_Staff_Sales_Header__c = detail.ZVP_Staff_Sales_Header__c;
        compCalc.ZVP_User_Staff__c = detail.ZVP_UserStaff__c;
        compCalc.OwnerId = detail.ZVP_UserStaff__r.ZVP_User__c;
        compCalc.recordtypeid = system_comp_recordTypeId;
        compCalc.ZVP_Compensation_Date__c = term;
        compCalc.ZVP_Commission_Lock_Date__c = contractLockDate;

        //populate record
        compCalc.ZVP_Calculated_Comm_Rate__c = lineItemCommissionPercentage;
        compCalc.ZVP_Calculated_Net_Total__c = lineItemAmount;
        compCalc.ZVP_Percentage_Responsible__c = detail.ZVP_Percentage_Responsible__c;
        compCalc.ZVP_Compensation_Notes__c = detail.ZVP_Notes__c; 
        system.debug('compCalc:' + compCalc);

        compCalc.ZVP_Calculated_Compensation_Amount__c = ( (  compCalc.ZVP_Calculated_Net_Total__c *
                                                                compCalc.ZVP_Calculated_Comm_Rate__c ) / 100.00 *
                                                        compCalc.ZVP_Percentage_Responsible__c ) / 100.00;

        return compCalc;
    }
//-----------------------------------------------------------------------//
    // Delete Existing Comm Calc for the Given SSH Ids, QL Ids
    public static void deleteCommissions(Set<Id> Ids){
        // Delete Calc Comp for SLH Ids
        try{
            List<ZVP_Compensation_Calculations__c> lstCalc =  [select id from ZVP_Compensation_Calculations__c where ZVP_Staff_Sales_Header__c in :Ids];
            if ( lstCalc.size() > 0)
                delete lstCalc;
        }
        catch(DmlException e) {
            System.debug('The following exception has occurred: ' + e.getMessage());
        }
    
    }
//-----------------------------------------------------------------------//
// Delete Existing Comm Calc for the Given SSH Ids, QL Ids
    public static void deleteCommissions(Set<Id> Ids, String type){

        if ( Ids.size() == 0) return;

        try{
            List<ZVP_Compensation_Calculations__c> compCalcs = [ select id from ZVP_Compensation_Calculations__c 
                            where ( ZVP_Staff_Sales_Header__c in :Ids or  ZVP_Quote_Line__c in :Ids )
                            and ZVP_Calculation_Type__c = :type];
            if ( compCalcs.size() > 0)    
                delete compCalcs;
        }
        catch(DmlException e) {
            System.debug('The following exception has occurred: ' + e.getMessage());
        }


    }
//-----------------------------------------------------------------------//
    // get VP billing Sch Data
    //EMB comment out
    /*
    public static   Map<Id, ZVP_Account_Control__c> getVPBillingSchedule(Set<Id> franIds){
      Map<Id, ZVP_Account_Control__c> billsch = New Map<Id, ZVP_Account_Control__c>();
        // Read All VP Schedules for given Franchises and All 2 Years Old
        for ( ZVP_Account_Control__c ac : [select Id, Name, ZVP_Account__c, ZVP_Account_Name__c ,
                                    ( Select Id, ZVP_Start_Date__c, ZVP_End_Date__c,
                                            ZVP_Invoice_Due_Date__c from VP_Billing_Schedules__r
                                            where ZVP_Start_Date__c >= LAST_N_DAYS:365
                                                order by ZVP_Start_Date__c desc)
                                from ZVP_Account_Control__c
                                where ZVP_Account__c in :franIds ] ){
                 billsch.put(ac.ZVP_Account__c, ac) ;
             }
        system.debug('VP billing Sch:' + billsch );
        return billsch;
    }
    */
//-----------------------------------------------------------------------//

    Public class monthlyTerms {
        public Date TermDate;
        public  Decimal TermAmount;
        public monthlyTerms(Date td, Decimal amt){
            TermDate = td;
            TermAmount = amt;
        }
    }

}