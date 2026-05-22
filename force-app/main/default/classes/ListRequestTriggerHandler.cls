public without sharing class  ListRequestTriggerHandler extends TriggerHandler{

//------------------ Constructor---------------------------------------------//
    public ListRequestTriggerHandler() {

    }


//------------------ before insert---------------------------------------------//
    protected override void beforeInsert() {
        System.debug('ListRequestTriggerHandler beforeInsert() Trigger.new: ' + Trigger.new);


    }


//------------------ before update---------------------------------------------//
    protected override void beforeupdate() {
        System.debug('ListRequestTriggerHandler beforeupdate() Trigger.new: ' + Trigger.new);
        System.debug('ListRequestTriggerHandler beforeupdate() Trigger.old: ' + Trigger.old);
    }


//------------------ before delete---------------------------------------------//
    protected override void beforedelete() {
      //  System.debug('ListRequestTriggerHandler beforedelete() Trigger.new: ' + Trigger.new);
     //   System.debug('ListRequestTriggerHandler beforedelete() Trigger.old: ' + Trigger.old);

    
    }


//------------------ after insert---------------------------------------------//
    protected override void afterinsert() {
        System.debug('ListRequestTriggerHandler afterinsert() Trigger.new: ' + Trigger.new);
        maintain_lrzips(Trigger.new);
    }

//------------------ after update---------------------------------------------//
    protected override void afterupdate() {
        System.debug('ListRequestTriggerHandler afterupdate() Trigger.new: ' + Trigger.new);
        System.debug('ListRequestTriggerHandler afterupdate() Trigger.old: ' + Trigger.old);
        
        evaluate_zipchanges(Trigger.newMap, Trigger.oldMap, Trigger.New);

    }


//------------------ after delete---------------------------------------------//
    protected override void afterdelete() {
    //    System.debug('ListRequestTriggerHandler afterdelete() Trigger.new: ' + Trigger.new);
    //    System.debug('ListRequestTriggerHandler afterdelete() Trigger.old: ' + Trigger.old);
    }


//------------------ after undelete------------------------------------------//
    protected override void afterundelete() {
     //   System.debug('ListRequestTriggerHandler afterundelete() Trigger.new: ' + Trigger.new);
     //   System.debug('ListRequestTriggerHandler afterundelete() Trigger.old: ' + Trigger.old);
    }
//---------------------------------------------------------------------------//

//------------------------------------------------------------------------------------------------------------//

private void evaluate_zipchanges(Map<Id, SObject> newMap, Map<Id, SObject> oldMap, List<ZVP_List_Request__c> newList){

List<ZVP_List_Request__c> lrschange = new List<ZVP_List_Request__c>();
    for( ZVP_List_Request__c lr:newList){
        ZVP_List_Request__c oldLine = (ZVP_List_Request__c) oldMap.get(lr.id);
        ZVP_List_Request__c newLine = (ZVP_List_Request__c) newMap.get(lr.id);
            if ( oldLine.ZVP_Zip_Code_Selections__c <> newLine.ZVP_Zip_Code_Selections__c ){
                lrschange.add(newLine);
            }
        }   // for Each Acct
    if ( lrschange.size() > 0)
        maintain_lrzips(lrschange);
}

//------------------------------------------------------------------------------------------------------------//
private void maintain_lrzips(List<ZVP_List_Request__c> newList){

    Set<Id> lrIds = CPQ_Utils.getIdSetFromList(newList, 'Id');
    list<ZVP_LR_Zip__c> lrZipsAdd = new list<ZVP_LR_Zip__c>();
    List<ZVP_LR_Zip__c> lrZips = [select  id, name, ZVP_Zip__c, ZVP_List_Request__c  
                            from ZVP_LR_Zip__c
                            where ZVP_List_Request__c in :lrIds ];
    Set<Id> lrZipIds = CPQ_Utils.getIdSetFromList(lrZips, 'Id');
    map<String,ZVP_LR_Zip__c > lrzipKeys = new map<String,ZVP_LR_Zip__c >();

    // Collect All LR Zip with LR Id
    for (ZVP_LR_Zip__c lrz: lrZips ){
        lrzipKeys.put(lrz.ZVP_List_Request__c + '-' + lrz.ZVP_Zip__c, lrz);
    }
    // For each New LR find the Zips List
    for(ZVP_List_Request__c  lrcurr: newList){

    if ( lrcurr.ZVP_Zip_Code_Selections__c == null ) continue;
        String allZips = lrcurr.ZVP_Zip_Code_Selections__c;
        // Split all Zips by New Line, Space, Comma
        Set<String> lstZips = new Set<String>();
        for ( String s1: allZips.split('\n')){
            for ( String s2: s1.split(',')){
                for ( String s3: s2.split(' ')){
                    lstZips.add(s3.trim());
                }
            }
        }
                        
            // Now add same LR for Each Zip code
            for ( String z: lstZips){
                if ( z.trim() == '')  continue; // Blank Line
                
                if ( lrzipKeys.get(lrcurr.id + '-' + z.trim()) != null ) {
                    lrZipIds.remove(lrzipKeys.get(lrcurr.id + '-' + z.trim()).id);      // remove it this zip already exists
                    continue;
                }
                ZVP_LR_Zip__c lrznew = new ZVP_LR_Zip__c();
                lrznew.ZVP_List_Request__c = lrcurr.id;
                lrznew.ZVP_Zip__c = z.trim();
                lrZipsAdd.add(lrznew) ;                                
            }   // all zips

    }   // for all LRs
    if ( lrZipsAdd.size() > 0)  // Insert New If any
        insert lrZipsAdd;
    
    if ( lrZipIds.size() > 0 )  // Delete any zips that is not part of Zip Text
        delete [select id from ZVP_LR_Zip__c where id in :lrZipIds];

}   // Maintain LR Zips
    
}   // Oppt Trigger Handler