/**
 * Created by akantipu on 4/13/2020.
 */

    global without sharing class ZVP_dynpro_Custom_data  implements ZVP_Custom_data_Interface_Class {


        global Static List<SObject> getData(String CurrObject, Id CurrId, String LookupObject, Id LookupId, String dynPro_setupName) {
            List<SObject> lstCustomData = new List<SObject>();

            Set<Id> Qids = new Set<Id>();
            String dist_type ;
            system.debug('ZVP_dynpro_Custom_data CurrObject:' + CurrObject);
            system.debug('CurrId:' + CurrId);
            system.debug('dynPro_setupName:' + dynPro_setupName);
            system.debug('LookupId:' + LookupId);

            switch on CurrObject {
                when 'SBQQ__Quote__c' {
                    // Find Contract based on Master Contract or QT Line

                    Set<Id> Cids2 = new Set<Id>();
                    Set<Id> Oids2 = new Set<Id>();

                    // Start with Current Quote
                    Qids.add(CurrId);       // Start With Current

                    // Repeate 3 Time to Find any Opportunities and Related Qts
                    Integer count = 1;

                    do {
                        // Read all Related Oppt
                        for( SBQQ__Quote__c q: [select id,SBQQ__Opportunity2__c
                        from SBQQ__Quote__c
                        where id in :Qids ] ){
                            Oids2.add(q.SBQQ__Opportunity2__c);
                        }

                        if ( Oids2.size() > 0 ){
                            for( SBQQ__Quote__c  qo: [select id , Name, SBQQ__Opportunity2__c
                            from SBQQ__Quote__c
                            where SBQQ__Opportunity2__c  in :Oids2] ){
                                Qids.add(qo.id);
                                Oids2.add(qo.SBQQ__Opportunity2__c);
                            }
                        }
                        count++;
                    } while (count < 3);

                    // For those Quotes Find Contract
                    for( SBQQ__Quote__c q: [select id,SBQQ__Opportunity2__c, SBQQ__MasterContract__c
                            from SBQQ__Quote__c
                            where id in :Qids ] ){
                        if ( q.SBQQ__MasterContract__c <> null)
                            Cids2.add(q.SBQQ__MasterContract__c);
                        Oids2.add(q.SBQQ__Opportunity2__c);
                    }

                    // Find Contract of the Quotes Found
                    for( Contract c: [select id , SBQQ__Quote__c
                            from Contract
                                where SBQQ__Quote__c in :Qids ] ){
                        Cids2.add(c.id);
                    }

                    // Fnd any Amenment Qts
                    system.debug('Cids2:' + Cids2 );
                    if ( Cids2.size() > 0 ){
                        // Find all QT Ids related to Contract
                        for ( Contract  c: [ select Id, SBQQ__Quote__c, ( select Id from SBQQ__CoTerminatedQuotes__r)
                        from Contract where Id in :Cids2 ]){
                            Qids.add(c.SBQQ__Quote__c);
                            for ( SBQQ__Quote__c q: c.SBQQ__CoTerminatedQuotes__r )
                                Qids.add(q.id);
                        }
                    }

                    // Repeate 3 Times for the Quotes/Oportunities for all Quotes
                    count = 1;

                    do {
                        // Read all Related Oppt
                        for( SBQQ__Quote__c q: [select id,SBQQ__Opportunity2__c
                        from SBQQ__Quote__c
                        where id in :Qids ] ){
                            Oids2.add(q.SBQQ__Opportunity2__c);
                        }

                        if ( Oids2.size() > 0 ){
                            for( SBQQ__Quote__c  qo: [select id , Name, SBQQ__Opportunity2__c
                            from SBQQ__Quote__c
                            where SBQQ__Opportunity2__c  in :Oids2] ){
                                Qids.add(qo.id);
                                Oids2.add(qo.SBQQ__Opportunity2__c);
                            }
                        }
                        count++;
                    } while (count < 3);


                    // Finally get theQuotes all Fields Except Current Quote
                    system.debug('ids:' + Qids );
                    if ( Qids.size() == 0 ) return lstCustomData;
                    // Find the Data for the QT
                    String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr(CurrObject) +
                            ' FROM ' + CurrObject + ' ' +
                            'where id in : Qids and id <> :CurrId' +
                            ' Order by Name desc';
                    System.debug(soql);
                    lstCustomData = Database.query(soql);

                    system.debug('lstCustomData' + lstCustomData);
                }
                when 'Contract' {
                    if ( dynPro_setupName == 'Contract_Net_Sales_Subscriptions' ) {
                        Map<Id, SBQQ__Subscription__c> mapSub = new Map<Id, SBQQ__Subscription__c> ();
                    
                        for ( SBQQ__Subscription__c sub: [select Id, Name,   SBQQ__Product__r.Name, SBQQ__Product__r.ProductCode,  CreatedDate,
                                SBQQ__SubscriptionStartDate__c, SBQQ__Quantity__c,SBQQ__NetPrice__c, ZVP_Package_Total__c,  ZVP_Quote_Name__c,
                                    SBQQ__QuoteLine__r.Name, SBQQ__Number__c, SBQQ__RevisedSubscription__c  
                                from SBQQ__Subscription__c 
                            where SBQQ__Contract__c = :LookupId
                            and ( NOT SBQQ__Product__r.ProductCode like 'Wrapper_Bundle%' )
                            order by Name ] ) {
                                if ( sub.SBQQ__RevisedSubscription__c == null ){
                                    sub.SBQQ__NetPrice__c = sub.ZVP_Package_Total__c;
                                    mapSub.put(sub.id, sub);
                                    continue;
                                }
                                else {
                                    // Get Original Subsc and Update Qty
                                    SBQQ__Subscription__c sorginal = mapSub.get(sub.SBQQ__RevisedSubscription__c) ;
                                    if (sorginal == null) continue;
                                    sorginal.SBQQ__Quantity__c += sub.SBQQ__Quantity__c;
                                    sorginal.SBQQ__NetPrice__c +=  sub.ZVP_Package_Total__c;
                                    mapSub.put(sorginal.id, sorginal);      
                                }
                            }   // All Subs
                        system.debug('Sub Values:' + mapSub.values());
                        
                        for ( SBQQ__Subscription__c s: mapSub.values() ) {
                            if ( s.SBQQ__Quantity__c > 0)
                                lstCustomData.add ( s);
                        }
                        
                    }

                    if ( dynPro_setupName == 'contract_Errors' ){
                        String idstr = LookupId + '%';
                        for ( SBQQ__RecordJob__c jr : [select 
                                    Id,Name, CreatedDate,LastModifiedDate ,
                                    SBQQ__JobStatus__c, SBQQ__JobDetails__c, SBQQ__RecordId__c   
                            from SBQQ__RecordJob__c
                            where SBQQ__RecordId__c like :idstr 
                            and SBQQ__JobStatus__c = 'Failed'
                                order by CreatedDate desc ] ) {
                                    lstCustomData.add ( jr);
                                }
                    }   // Contract Errors
                    
                }
                when 'User' {
                    if ( dynPro_setupName == 'GroupMember_on_User' ) {
                            lstCustomData =  Database.query('select id, UserOrGroupId , GroupId, Group.Name,' +
                                ' Group.Type, Group.Email, Group.DoesSendEmailToMembers ' +
                                ' from GroupMember where UserOrGroupId = :CurrId');
                        }
                    if ( dynPro_setupName == 'UserLogin_on_User' ) {
                        lstCustomData =  Database.query('select id, UserId,  IsFrozen, IsPasswordLocked,   ' +
                                ' LastModifiedDate       ' +
                                '  from UserLogin where  UserId = :CurrId');
                    }
                    if ( dynPro_setupName == 'GroupEmail_on_User' ) {
                        User u = [select Id, Email from User where id = :CurrId];
                        String uEmail = u.Email;
                        lstCustomData =  Database.query('select Id , Email , Name, Type ' +
                                ' from Group  where Email  = :uEmail ');
                    }
                    if ( dynPro_setupName == 'FranchiseRecords_on_User' ) {
                        User u = [select Id, Email from User where id = :CurrId];
                        String uEmail = u.Email;
                        lstCustomData =  Database.query('select Id, Name, AccountNumber, ZVP_Primary_Contact__r.Name, ' +
                                ' ZVP_Franchise_Default_Owner__r.Name, ZVP_FFC_Assigned__r.Name, ' +
                                ' ZVP_Sales_Coach_Assigned__r.Name, ZVP_Non_CRM_User_Email__c ' +
                                ' from Account where type = \'Franchise\' and ' +
                                ' ( ZVP_Primary_Contact__c = :CurrId  or ' +
                                '   ZVP_Franchise_Default_Owner__c = :CurrId  or ' +
                                '   ZVP_FFC_Assigned__c = :CurrId  or ' +
                                '   ZVP_Sales_Coach_Assigned__c = :CurrId  or ' +
                                '   ZVP_Non_CRM_User_Email__c = :uEmail ' +
                                '  )' ) ;
                    }
                    if ( dynPro_setupName == 'My_Open_Cases_on_Flow' ) {
                        lstCustomData =  Database.query('Select Id, CaseNumber, Status, Subject, Type,   ' +
                                '  RecordType.Name' +
                                ' from Case where ( ZVP_Requestor_User__c = :CurrId or  OwnerId = :CurrId )' +
                                ' and IsClosed = false ' +
                                ' order by CaseNumber Desc' );
                    }
				

                    }
                when 'ZVP_List_Request__c' {
                    if ( dynPro_setupName == 'Life_Event_Siblings_on_LR' ) {
                        ZVP_List_Request__c lrcurr = [ select Id, Name, ZVP_Program_Start_Date__c, ZVP_Account__c, ZVP_List_Type__c 
                                                        from ZVP_List_Request__c 
                                                            where id = :CurrId];
                        Id Accountid = lrcurr.ZVP_Account__c;
                        Date Program_stdate = lrcurr.ZVP_Program_Start_Date__c;

                        lstCustomData =  Database.query('SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr(CurrObject) +
                                ' , ZVP_Account__r.Name' +
                                ' from ZVP_List_Request__c where ZVP_List_Type__c = \'Life Event\'  ' +
                                ' and ZVP_Account__c =  :Accountid ' +
                                ' and ZVP_Program_Start_Date__c = :Program_stdate ' +
                                ' order by Name ' );
                    }

                }
                when 'Order__c' {
                    if ( dynPro_setupName == 'Multi_Client_Details_On_VPOOrder' ) {
                        Order__c lrcurr = [ select Id,Name, ZVP_Graphic_Order__c       
                                                    from Order__c where id = :CurrId];
                        String GraphicOrder = lrcurr.ZVP_Graphic_Order__c;
                        system.debug('GraphicOrder:' + GraphicOrder);

                        lstCustomData =  Database.query('SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr(CurrObject) +
                                ' , ZVP_Account__r.Name,ZVP_Account__r.ZVP_External_ID__c,  Owner.Name ' +
                                ' from Order__c  ' + 
                                ' where ZVP_Graphic_Order__c = :GraphicOrder ' +
                                ' order by Name ' );
                    }
                }
                when 'Home' {
                    system.debug('Home dynPro Test');


                }
                when 'ZVP_Order_Product_Summary__c'{
                     if ( dynPro_setupName == 'OPS_AdRequest' ) {
                         system.debug('DYNPRO....');
                          Set<Id> adRequestParentIds = new Set<Id>();
                         // Get Contract from current OPS
                         ZVP_Order_Product_Summary__c currOps = [
                             SELECT Id, ZVP_Contract__c,ZVP_Latest_Order_Product__r.ZVP_Root_OrdrItemNumber__c
                             FROM ZVP_Order_Product_Summary__c
                             WHERE Id = :CurrId
                             LIMIT 1
                         ];
                         if (currOps.ZVP_Latest_Order_Product__r.ZVP_Root_OrdrItemNumber__c == null) {
                             System.debug('No Contract found for OPS Id: ' + CurrId);
                             return lstCustomData;
                         }         
                         for (ZVP_Order_Product_Summary__c ops : [
                             SELECT Id, ZVP_Ad_Request__c
                             FROM ZVP_Order_Product_Summary__c
                             WHERE ZVP_Contract__c = :currOps.ZVP_Contract__c and ZVP_Latest_Order_Product__r.ZVP_Root_OrdrItemNumber__c = :currOps.ZVP_Latest_Order_Product__r.ZVP_Root_OrdrItemNumber__c and ZVP_Ad_Request__c != null
                         ]) {
                             
                            // if (ops.ZVP_Ad_Request__c != null) {
                                 adRequestParentIds.add(ops.ZVP_Ad_Request__c);
                            // }
                         }

                         System.debug('Ad Request Ids: ' + adRequestParentIds);   
                         // Get child Cases whose ParentId = Ad Request Case Id
                         if (!adRequestParentIds.isEmpty()) {
                             lstCustomData = [SELECT Id,CaseNumber,Status,ParentId,ZVP_Quote_Line__r.ZVP_Earliest_Order_Deadline__c,ZVP_Art_Deadline__c,ZVP_Earliest_Service_Date__c,
                                 ZVP_Client_Name_on_Artwork__c
                                 FROM Case
                                 WHERE ParentId IN :adRequestParentIds and ZVP_Record_Type__c = 'AD Request'
                                 ORDER BY CaseNumber DESC
                             ];
                         }

                          System.debug('OPS_AdRequest lstCustomData: ' + lstCustomData);

                         
                     }
                    
                    if ( dynPro_setupName == 'OPS_Bundle_Allocations' ) {
                        //can't guarantee amendment OPs invoice with original OPs
                        //Determine top level origin OP for current OPS
                        ZVP_Order_Product_Summary__c currOPS = [ SELECT Id, ZVP_Origin_Order_Product__c, ZVP_Origin_Order_Product__r.SBQQ__RequiredBy__c, ZVP_Origin_Order_Product__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c
                                                                FROM ZVP_Order_Product_Summary__c 
                                                                WHERE Id = :CurrId];
                        Id topLevelOP;
                        
                        If(currOPS.ZVP_Origin_Order_Product__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c <> NULL){
                            topLevelOP = currOPS.ZVP_Origin_Order_Product__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c;
                        } else if(currOPS.ZVP_Origin_Order_Product__r.SBQQ__RequiredBy__c <> NULL){
                            topLevelOP = currOPS.ZVP_Origin_Order_Product__r.SBQQ__RequiredBy__c;
                        } else {
                            topLevelOP = currOPS.ZVP_Origin_Order_Product__c;
                        }

                        //Get allll OPs in bundle
                        List<OrderItem> ordProds = new list<OrderItem>([ SELECT Id
                                                                        FROM OrderItem
                                                                        WHERE Id = :topLevelOP
                                                                        OR SBQQ__RequiredBy__c = :topLevelOP
                                                                        OR SBQQ__RequiredBy__r.SBQQ__RequiredBy__c = :topLevelOP
                                                                        OR SBQQ__RevisedOrderProduct__c = :topLevelOP
                                                                        OR SBQQ__RevisedOrderProduct__r.SBQQ__RequiredBy__c = :topLevelOP
                                                                        OR SBQQ__RevisedOrderProduct__r.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c = :topLevelOP
                                                                        ]);

                        set<Id> opIds = CPQ_Utils.getIdSetFromList(ordProds, 'Id');

                        //get allocations for Order prods
                        lstCustomData =  Database.query('Select Name, Id, ZVP_Allocation_Date__c, blng__Amount__c, ZVP_Invoice__c, blng__InvoiceLine__r.blng__OrderProduct__r.ZVP_Product_Code__c  ' +
                                ' from blng__PaymentAllocationInvoiceLine__c ' +
                                ' where blng__InvoiceLine__r.blng__OrderProduct__c IN :opIds ' +
                                ' and blng__Type__c = \'Allocation\'  ' +
                                ' and blng__Unallocated__c = FALSE ' +
                                ' order by ZVP_Allocation_Date__c' );


                    }
                }
                when else {		  // default block, optional
                    // code block 4
                }
            }


            System.debug('Custom Data Process End....' + lstCustomData.size());
            return lstCustomData;
        }
    }