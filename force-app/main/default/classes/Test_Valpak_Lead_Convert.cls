@isTest
public class Test_Valpak_Lead_Convert {
public static Account f = TestFactory.CreateFranchiseAccount('9999');

static testmethod void Test1() {


     PageReference pageRef = Page.ZVP_Valpak_Lead_Convert; 
     Test.setCurrentPage(pageRef);      

     Lead l1 = TestFactory.CreateFranchiseLead(f,true);

     
    ApexPages.standardController controller = new ApexPages.standardController(l1); 
    Valpak_Lead_Convert vpc = new Valpak_Lead_Convert(controller);  

    Flow.Interview.Valpak_Lead_Convert_Process v1 = vpc.vpLeadConvert;

    }
 }