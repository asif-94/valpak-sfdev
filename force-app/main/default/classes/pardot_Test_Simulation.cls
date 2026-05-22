@isTest
private class pardot_Test_Simulation {

    @TestSetup
    static void setup() {

        test.startTest();

         Account f = TestFactory.CreateFranchiseAccount('9999');

        List<Lead> LeadsToInsert = new List<Lead>{};

        Valpak_Pardot_Lead_Source__c pls = new Valpak_Pardot_Lead_Source__c();
        pls.Name = 'FHP Home Page';
        pls.Data_Load_Id__c = 'FHP';
        pls.Lead_Source__c = 'FHP Web';
        pls.Record_Type_Name__c = 'ZVP_Franchise_Lead';
        insert pls;


        for(Integer x=0; x<200;x++){
            Lead l = new Lead();
            l.Company = 'Pardot Prospect ' + x;
            l.LeadSource = 'FHP Web';
            l.ZVP_Franchise_ID__c = 9999;
            l.LastName = 'Test' + x;
            LeadsToInsert.add(l);

        }   // For 200 Records
        Insert LeadsToInsert;


        test.stopTest();

    }

    /*
 
// Test 1
    @isTest static void test_method_Leads() {


    Test.startTest();



      Test.StopTest();

    }

// Test 2   
    @isTest static void test_method_Tasks() {
        List<Task> TasksToInsert = new List<Task>{}; 
        Test.startTest();

        for(Integer x=0; x<200;x++){ 
            Task t = new Task();
            t.Subject = 'Email: Simulation Test ' + x;
            t.ActivityDate = System.today();
            TasksToInsert.add(t);   
        
        }   // For 200 Records  

    insert TasksToInsert;

        Test.StopTest();
    }
    */

// Test 3
    @isTest static void test_method_Task_for_Leads() {

       List<Task> TasksToInsert = new List<Task>{};

        List<Lead> lstLeds = [Select Id, company from Lead];

        Test.startTest();
        for(Integer x=0; x<200;x++){ 
                Task t = new Task();
                t.Subject = 'Email: Simulation Test ' + x;
                t.ActivityDate = System.today();
                if ( x > 100)
                    t.whoid = lstLeds[x].id;
                TasksToInsert.add(t);            
        }   
        insert TasksToInsert;

      Test.StopTest();

    }

}