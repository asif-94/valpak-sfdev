/***************************************************************************
 * Name: ContentDocumentTriggerHandler
 * Purpose: 
 * Change Log:
 * 11/24/2020	Elle Baird	Created

 ***************************************************************************/

public with sharing class ContentDocumentTriggerHandler extends TriggerHandler {

    public ContentDocumentTriggerHandler(){
        
    }
    
    // overrides
    protected override void beforeInsert() {
        System.debug('ContentDocumentTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);

    }
    
    protected override void beforeUpdate() {
        System.debug('ContentDocumentTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
        System.debug('ContentDocumentTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);

    }
    
    protected override void beforeDelete() {
        //update case file count
        System.debug('ContentDocumentTriggerHandler beforeDelete() Trigger.old: ' + Trigger.old);
        updateFileCount(trigger.old);
    }
    
    protected override void afterInsert() {
        System.debug('ContentDocumentTriggerHandler afterinsert() Trigger.new: ' + Trigger.new);

    }

    protected override void afterUpdate() {
        System.debug('ContentDocumentTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
        System.debug('ContentDocumentTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);

    }
    
    protected override void afterDelete() {
        System.debug('ContentDocumentTriggerHandler afterDelete() Trigger.new: ' + Trigger.new);

    }
	
    
    public void updateFileCount (list<ContentDocument> lstFiles){
        set<id> cdocid = new set<id>(); // Contentdocument ids 
   	    set<id> clinkparids = new set<id>(); // linkedentity id from contentdocumentlink (parentid)
        list<ContentDocumentLink> lstLinks = new list<ContentDocumentLink>();
        list<Case> caseUpdates = new list<Case>();
        map<Id, Integer> mapCaseFileChange = new map<Id, Integer>();
        Integer currCount;
        Integer change;
        String strObjPrefix;
        
        cdocid = CPQ_Utils.getIdSetFromList(lstFiles, 'Id');
        lstLinks = [select Id, LinkedEntityId, ContentDocumentId from ContentDocumentLink where ContentDocumentId IN :cdocid];
        
        // Call Content Links Delete Trigger Code for File Remove of all Links for this File
        ContentDocumentLinkTriggerHandler.raise_case_outbound_Queue(lstLinks, 'File Remove');

        for(ContentDocumentLink cdl : lstLinks) {
            strObjPrefix = String.valueOf(cdl.LinkedEntityId).substring(0, 3);
            if(strObjPrefix == Case.sObjectType.getDescribe().getKeyPrefix()) {
                if(mapCaseFileChange.get(cdl.LinkedEntityId) == null)
                    mapCaseFileChange.put(cdl.LinkedEntityId, -1); 
                else{
                    currCount = mapCaseFileChange.get(cdl.LinkedEntityId);
                    mapCaseFileChange.put(cdl.LinkedEntityId, currCount - 1);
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
                c.ZVP_File_Count__c = 0;   
            else
                c.ZVP_File_Count__c = c.ZVP_File_Count__c + change;   
        }    
        
        update caseUpdates;
    }    
        
    
    
}