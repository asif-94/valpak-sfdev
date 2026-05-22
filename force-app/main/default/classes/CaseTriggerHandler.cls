public without sharing class  CaseTriggerHandler extends TriggerHandler{

    //------------------ Constructor---------------------------------------------//
        public CaseTriggerHandler() {
    
        }
    
    
    //------------------ before insert---------------------------------------------//
        protected override void beforeInsert() {
            System.debug('CaseTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);
            defaultandCleanCNOA(Trigger.new);
            assignCaseOwnerFromMetadata((List<Case>)Trigger.new, null);
          
        }
    
    
    //------------------ before update---------------------------------------------//
        protected override void beforeupdate() {
            System.debug('CaseTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('CaseTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);

            defaultandCleanCNOA(Trigger.new);
            assignCaseOwnerFromMetadata((List<Case>)Trigger.new, (Map<Id, Case>)Trigger.oldMap);

        }
    
    
    //------------------ before delete---------------------------------------------//
        protected override void beforedelete() {
          //  System.debug('CaseTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
         //   System.debug('CaseTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
        }
    
    
    //------------------ after insert---------------------------------------------//
        protected override void afterinsert() {
            System.debug('CaseTriggerHandler afterinsert() Trigger.new: ' + Trigger.new);
            list<Case> shareCaseList = new list<Case>();
            list<Case> adRequestCaseList = new list<Case>();

            map<Id, RecordType> rtMap = new map<Id, RecordType>([SELECT Id, DeveloperName FROM RecordType WHERE SobjectType = 'Case']);
            for(Case c : (list<Case>)Trigger.new){
                RecordType rt = rtMap.get(c.RecordTypeId);
                
                switch on rt.DeveloperName {
                    when 'ZVP_Franchise_Retail_Billing', 'ZVP_Franchise_Operations', 'ZVP_Franchise_Exception_Request', 'ZVP_Client_Support' {
                        shareCaseList.add(c);
                    }
                    when 'ZVP_AD_Request_Record_Type' {
                        //only process new if set to working
                        if(c.ZVP_Date_Time_Working__c <> null) adRequestCaseList.add(c);
                    }
                   
                }
            }

            //share with franchise public group
            if(shareCaseList.size()>0) {
                manuallyShareCases(shareCaseList);
            } 

            //process ad request cases
            if(adRequestCaseList.size()>0) {
                createOutQueueForAdRequests(adRequestCaseList, null);
            }
        }
    
    //------------------ after update---------------------------------------------//
        protected override void afterupdate() {
            System.debug('CaseTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
            System.debug('CaseTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);

            list<Case> shareCaseList = new list<Case>();
            list<Case> unShareCaseList = new list<Case>();
            list<Case> adRequestCaseList = new list<Case>();

            map<Id, RecordType> rtMap = new map<Id, RecordType>([SELECT Id, DeveloperName FROM RecordType WHERE SobjectType = 'Case']);
            for(Case c : (list<Case>)Trigger.new){
                RecordType rt = rtMap.get(c.RecordTypeId);
                Case prevCase = (Case)Trigger.oldmap.get(c.Id);
                system.debug('case rt: ' + rt.DeveloperName);

                switch on rt.DeveloperName {
                    when 'ZVP_Franchise_Retail_Billing', 'ZVP_Franchise_Operations', 'ZVP_Franchise_Exception_Request', 'ZVP_Client_Support' {
                        //reshare if account changes as may have changed franchises
                        if(c.AccountId <> prevCase.AccountId) {
                            system.debug('Account changed, resharing case: ' + c.CaseNumber);
                            shareCaseList.add(c);
                        }
                        //or if owner changes. SF auto removes manual sharing and need to add back
                        else if(c.OwnerId <> prevCase.OwnerId) {
                            system.debug('Owner changed, resharing case: ' + c.CaseNumber);
                            shareCaseList.add(c);
                        }
                        
                        //remove manual sharing if just type changes to commissions
                        if(c.Type == 'Commissions' && prevCase.Type <> 'Commissions') {
                            system.debug('Type changed to commissions, removing sharing for case: ' + c.CaseNumber);
                            unShareCaseList.add(c);
                        }
                    }
                    when 'ZVP_AD_Request_Record_Type' {
                        //process if date time working is set, user is not SFINT, prev case isClose is false
                        if(c.ZVP_Date_Time_Working__c <> null && UserInfo.getName() <> 'SFINT' && prevCase.IsClosed == FALSE){
                            adRequestCaseList.add(c);
                        }
                    }
                   
                }
            }

            //share with franchise public group
            if(shareCaseList.size()>0) {
                manuallyShareCases(shareCaseList);
            } 

            //unshare commission cases
            if(unShareCaseList.size()>0) {
                system.debug('Removing sharing for cases: ' + unShareCaseList);
                removeSharing(unShareCaseList);
            }

            //process ad request cases
            if(adRequestCaseList.size()>0) {
                createOutQueueForAdRequests(adRequestCaseList, (map<Id, Case>)Trigger.oldmap);
            }

        }
    
    
    //------------------ after delete---------------------------------------------//
        protected override void afterdelete() {
        //    System.debug('CaseTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
        //    System.debug('CaseTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
        }
    
    
    //------------------ after undelete------------------------------------------//
        protected override void afterundelete() {
         //   System.debug('CaseTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
         //   System.debug('CaseTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
        }
    //---------------------------------------------------------------------------//
   
    
    public void manuallyShareCases(List<Case> cases){
                
        //get franchise sharing
        set<string> franNames = new set<string>();
        for(case ca : cases){
            franNames.add(ca.ZVP_Franchise_Name__c);
        }
        List<Account> franList = new list<Account>([SELECT Id, Name, ZVP_Open_Account_Sharing__c, ZVP_Open_Lead_Sharing__c FROM Account WHERE Name IN: franNames AND Type = 'Franchise']);
        map<string,Account> franMap = new Map<string, Account>();
        for(Account a : franList){
            franMap.put(a.Name, a);
        }
        
        //loop through cases
        List<case> casesToShare = new list<Case>();
        for(Case c : cases){
            Account fran = franMap.get(c.ZVP_Franchise_Name__c);

            /*system.debug('EMB case number: ' + c.CaseNumber);
            system.debug('EMB case type: ' + c.Type);
            system.debug('EMB case record type: ' + c.RecordTypeId);
            system.debug('EMB case fran Name: ' + c.ZVP_Franchise_Name__c);
            system.debug('EMB case lead: ' + c.ZVP_Lead__c);
            system.debug('EMB fran open lead: ' + fran.ZVP_Open_Lead_Sharing__c);
            system.debug('EMB fran open account: ' + fran.ZVP_Open_Account_Sharing__c);
            */
            
            //manually share if
            //1. type is not commissions
            //2. record type is ops, billing, or exceptions
            //3. if lead has a value, then franchise rep lead sharing is open
            //4. if lead does not have a value, then franchise rep account sharing is open
            if(c.Type <> 'Commissions' ){
                if(c.ZVP_Lead__c <> null && fran.ZVP_Open_Lead_Sharing__c == TRUE){
                    casesToShare.add(c);
                } else if(c.ZVP_Lead__c == null && fran.ZVP_Open_Account_Sharing__c == TRUE){
                    casesToShare.add(c);
                } 
            }
        }
               
        //manually share
        List<shareObjectManuallytoUser.objectShareRequest> lstreq = new List<shareObjectManuallytoUser.objectShareRequest>();
        
        for(case cts : casesToShare){
            String grpName = cts.ZVP_Franchise_ID__c + '-Programmatic Share';
            //system.debug('Grp Name:' + grpName);
            Group g = Util.getGrpbyName(grpName);
            //System.debug('Group:' + g);
            //System.debug('Group:' + Util.mapGrpbyName.get(grpName));
            
            if ( g == null) continue;      // Skip If No Program Group
            
            ShareObjectManuallytoUser.objectShareRequest req = new shareObjectManuallytoUser.objectShareRequest();
            req.shareObjectName = 'CaseShare';
            req.recordId = cts.Id;
            req.userId = g.Id; //need to get franchise user groups
            req.accesslevel = 'Edit';
            req.parentIdFieldName = 'CaseId';
            req.accesslevelFieldName = 'CaseAccessLevel';
            lstreq.add(req);
        }
        
        if(lstreq.size()>0) {
            shareObjectManuallytoUser.shareObjectManuallytoUsers(lstreq);
          //  system.debug('Share group called');
        }

    }
    
    public void removeSharing(List<Case> cases){
        system.debug('remove sharing called');
        set<Id> caseIds = CPQ_Utils.getIdSetFromList(cases, 'Id');
        list<CaseShare> csList = new list<CaseShare>([SELECT CaseId, UserOrGroupId, UserOrGroup.Name 
                                                      FROM CaseShare 
                                                      WHERE UserOrGroup.Name LIKE '%program%'
                                                      AND CaseId IN: caseIds]);
        if(csList.size()>0) delete csList;
        
    }

    public Static void createOutQueueForAdRequests(List<Case> cases, map<Id, Case> prevCaseMap){
        List<ZVP_QO_INTERFACE__c> outQueueList = new List<ZVP_QO_INTERFACE__c>();
        set<Id> newCaseIds = new set<Id>();
        List<CaseComment> caseCommentList = new List<CaseComment>();
        List<ContentDocumentLink> contentDocLinkList = new List<ContentDocumentLink>();

        for(Case c : cases){
            Case prevCase = null;
            if(prevCaseMap <> null){
                if(prevCaseMap.containsKey(c.Id)){
                    prevCase = prevCaseMap.get(c.Id);
                }
            }

            //first time working
            if(prevCase == null || prevCase.ZVP_Date_Time_Working__c == null){
                //create outqueue record
                ZVP_QO_INTERFACE__c outQueue = new ZVP_QO_INTERFACE__c();
                outQueue.ZVP_Related_Record_Id__c = c.Id;
                outQueue.ZVP_Action_Type__c = 'New Case';
                outQueue.ZVP_Queue_Type__c = 'AD Request';
                outQueue.Status__c = 'NEW';
                outQueueList.add(outQueue);
                
                //use to send case comments and files
                newCaseIds.add(c.Id);
            } else{
                //subsequent time working
                ZVP_QO_INTERFACE__c outQueue = new ZVP_QO_INTERFACE__c();
                outQueue.ZVP_Related_Record_Id__c = c.Id;
                outQueue.ZVP_Action_Type__c = 'Update Case';
                outQueue.ZVP_Queue_Type__c = 'AD Request';
                outQueue.Status__c = 'NEW';
                outQueueList.add(outQueue);
            }
        }


        if(newCaseIds.size()>0){
            caseCommentList = [SELECT Id, ParentId 
                               FROM CaseComment 
                               WHERE ParentId IN: newCaseIds 
                               ];

            //create out queues 
            if(caseCommentList.size()>0) {
                for(CaseComment cc : caseCommentList){
                    ZVP_QO_INTERFACE__c outQueue = new ZVP_QO_INTERFACE__c();
                    outQueue.ZVP_Related_Record_Id__c = cc.ParentId;
                    outQueue.ZVP_Action_Type__c = 'Comments Added';
                    outQueue.ZVP_Queue_Type__c = 'AD Request';
                    outQueue.Status__c = 'NEW';
                    outQueue.ZVP_Data_Param_1__c = cc.Id;
                    outQueueList.add(outQueue);
                }
            }


            contentDocLinkList = [SELECT Id, LinkedEntityId, ContentDocumentId 
                                  FROM ContentDocumentLink 
                                  WHERE LinkedEntityId IN: newCaseIds
                                  ];

            //create out queues 
            if(contentDocLinkList.size()>0) {
                for(ContentDocumentLink cdl : contentDocLinkList){
                    ZVP_QO_INTERFACE__c outQueue = new ZVP_QO_INTERFACE__c();
                    outQueue.ZVP_Related_Record_Id__c = cdl.LinkedEntityId;
                    outQueue.ZVP_Action_Type__c = 'File Add';
                    outQueue.ZVP_Queue_Type__c = 'AD Request';
                    outQueue.Status__c = 'NEW';
                    outQueue.ZVP_Data_Param_1__c = cdl.ContentDocumentId;
                    outQueueList.add(outQueue);
                }
            }

        }

        if(outQueueList.size()>0){
            insert outQueueList;
        }
    }
    
//-------------------------------------------------------------------------------//
    public static void defaultandCleanCNOA( List<Case> newList){
        // Collect Account Ids (Quotes use SBQQ__Account__c)
        Set<Id> accountIds = new Set<Id>();
        for (Case c : newList) {
            if (c.AccountId != null && c.ZVP_Client_Name_on_Artwork__c == null) {   // Only Collect Account Name if CNOA is Blank, so we can default and clean it
                accountIds.add(c.AccountId);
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

        for (Case c : newList) {
            if ( c.IsClosed ) continue;   // Only Default/Clean CNOA for Draft Case, once Case is Closed, CNOA should not be changed
            // Choose source text
            String source = c.ZVP_Client_Name_on_Artwork__c;

            if (Util.isBlank(source) && c.AccountId != null) {
                Account a = acctMap.get(c.AccountId);
                if (a != null) {
                    source = a.Name;
                }
            }

            // If still blank, nothing to do
            if (Util.isBlank(source)) {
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
            c.ZVP_Client_Name_on_Artwork__c = cleaned;
        }   // End Loop
    }   // CNOA Default and Clean
    
       
    //-------------------------Owner Assinment------------------------------------------------------//
    private static final Set<String> ACCOUNT_BASED_OWNER_TYPES = new Set<String>{
            'Franchise RSA',
            'Franchise AR Rep',
            'Franchise Ops Rep',
            'Franchise POA',
            'Franchise SSS',
            'Franchise Solo Coord'
            };
                
    private static String getAccountFieldByOwnerType(String ownerType) {
        Map<String, String> ownerTypeToAccountField = new Map<String, String>{
                'Franchise RSA'        => 'ZVP_Regional_Sales_Associate__c',
                'Franchise AR Rep'     => 'ZVP_AR_Rep_Assigned__c',
                'Franchise Ops Rep'    => 'ZVP_Ops_Rep_Assigned__c',
                'Franchise POA'        => 'ZVP_Production_Operations_Analyst__c',
                'Franchise SSS'        => 'ZVP_Sales_Assistant__c',
                'Franchise Solo Coord' => 'ZVP_SOLO_Coordinator_Assigned__c'
                };
        return ownerTypeToAccountField.get(ownerType);
    }
    
    public static void assignCaseOwnerFromMetadata(List<Case> newList, Map<Id, Case> oldMap) {
        if (newList == null || newList.isEmpty()) return;
        
        Set<String> caseTypesToProcess = new Set<String>();
        Set<Id> sourceAccountIds = new Set<Id>();   //  account or franchise account
        Set<Id> caseAccountIds = new Set<Id>();
        Set<String> queueNames = new Set<String>();
        Set<String> accountFieldNames = new Set<String>();
        List<Case> casesToProcess = new List<Case>();
        
        //get case record types
        map<Id, RecordType> rtMap = new map<Id, RecordType>([SELECT Id, DeveloperName FROM RecordType WHERE SobjectType = 'Case']);

        for (Case c : newList) {  // is new or case type changed
            RecordType rt = rtMap.get(c.RecordTypeId);
                
            //skip if not ops or billing record type as those are only ones we want to assign owner for based on metadata    
            if (rt != null && rt.DeveloperName != 'ZVP_Franchise_Retail_Billing' && rt.DeveloperName != 'ZVP_Franchise_Operations') {
                continue;   // Skip other record types
            }
            
            Boolean shouldProcess = false;
            
            if (Trigger.isInsert) {
                shouldProcess = true;
            } else if (Trigger.isUpdate && oldMap != null) {
                Case oldCase = oldMap.get(c.Id);
                if (oldCase != null && c.Type != oldCase.Type) {
                    shouldProcess = true;
                }
            }
            
          //  system.debug('Case Id: ' + c.Id + ', Type: ' + c.Type + ', AccountId: ' + c.AccountId + ', shouldProcess: ' + shouldProcess);
            if (!shouldProcess) continue;
            if (String.isBlank(c.Type)) continue;
            
            caseTypesToProcess.add(c.Type);
            casesToProcess.add(c);
            
            if (c.AccountId != null) {
                caseAccountIds.add(c.AccountId);
            }
        }
        
        if (casesToProcess.isEmpty()) return;
        
        Map<String, ZVP_Case_Inquiry_Type__mdt> typeToMetadataMap = new Map<String, ZVP_Case_Inquiry_Type__mdt>();
        for (ZVP_Case_Inquiry_Type__mdt mdt : [
            SELECT ZVP_Type__c, ZVP_Owner_Type__c
            FROM ZVP_Case_Inquiry_Type__mdt
            WHERE ZVP_Active__c = True AND ZVP_Type__c IN :caseTypesToProcess
        ]) {
            typeToMetadataMap.put(mdt.ZVP_Type__c, mdt);
        }
        
        // Query case accounts 
        Map<Id, Account> caseAccountMap = new Map<Id, Account>();
        if (!caseAccountIds.isEmpty()) {
            caseAccountMap = new Map<Id, Account>([
                SELECT Id, Type, ZVP_Franchise__c
                FROM Account
                WHERE Id IN :caseAccountIds 
            ]);
        }
        
        // Collect source accounts for account-based assignment and queue names
        for (Case c : casesToProcess) {
            ZVP_Case_Inquiry_Type__mdt mdt = typeToMetadataMap.get(c.Type);
           // system.debug('Case: ' + c.Id + ', mdt owner type: ' + mdt.ZVP_Owner_Type__c);
            String ownerType;
            if (mdt == null) {
                ownerType = 'Franchise Ops Rep';
            } else {
                ownerType = mdt.ZVP_Owner_Type__c;
            }
            
            if (!String.isBlank(ownerType)) {
                ownerType = ownerType.trim();
            }
            
            // same as flow default behavior
            if (String.isBlank(ownerType)) {
                ownerType = 'Franchise Ops Rep';
            }
            
            if (ACCOUNT_BASED_OWNER_TYPES.contains(ownerType)) {
                String acctField = getAccountFieldByOwnerType(ownerType);
              //  system.debug('Case: ' + c.Id + ', owner type: ' + ownerType + ', acct field: ' + acctField);
                if (!String.isBlank(acctField) && c.AccountId != null) {
                    Account caseAcct = caseAccountMap.get(c.AccountId);
                    if (caseAcct != null) {
                        accountFieldNames.add(acctField);
                        
                        if (String.valueOf(caseAcct.Type) == 'Franchise') {
                            sourceAccountIds.add(caseAcct.Id);
                        } else if (caseAcct.ZVP_Franchise__c != null) {
                            sourceAccountIds.add(caseAcct.ZVP_Franchise__c);
                        }
                    }
                }
            } else {
               // system.debug('Case: ' + c.Id + ', owner type: ' + ownerType + ' is queue based');
                queueNames.add(ownerType);
            }
        }
        
        Map<String, Id> queueNameToIdMap = new Map<String, Id>();
        if (!queueNames.isEmpty()) {
            for (Group g : [
                SELECT Id, Name
                FROM Group
                WHERE Type = 'Queue'
                AND Name IN :queueNames
            ]) {
                queueNameToIdMap.put(g.Name, g.Id);
            }
           // system.debug('Queue Name to Id Map: ' + queueNameToIdMap);
        }
        
        // Query all possible source accounts that hold the assigned user fields
        Map<Id, Account> sourceAccountMap = new Map<Id, Account>();
        if (!sourceAccountIds.isEmpty() && !accountFieldNames.isEmpty()) {
            String soql = 'SELECT Id';
            for (String fieldName : accountFieldNames) {
                soql += ', ' + fieldName;
            }
            soql += ' FROM Account WHERE Id IN :sourceAccountIds';
            
            List<Account> acctList = (List<Account>)Database.query(soql);
            sourceAccountMap = new Map<Id, Account>(acctList);
        }
        
        for (Case c : casesToProcess) {
            ZVP_Case_Inquiry_Type__mdt mdt = typeToMetadataMap.get(c.Type);
            String ownerType;
            if (mdt == null) {
                ownerType = 'Franchise Ops Rep';
            } else {
                ownerType = mdt.ZVP_Owner_Type__c;
            }
            
            if (!String.isBlank(ownerType)) {
                ownerType = ownerType.trim();
            }
            
            // same as flow default behavior
            if (String.isBlank(ownerType)) {
                ownerType = 'Franchise Ops Rep';
            }
            if (ownerType == 'Creator') {
                c.OwnerId = UserInfo.getUserId();
            }	
            
            else if (ACCOUNT_BASED_OWNER_TYPES.contains(ownerType)) {
                if (c.AccountId == null) continue;
                
                String acctField = getAccountFieldByOwnerType(ownerType);
                if (String.isBlank(acctField)) continue;
                
                Account caseAcct = caseAccountMap.get(c.AccountId);
                if (caseAcct == null) continue;
                
                Id sourceAccountId;
                if (String.valueOf(caseAcct.Type) == 'Franchise') {
                    sourceAccountId = caseAcct.Id;
                } else {
                    sourceAccountId = caseAcct.ZVP_Franchise__c;
                }
                
                if (sourceAccountId == null) continue;
                
                Account sourceAcct = sourceAccountMap.get(sourceAccountId);
                if (sourceAcct == null) continue;
                
                Id userId = (Id)sourceAcct.get(acctField);
                if (userId != null) {
                    c.OwnerId = userId;
                }
            } else {
                Id queueId = queueNameToIdMap.get(ownerType);
                if (queueId != null) {
                    c.OwnerId = queueId;
                }
            }

          //  system.debug('Case Id: ' + c.Id + ', assigned OwnerId: ' + c.OwnerId);
        }
    }
    }   // Case Trigger Handler