@isTest
public class ContentVersionTriggerHandlerTest {
	
	@TestSetup
    static void setup() {
        
    }

	@IsTest
    public static void testLinkCreation() {
        //create vendor record
        ZVP_Vendor_Information__c ven = new ZVP_Vendor_Information__c();
        ven.ZVP_CompanyName__c = 'Test Vendor';
        insert ven;
        
        //get request key
        ZVP_Vendor_Information__c v = [SELECT Id, ZVP_Vendor_Request_Key__c FROM ZVP_Vendor_Information__c WHERE Id =: ven.Id][0];
        
        //insert file
        ContentVersion cv = new ContentVersion();
        cv.Description  = 'test description';
        cv.PathOnClient ='test_file.txt';
        cv.Title = 'test file '+DateTime.now();
        cv.versiondata=Blob.valueOf('test file body');
        cv.ZVP_Guest_Record_fileupload__c = v.ZVP_Vendor_Request_Key__c;
        insert cv;
        
        //confirm linked
        List<ContentDocumentLink> link = new list<ContentDocumentLink>([SELECT Id FROM ContentDocumentLink WHERE LinkedEntityId =: v.Id]);
        system.assert(link.size()>0);
        
    }

}