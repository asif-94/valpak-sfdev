public without sharing class VendorInformationController {
    
    public string venParam;
    public blob file { get; set; }
    public String fileName{get;set;}
  
        
    public VendorInformationController() {
        venParam = ApexPages.currentPage().getParameters().get('ven');

    }

    public PageReference upload() {
        ContentVersion v = new ContentVersion();
        v.ContentLocation = 'S'; // S specify this document is in SF, use E for external files
        v.versionData = file; // Blob
        v.title = fileName; // Display name of the files
        v.pathOnClient =fileName +'.pdf'; // The files name, extension is very important here which will help the file in preview.
        v.ZVP_Guest_Record_fileupload__c = venParam;
        insert v;
        return new PageReference('/VendorFileUpload?ven=' + venParam);
    }


    public PageReference finish() {
        //set to working
        ZVP_Vendor_Information__c vi = [SELECT Id, ZVP_Status__c FROM ZVP_Vendor_Information__c WHERE ZVP_Vendor_Request_Key__c =: venParam];
        vi.ZVP_Status__c = 'Working';
        Update vi;
        //return success screen
        return new PageReference('/VendorSuccess');
    }
}