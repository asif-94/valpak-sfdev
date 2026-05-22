/**
 * Created by akantipu on 8/5/2020.
 * 
 * 11/24/2020 	Elle Baird	Added logic for client agreed cases
 */

    public without sharing class  ContentDocumentLinkTriggerHandler extends TriggerHandler{

//------------------ Constructor---------------------------------------------//
        public ContentDocumentLinkTriggerHandler() {

        }


//------------------ before insert---------------------------------------------//
        protected override void beforeInsert() {
            System.debug('ContentDocumentLinkTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);

            check_file_size(Trigger.new);

        }


//------------------ before update---------------------------------------------//
        protected override void beforeupdate() {
            System.debug('ContentDocumentLinkTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
            System.debug('ContentDocumentLinkTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
        }


//------------------ before delete---------------------------------------------//
        protected override void beforedelete() {
            //  System.debug('ContentDocumentLinkTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
            //   System.debug('ContentDocumentLinkTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);
        }


//------------------ after insert---------------------------------------------//
        protected override void afterinsert() {
            System.debug('ContentDocumentLinkTriggerHandler afterinsert() Trigger.new: ' + Trigger.new);
            //update file count
            updateFileCount(Trigger.new);
            //process ad request cases
            raise_case_outbound_Queue(Trigger.New, 'File Add');
            //process client agreed operations support cases
            linkFileToOpportunity(Trigger.new);
            
        }

//------------------ after update---------------------------------------------//
        protected override void afterupdate() {
            System.debug('ContentDocumentLinkTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
            System.debug('ContentDocumentLinkTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);

        }


//------------------ after delete---------------------------------------------//
        protected override void afterdelete() {
            //    System.debug('ContentDocumentLinkTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
               System.debug('ContentDocumentLinkTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
            //process ad request cases
            raise_case_outbound_Queue(Trigger.old, 'File Remove');
            //update file count
            //updateFileCount(Trigger.old, 'File Remove'); //this will never fire when delete file from UI - code put on contentdocument trigger
        }


//------------------ after undelete------------------------------------------//
        protected override void afterundelete() {
            //   System.debug('ContentDocumentLinkTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
            //   System.debug('ContentDocumentLinkTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
        }

    public void check_file_size(LIst<ContentDocumentLink> lstCntLinks){
        set<Id> setCaseIds = new set<Id>();
        map<Id, Case> mapCases = New map<Id, Case>();
        String strObjPrefix;
        string fileextAllowed = 'JPG,PNG,JPEG,PDF,WEBP,DOC,DOCX,TIFF,GIF,XLSX,XLS,CSV,TXT,EPS';


            for(ContentDocumentLink clIterator : lstCntLinks) {
                strObjPrefix = String.valueOf(clIterator.LinkedEntityId).substring(0, 3);
                if(strObjPrefix == Case.sObjectType.getDescribe().getKeyPrefix()) {
                    setCaseIds.add(clIterator.LinkedEntityId);
                }
            }

            if(!setCaseIds.isEmpty()) {
                mapCases = new map<Id, Case>([SELECT Id, CaseNumber, RecordType.DeveloperName FROM Case
                                            WHERE Id IN :setCaseIds
                                                and RecordType.DeveloperName = 'ZVP_AD_Request_Record_Type'
                                                and Status <> 'Open']);
            }
            if ( mapCases.isEmpty() ) return;       // No Valid Cases

            for ( ContentDocumentLink cd1: lstCntLinks ){

            if ( cd1.LinkedEntityId == null) continue;
            if(mapCases.get(cd1.LinkedEntityId) == null ) continue;  // Not Ad Request case

            Id id1 = cd1.ContentDocumentId  ;
            ContentDocument cdoc = [select Id,ContentSize,Title,
                                    FileType, FileExtension
                    from ContentDocument where id = :id1 ];
                system.debug('ContentDocument.ContentSize :' + cdoc.ContentSize );
                system.debug('cdoc.FileExtension :' + cdoc.FileExtension );
                system.debug('File Title:' + cdoc.Title);


            if (  cdoc.ContentSize > 10000000)     // 10MB
                cd1.addError('File Too Large to Attach to Case. File size must be < 10MB. Follow Large File Process Steps.');
                
            if ( cdoc.FileType == 'UNKNOWN' || cdoc.FileExtension == ' ' || cdoc.FileExtension == null){
                cd1.addError('Invalid File Type or Extension missing. Check your file extension');
                continue;
            }
            if ( ! fileextAllowed.contains(cdoc.FileExtension.toUpperCase() ) ){
                cd1.addError('File Extension' + cdoc.FileExtension + ' not allowed. Allowed Types:' + fileextAllowed);
                Continue;
            }
                String fileName = cdoc.Title.replaceAll('[^a-zA-Z0-9 \\- \\_ \\s+]', '');
            if ( cdoc.Title != fileName){
                cd1.addError('Special Chars not allowed in File Name. Use this File Name:' + fileName);
                Continue;
            }

                
            }
        }
//---------------------------------------------------------------------------//
    public static void raise_case_outbound_Queue(LIst<ContentDocumentLink> lstCntLinks , String action){
        set<Id> setCaseIds = new set<Id>();
        set<Id> setContentDocumentIds = new set<Id>();
        Set<String> suppressData = new Set<String>();
        map<Id, Case> mapCases = New map<Id, Case>();
        String strObjPrefix;
        List<ZVP_QO_INTERFACE__c> CasesOutQ = new List<ZVP_QO_INTERFACE__c>();
        List<ZVP_QO_INTERFACE__c> CasesOutQUpdates = new List<ZVP_QO_INTERFACE__c>();

        for(ContentDocumentLink clIterator : lstCntLinks) {
            strObjPrefix = String.valueOf(clIterator.LinkedEntityId).substring(0, 3);
            if(strObjPrefix == Case.sObjectType.getDescribe().getKeyPrefix()) {
                setCaseIds.add(clIterator.LinkedEntityId);
            }
        }
        setContentDocumentIds = CPQ_Utils.getIdSetFromList(lstCntLinks, 'ContentDocumentId');

        if(!setCaseIds.isEmpty()) {
            mapCases = new map<Id, Case>([SELECT Id, CaseNumber,Status, RecordType.DeveloperName, ZVP_Date_Time_Working__c
                                         FROM Case
                                        WHERE Id IN :setCaseIds
                                            and RecordType.DeveloperName = 'ZVP_AD_Request_Record_Type'
                                            and Status <> 'Open']);
        }
        if ( mapCases.isEmpty() ) return;       // No Valid Cases

        // Find if any Case Id/File Combination New Record in Queue Set as Suppressed
        if ( action == 'File Remove'){
            for ( ZVP_QO_INTERFACE__c oq: [select id, Name , Status__c,
                                            ZVP_Related_Record_Id__c, ZVP_Data_Param_1__c
                                            from ZVP_QO_INTERFACE__c
                                            where ZVP_Queue_Type__c = 'AD Request' 
                                            and ZVP_Related_Record_Id__c in :setCaseIds
                                            //and ZVP_Action_Type__c = 'File Add'
                                            and ZVP_Data_Param_1__c in :setContentDocumentIds
                                            and Status__c = 'NEW']){
                oq.Status__c = 'SUPPRESS';
                CasesOutQUpdates.add(oq);
                suppressData.add(oq.ZVP_Related_Record_Id__c + oq.ZVP_Data_Param_1__c);
                }
            }   // File Remove 

        // If File Added/Delete to Case (Ad Request) then Raise PE Cases Outbound
        Case objCase;
        for(ContentDocumentLink cdlIterator : lstCntLinks) {
            if ( cdlIterator.LinkedEntityId == null) continue;
            if(mapCases.get(cdlIterator.LinkedEntityId) == null ) continue;  // Not Ad Request case

            objCase = mapCases.get(cdlIterator.LinkedEntityId);
            // If Case/Doc Id is Suppressed to Send , then don't Send new Record to Queue
            String CaseIdStr = (String) objCase.Id;
            if ( suppressData.contains(  CaseIdStr + cdlIterator.ContentDocumentId ) ) Continue;  // Skip 
            if ( objCase.ZVP_Date_Time_Working__c == null) continue;    // Skip to Send if no Date/Time
            /*
            if ( action == 'File Add' && objCase.Status == 'Pending Rep Action'){
                CasesOutQ.add( New ZVP_QO_INTERFACE__c (ZVP_Queue_Type__c = 'AD Request',
                    ZVP_Related_Record_Id__c = objCase.id,
                    ZVP_Action_Type__c = 'Update Case',
                    Status__c = 'NEW')); 
            }
                    */
            CasesOutQ.add( New ZVP_QO_INTERFACE__c (ZVP_Queue_Type__c = 'AD Request',
                    ZVP_Related_Record_Id__c = objCase.id,
                    ZVP_Action_Type__c = action,
                    Status__c = 'NEW',
                    ZVP_Data_Param_1__c = cdlIterator.ContentDocumentId));
            
        }
        if ( ! CasesOutQUpdates.isEmpty() )
            update CasesOutQUpdates;
            
        if ( ! CasesOutQ.isEmpty() )
            insert CasesOutQ;

    }  // Case Add Files

//---------------------------------------------------------------------------//        

	public void linkFileToOpportunity (list<ContentDocumentLink> lstLinks){
        set<Id> setCaseIds = new set<Id>();
        map<Id, Case> mapCases = New map<Id, Case>();
        String strObjPrefix;
        list<ContentDocumentLink> cdlInsert = new list<ContentDocumentLink>();
        
		for(ContentDocumentLink cdl : lstLinks) {
            strObjPrefix = String.valueOf(cdl.LinkedEntityId).substring(0, 3);
            if(strObjPrefix == Case.sObjectType.getDescribe().getKeyPrefix()) {
                setCaseIds.add(cdl.LinkedEntityId);
            }
        }

        if(!setCaseIds.isEmpty()) {
            mapCases = new map<Id, Case>([SELECT Id, CaseNumber, ZVP_Quote__c, ZVP_Quote__r.SBQQ__Opportunity2__c 
                                          FROM Case
                                          WHERE Id IN :setCaseIds
                                          AND Type = 'Client Agreed'
                                          AND ZVP_Quote__r.SBQQ__Opportunity2__c <> null]);
        }
        if ( mapCases.size() > 0){
            Case objCase;
            for(ContentDocumentLink cdl : lstLinks) {
                if ( cdl.LinkedEntityId == null) continue;
                if(mapCases.get(cdl.LinkedEntityId) == null ) continue;  // Not client agreed case
    
                objCase = mapCases.get(cdl.LinkedEntityId);    
    
                //link to opportunity
                ContentDocumentLink cDe = new ContentDocumentLink();
                cDe.ContentDocumentId = cdl.ContentDocumentId;
                cDe.LinkedEntityId = objCase.ZVP_Quote__r.SBQQ__Opportunity2__c ; // you can use objectId,GroupId etc
                cDe.ShareType = 'V'; // Inferred permission, checkout description of ContentDocumentLink object for more details
                cDe.Visibility = 'AllUsers';
                cdlInsert.add(cDe);
            }//end loop
         
            insert cdlInsert;
        }
        
    }
        
        
   //---------------------------------------------------------------------------//        

	public void updateFileCount(list<ContentDocumentLink> lstLinks){
        map<Id, Integer> mapCaseFileChange = new map<Id, Integer>();
        Integer currCount;
        Integer change;
        String strObjPrefix;
        list<Case> caseUpdates = new list<Case>();
        
		for(ContentDocumentLink cdl : lstLinks) {
            strObjPrefix = String.valueOf(cdl.LinkedEntityId).substring(0, 3);
            if(strObjPrefix == Case.sObjectType.getDescribe().getKeyPrefix()) {
                if(mapCaseFileChange.get(cdl.LinkedEntityId) == null)
                    	mapCaseFileChange.put(cdl.LinkedEntityId, 1); 
                else{
                    currCount = mapCaseFileChange.get(cdl.LinkedEntityId);
                    mapCaseFileChange.put(cdl.LinkedEntityId, currCount + 1);
                }
            }
        }

        if(!mapCaseFileChange.isEmpty()) {
            caseUpdates = [SELECT Id, CaseNumber, ZVP_File_Count__c
                           FROM Case
                           WHERE Id IN :mapCaseFileChange.keySet()];
        }
        
        for(Case c : caseUpdates){
            system.debug('Case number: ' + c.CaseNumber);
            system.debug('Change: ' + change);
            
            change = mapCaseFileChange.get(c.Id);
            
            if(c.ZVP_File_Count__c == null) 
                c.ZVP_File_Count__c = change;   
            else
                c.ZVP_File_Count__c = c.ZVP_File_Count__c + change;   
        }    
        
        update caseUpdates;
    }    
        
 }   // ContentDocumentLink Trigger Handler