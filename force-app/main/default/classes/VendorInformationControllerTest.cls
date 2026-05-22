@isTest
public class VendorInformationControllerTest {

    @TestSetup
    static void setup() {
        //create vendor record
        ZVP_Vendor_Information__c ven = new ZVP_Vendor_Information__c();
        ven.ZVP_CompanyName__c = 'Test Vendor';
        ven.ZVP_Status__c = 'Pending Vendor Response';
        insert ven;  
    }
    
    @IsTest
    static void FileUpload() {
        
        //get request key
        ZVP_Vendor_Information__c v = [SELECT Id, ZVP_Vendor_Request_Key__c FROM ZVP_Vendor_Information__c][0];
                
        PageReference pageRef = Page.VendorInformation;
        Test.setCurrentPage(pageRef);
        //set param
        ApexPages.currentPage().getParameters().put('ven', v.ZVP_Vendor_Request_Key__c);
        
        VendorInformationController controller = new VendorInformationController();
        controller.file = Blob.valueOf('test file body');
        controller.upload();
        
    }
    
    @IsTest
    static void finishBehavior() {
        
        //get request key
        ZVP_Vendor_Information__c v = [SELECT Id, ZVP_Vendor_Request_Key__c, ZVP_Status__c FROM ZVP_Vendor_Information__c][0];
                
        PageReference pageRef = Page.VendorInformation;
        Test.setCurrentPage(pageRef);
        //set param
        ApexPages.currentPage().getParameters().put('ven', v.ZVP_Vendor_Request_Key__c);
        
        VendorInformationController controller = new VendorInformationController();
        controller.finish();
        
        ZVP_Vendor_Information__c v2 = [SELECT Id, ZVP_Vendor_Request_Key__c, ZVP_Status__c FROM ZVP_Vendor_Information__c][0];
        system.assertEquals('Working', v2.ZVP_Status__c);
        
    }

    
    
}