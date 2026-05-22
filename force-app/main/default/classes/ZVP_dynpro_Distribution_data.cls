/**
 * Created by akantipu on 3/28/2020.
 */

global without sharing class ZVP_dynpro_Distribution_data  implements ZVP_Custom_data_Interface_Class {


    global Static List<SObject> getData(String CurrObject, Id CurrId, String LookupObject, Id LookupId, String dynPro_setupName) {
        List<SObject> lstCustomData = new List<SObject>();
        Set<Id> slhids = new Set<Id>();
        String dist_type ;

        switch on CurrObject {
            when 'Contract' {
                slhids = CPQ_Utils.getIdSetFromList([ select ZVP_Sales_Line_Header__c
                from SBQQ__Subscription__c
                where SBQQ__Contract__c  = :CurrId
                and ZVP_Sales_Line_Header__c <> null] ,'ZVP_Sales_Line_Header__c');
            }
            when 'Order' {
                slhids = CPQ_Utils.getIdSetFromList([ select  SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c
                from OrderItem where OrderId = :CurrId
                and SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c <> null] ,'SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c');
            }
            when 'SBQQ__Quote__c' {
                slhids = CPQ_Utils.getIdSetFromList([ select  ZVP_Sales_Line_Header__c
                from SBQQ__QuoteLine__c where SBQQ__Quote__c = :CurrId
                and ZVP_Sales_Line_Header__c <> null] ,'ZVP_Sales_Line_Header__c');

            }
            when 'blng__Invoice__c' {
                slhids = CPQ_Utils.getIdSetFromList([ select  blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c
                from blng__InvoiceLine__c  where blng__Invoice__c  = :CurrId
                and   blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c <> null] ,'blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Sales_Line_Header__c');

            }
            when 'blng__InvoiceLine__c' {
                for ( blng__InvoiceLine__c  il: [ select  Id ,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                        blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c
                from blng__InvoiceLine__c   where id  = :CurrId
                and   blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null]) {
                    slhids.add(il.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                    dist_type = il.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c;
                }
            }
            when 'Account' {
                slhids = CPQ_Utils.getIdSetFromList([ select ZVP_Sales_Line_Header__c,  ZVP_Sales_Line_Header__r.Name 
                    from Order__c 
                    where ZVP_Print_Account__c = :CurrId
                    and ZVP_Sales_Line_Header__c <> null] ,'ZVP_Sales_Line_Header__c');

            }
            when else {		  // default block, optional
                // code block 4
            }
        }


                system.debug('slhids:' + slhids);
    System.debug('Custom Data Process Started....');
    system.debug('CurrObject:' + CurrObject );
    system.debug('CurrId:' + CurrId );
    system.debug('LookupObject:' + LookupObject );
    system.debug('LookupId:' + LookupId );
    lstCustomData = [select Id,Name, ZVP_Sales_Line_Header__c,
            ZVP_JobNta_Name__c, ZVP_Mailer__c,
            ZVP_Mail_Date__c, ZVP_Distribution_Type__c,
            ZVP_Dist_Delete__c,
            ZVP_NTA_Desc__c,
            ZVP_JobNTA__r.Name,ZVP_JobNTA__r.ZVP_Delete_Flag__c,
            ZVP_JobNTA__r.ZVP_NTA__c,
            ZVP_JobNTA__r.ZVP_NTA_Qty__c,
            ZVP_JobNTA__r.ZVP_Job__r.Name,
            ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c,
            ZVP_Distribution_Version__r.ZVP_Short_Name__c, 
            ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__r.ZVP_Short_Name__c,
            ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber,
            ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject
        from ZVP_Job_NTA_Selection__c
    where ZVP_Sales_Line_Header__c in : slhids
    order by ZVP_Mail_Date__c, ZVP_Mailer__c, ZVP_Distribution_Type__c
    limit 1000 ];

        if ( dist_type <> null ) {
            List<SObject> lstCustomData2 = new List<SObject>();
            Map<String, List<SObject>> mapTemp = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstCustomData,'ZVP_Distribution_Type__c');
            if ( mapTemp.get(dist_type) == null)
                return lstCustomData2;
            lstCustomData = mapTemp.get(dist_type);

        }
    System.debug('Custom Data Process End....' + lstCustomData.size());
    return lstCustomData;
}
}