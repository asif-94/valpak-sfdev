@isTest
public class Test_ZVP_ConvertLead {

public static Account f = TestFactory.CreateFranchiseAccount('9999');

    static testmethod void TestLeadConvert1() {
      
      Test.startTest();
      
        ZVP_ConvertLead plugin = new ZVP_ConvertLead();
        Map<String,Object> inputParams = new Map<String,Object>();

        Lead l1 = TestFactory.CreateFranchiseLead(f,true);
        InputParams.put('LeadID', l1.id);
        InputParams.put('ConvertedStatus', 'Qualified');
        

        Process.PluginRequest request = new Process.PluginRequest(inputParams);           
        
        plugin.invoke(request);
          plugin.describe();

        Test.stopTest();

    }   // Test 1
}       // Test Class