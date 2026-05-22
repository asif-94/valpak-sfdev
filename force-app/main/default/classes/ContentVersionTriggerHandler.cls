public without sharing class ContentVersionTriggerHandler extends TriggerHandler {
    public ContentVersionTriggerHandler() {

    }

    //overrides
    protected override void beforeInsert() {}

    protected override void afterInsert() {
        //if guest record fileupload is not null, then create content document link to Vendor Information record
        list<ContentVersion> guestContent = new list<ContentVersion>();
        for(ContentVersion cv : (List<ContentVersion>)Trigger.new){
            if(cv.ZVP_Guest_Record_fileupload__c <> null){
                system.debug('Guest user file: ' + cv.Id);
                guestContent.add(cv);
            }
        }
        if(guestContent.size()>0) createVendorRecordLinks(guestContent);
    }

    protected override void beforeUpdate(){}

    protected override void afterUpdate(){}

    public void createVendorRecordLinks(List<ContentVersion> docs){
        
        //Get vendor info records and map to key
        set<string> VendorKeys = CPQ_Utils.getStringSetFromList(docs, 'ZVP_Guest_Record_fileupload__c');
        system.debug('VendorKeys size: ' + VendorKeys.size());

        List<ZVP_Vendor_Information__c> vendors = new list<ZVP_Vendor_Information__c>([ SELECT Id, ZVP_Vendor_Request_Key__c 
                                                                                        FROM ZVP_Vendor_Information__c 
                                                                                        //WHERE ZVP_Vendor_Request_Key__c IN :VendorKeys
                                                                                        ]);
        
        system.debug('vendor list size: ' + vendors.size());
        map<string, string> keyEntity = CPQ_Utils.getMapFromSObjectListProp(vendors, 'ZVP_Vendor_Request_Key__c', 'Id');

        //Create map of 
       // map<Id, Id> conDocEntity = new map<Id, Id>();

        List<ContentDocumentLink> insLinks = new list<ContentDocumentLink>();

        for(ContentVersion d : docs){
            system.debug('vendor record: ' + keyEntity.get(d.ZVP_Guest_Record_fileupload__c));
            //Create ContentDocumentLink
            ContentDocumentLink cDe = new ContentDocumentLink();
            cDe.ContentDocumentId = d.ContentDocumentId;
            cDe.LinkedEntityId = (Id)keyEntity.get(d.ZVP_Guest_Record_fileupload__c); // you can use objectId,GroupId etc
            cDe.ShareType = 'V'; // Inferred permission, checkout description of ContentDocumentLink object for more details
            cDe.Visibility = 'AllUsers';
            insLinks.add(cDe);
        }
         
        //insert records
        insert insLinks;
    }
}