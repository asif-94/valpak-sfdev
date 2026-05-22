@isTest
public with sharing class sfRest_FranchiseStaff_Interface_Test {
    @TestSetup
    static void setup() {
        System.debug('setup');
        User CurrentUser = [Select Id from User where id = :UserInfo.getUserId()];
        Test.startTest();
        
        System.runAs(CurrentUser){
        Account f = TestFactory.CreateFranchiseAccount('9999');
        Valpak__c vp = TestFactory.setValpakConfig();
       // TestFactory.CreateUserandUserStaff(Util.c_Fran_Rep_Profile , '9999', f.id, '0001');
      //
      //  TestFactory.CreateUserandUserStaff(Util.c_NS_Manager_Profile , '9999', f.id, '0003');
        TestFactory.CreateUserandUserStaff(Util.c_Fran_Rep_Profile , '9999', f.id, '0055');
        }
        Test.StopTest();
    }
    
    static testMethod void myUnitTestActive1() {

        test.startTest();          
        string ws_return ;
        ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990001', 
                                            'A', '0000009999', '111222333', system.today(), system.today(), 'Test Staff1', 'Name2', 'Y','S');
        system.debug('myUnitTestActive1:' + ws_return) ;                                                   
        test.stopTest();  
                                                            
    }
    
    static testMethod void myUnitTestNotFound() {

        test.startTest();  
        string ws_return ;
        
                
            ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990077', 
                                            'I', '0000009999', '111222333', system.today(), system.today(), 'Test Staff77', 'Name2', 'Y','S');
            system.debug('myUnitTestNotFound:' + ws_return) ;        
        test.stopTest();                                                     
    }

    static testMethod void myUnitTest_Inactivate_withUserStaff() {

        // Account f = [ Select Id from Account where Type = 'Franchise' LIMIT 1];

        test.startTest();
        system.debug('Test1 User Staff' + Util.mapUserStaffByKey('99990055'));

        string ws_return ;
        ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990055',
                    'I', '0000009999', '111222333', system.today(), system.today(), 'Joe Smith', 'Name2', 'Y','S');
        system.debug('myUnitTest_Inactivate_withUserStaff:' + ws_return) ;
        test.stopTest();
    }
    
    static testMethod void myUnitTest_Inactivate_withoutUserStaff() {
        

        test.startTest();
        
        string ws_return ;
        ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990002',
                                            'I', '0000009999', '111222333', system.today(), system.today(), 'JOE SMITH', 'Name2', 'Y','S');        
        system.debug('myUnitTest_Inactivate_withoutUserStaff:' + ws_return) ;
        test.stopTest();                                        
    }
    


static testMethod void myUnitTestActiveNew() {

        test.startTest();  
        //ZVP_UserStaff__c us = Util.mapUserStaffByKey('99990001'); 
        //User u = Util.getUserById(us.ZVP_User__c);

        string ws_return ;
        ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990002', 
                                            'A', '0000009999', '111222333', system.today(), system.today(), 'Joe Smith', 'Name2', 'N','S');        
        system.debug('myUnitTestActiveNew:' + ws_return) ;
        test.stopTest();  
                                                            
    }
    
static testMethod void myUnitTestActiveNewUser() {
    

        test.startTest();  



        string ws_return ;
        ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990009',
                                            'A', '0000009999', '111222333', system.today(), system.today(), 'Jessica Smith', 'Name2', 'N','M');        
        system.debug('myUnitTestActiveNewUser:' + ws_return) ;
        test.stopTest();  
                                                            
    }

        static testMethod void myUnitTestActiveNewUserOwner() {
    

        test.startTest();  

        string ws_return ;
        ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990009',
                                            'A', '0000009999', '111222333', system.today(), system.today(), 'NewUser2 Test2', 'Name2', 'Y','O');        
        system.debug('myUnitTestActiveNewUserOwner:' + ws_return) ;
        test.stopTest();  
                                                            
    }
    
    static testMethod void myUnitTestActiveNewUserManager() {
    

        test.startTest();  

        string ws_return ;
        ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990005', 
                                            'A', '0000009999', '111222333', system.today(), system.today(), 'NewUser2 Test2', 'Name2', 'Y','M');        
        system.debug('myUnitTestActiveNewUserManager:' + ws_return) ;
        test.stopTest();  
                                                            
    }
    static testMethod void myUnitTestActiveNewUserRep() {
    
        Valpak__c   vpConfig;
        vpConfig = Valpak__c.getOrgDefaults() ;  
        vpConfig.Valpak_Server_URL__c = 'url Test';
        vpConfig.Web_Service_Username__c = 'vpo';
        vpConfig.Web_Service_Password__c = 'pwd';
        vpConfig.SalesforceCRM_Email__c = 'test@valpak.com.x';
        upsert vpConfig;
        
        test.startTest();  

        string ws_return ;
        ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990006',
                                            'A', '0000009999', '111222333', system.today(), system.today(), 'NewUser2 Test2', 'Name2', 'Y','S');  
        sfRest_FranchiseStaff_Interface.send_email('Sample Email', '0099990006') ;                                                 
        system.debug('myUnitTestActiveNewUserRep:' + ws_return) ;
        test.stopTest();  
                                                            
    }
    
    static testMethod void myUnitTestUpdate() {



        test.startTest();          
        string ws_return ;
        ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990001', 
                                            'A', '0000009999', '111222333', system.today(), system.today(), 'Test Staff1', 'Name2', 'Y','S');
        ws_return = sfRest_FranchiseStaff_Interface.IntfPost('0099990001', 
                                            'A', '0000009999', '111222333', system.today(), system.today(), 'Test Name Change', 'Name2', 'Y','S');
        system.debug('myUnitTestActive1:' + ws_return) ;                                                   
        test.stopTest();  
                                                            
    }
}