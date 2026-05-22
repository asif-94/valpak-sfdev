@isTest
public class Test_ZVP_ORGVIEW_Controller { 
public Static Account f1 = TestFactory.CreateFranchiseAccount('9999');

static testMethod void myUnitTest1() {

 Account c1 = TestFactory.CreateFranchiseProspectAccount(f1,false);
 c1.ZVP_Valpak_Org_ID__c = 1234;
 insert c1 ;

Test.startTest(); 


Test.setCurrentPageReference(new PageReference('Page.zvp_org_view'));  
System.currentPageReference().getParameters().put('OrgId', '1234'); 

ZVP_ORGVIEW_Controller orgview = new ZVP_ORGVIEW_Controller();
orgview.callpageredirect();

Test.StopTest(); 

    }       // Test 1

}