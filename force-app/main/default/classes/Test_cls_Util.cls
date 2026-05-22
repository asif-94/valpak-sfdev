@isTest
private class Test_cls_Util {
/*-----------------------------------------------------------------------*/  
static testMethod void testIsNotBlank () {
    test.startTest();
    System.assert (Util.isNotBlank ('') == false);
    System.assert (Util.isNotBlank ('  ') == false);
    System.assert (Util.isNotBlank (null) == false);
    System.assert (Util.isNotBlank ('test') == true);
    test.stopTest();
  }
/*-----------------------------------------------------------------------*/ 
  static testMethod void testIsBlank () {
    test.startTest();
    System.assert (Util.isBlank ('') == true);
    System.assert (Util.isBlank ('  ') == true);
    System.assert (Util.isBlank (null) == true);
    System.assert (util.isBlank ('test') == false);
    test.stopTest();
  }
/*-----------------------------------------------------------------------*/
  static testMethod void testZeroPad () {
    test.startTest();
    System.assert (Util.zeroPad ((Integer)null, 5) == '00000');
    System.assert (Util.zeroPad (1, 5) == '00001');
    System.assert (Util.zeroPad (22, 5) == '00022');
    System.assert (Util.zeroPad (333, 5) == '00333');
    System.assert (Util.zeroPad (4444, 5) == '04444');
    System.assert (Util.zeroPad (55555, 5) == '55555');
    System.assert (Util.zeroPad (666666, 5) == '66666');
    test.stopTest();
  }

/*-----------------------------------------------------------------------*/
  static testMethod void testZeroPadLong () {
    test.startTest();
    Long    testl = null;

    System.assert (Util.zeroPad (testl, 5) == '00000');

    testl = 1;
    System.assert (Util.zeroPad (testl, 5) == '00001');

    testl = 22;
    System.assert (Util.zeroPad (testl, 5) == '00022');

    testl = 333;
    System.assert (Util.zeroPad (testl, 5) == '00333');

    testl = 4444;
    System.assert (Util.zeroPad (testl, 5) == '04444');

    testl = 55555;
    System.assert (Util.zeroPad (testl, 5) == '55555');

    testl = 666666;
    System.assert (Util.zeroPad (testl, 5) == '66666');
    test.stopTest();
  }
/*-----------------------------------------------------------------------*/
 static testMethod void testZeroPadint () {
    test.startTest();
    Integer testi = null;

    System.assert (Util.zeroPad (testi, 5) == '00000');

    testi = 1;
    System.assert (Util.zeroPad (testi, 5) == '00001');
    test.stopTest();
  }
/*-----------------------------------------------------------------------*/
 static testMethod void testZeroPaddecimal () {
    test.startTest();
    Decimal testd = null;

    System.assert (Util.zeroPad (testd, 5) == '00000');

    testd = 1;
    System.assert (Util.zeroPad (testd, 5) == '00001');

    testd = 123456;
    System.assert (Util.zeroPad (testd, 3) == '123');
    test.stopTest();
  }
/*-----------------------------------------------------------------------*/
    static testMethod void testEmptyList () {
        test.startTest();
        System.assert (Util.isEmpty(null) == true);
        System.assert (Util.isEmpty (new List<String> ()));

        List<String>    tests = new String[] {'blah'};
        System.assert (Util.isEmpty (tests) == false);
        test.stopTest();
    }
/*-----------------------------------------------------------------------*/
    static testMethod void testPhoneCleanup () {
        test.startTest();
        System.assert (Util.cleanupPhone('(813) 555-1212') == '8135551212');
        System.assert (Util.cleanupPhone (null) == null);
        System.assert (Util.cleanupPhone('+1.813.555.1212') == '8135551212');
        system.assert( Util.cleanupString('null') == null);
        system.assert( Util.cleanupString('test') == 'test');
        system.assert( Util.cleanupString(' ') == null);
        system.assert( Util.cleanupString(null) == null);
        system.assert ( Util.strFind(' Test ') == 'Test');
        test.stopTest();
    }
/*-----------------------------------------------------------------------*/
    static testMethod void testcleanupPostalCode () {
        test.startTest();
        System.assert (Util.cleanupPostalCode('33773-1000') == '337731000');
        System.assert (Util.cleanupPostalCode('33773') == '33773');
        System.assert (Util.cleanupPostalCode (null) == null);
        System.assert (Util.cleanupPostalCode('K1R 7Y7') == 'K1R 7Y7');
        test.stopTest();
    }   
/*-----------------------------------------------------------------------*/  
    static testMethod void testcleanupInteger () {
        test.startTest();
        Integer testi = null;
        System.assert (Util.cleanupInteger (testi) == 0);
        testi = 0555;
        System.assert (Util.cleanupInteger(testi) == 555);
        test.stopTest();
    }   
/*-----------------------------------------------------------------------*/  
    static testMethod void testcleanupLong () {
        test.startTest();
            Long    testl = null;
        System.assert (Util.cleanupLong (testl) == 0);
        testl = 0055555;
        System.assert (Util.cleanupLong(testl) == 55555);
        test.stopTest();
    }
/*-----------------------------------------------------------------------*/
static testMethod void testcleanupDecimal () {
        test.startTest();
            Decimal testd = null;
        System.assert (Util.cleanupDecimal (testd) == 0);
        testd = 555.55;
        System.assert (Util.cleanupDecimal(testd) == 555.55);
        test.stopTest();
    }
/*-----------------------------------------------------------------------*/  
        static testMethod void testgetRecordType () {
            test.startTest();
            ID Valid_NS_Oppt_Record_Typeid = Util.getRecordType('ZVP_Franchise_Business_Account');
            test.stopTest();
        }
/*-----------------------------------------------------------------------*/      
    static testMethod void testConvert_Country_to_Formated () {
            test.startTest();
            String sr =  Util.Convert_Country_to_Formated('United States');
            system.assert(sr == 'US');
            test.stopTest();
        }
/*-----------------------------------------------------------------------*/      
    static testMethod void testproperFormat () {
            test.startTest();
            String sr =  Util.properFormat('adinarayana RAO kantipudi');
            system.debug(sr);
            system.assert(sr == 'Adinarayana Rao Kantipudi');
            test.stopTest();
        }
/*-----------------------------------------------------------------------*/  
        static testMethod void TestgetUserbyId () {
            test.startTest();
            user u = Util.getUserbyId(UserInfo.getUserId() );
            user u2 = Util.getUserbyEmail(UserInfo.getUserEmail() );
            test.stopTest();
        }
/*-----------------------------------------------------------------------*/  
        static testMethod void TestgetFranbyId () {
             Account f1 = TestFactory.CreateFranchiseAccount('9999');

        
            test.startTest();
            Account a = Util.getFranbyId(f1.id);
            system.debug(a);
            Account a2 = Util.getFranbyExtId('9999');
            system.debug(a2);
            Account a3 = Util.getFranbyExtId('0000009999');
            system.debug(a3);
            test.stopTest();
        }
        
/*-----------------------------------------------------------------------*/  
        static testMethod void TestgetFranbyKey () {
             Account f1 = TestFactory.CreateFranchiseAccount('9999');

        
            test.startTest();

            Account a2 = Util.getFranbyExtId('9999');
            system.debug(a2);
            Account a3 = Util.getFranbyExtId('0000009999');
            system.debug(a3);
            ZVP_Account_Control__c ac3 = Util.getAcctControlbyId(a3.ZVP_Account_Control__c);
            test.stopTest();
        }       
/*-----------------------------------------------------------------------*/  
        static testMethod void TestgetmapUserStaffByKey () {
            Account f1 = TestFactory.CreateFranchiseAccount('9999');
            User CurrentUser = [Select Id from User where id = :UserInfo.getUserId()];
            Test.startTest();

            System.runAs(CurrentUser){
            TestFactory.CreateUserandUserStaff(Util.c_Fran_Rep_Profile , '9999', f1.id, '0001');

            
            ZVP_UserStaff__c us = Util.mapUserStaffByKey('99990001');
            system.debug(us);
            }
            test.stopTest();
        }
/*-----------------------------------------------------------------------*/  
        static testMethod void TestgetUserStaff () {
            Account f1 = TestFactory.CreateFranchiseAccount('9999');

            User CurrentUser = [Select Id from User where id = :UserInfo.getUserId()];
            Test.startTest();

            System.runAs(CurrentUser){
            TestFactory.CreateUserandUserStaff(Util.c_Fran_Rep_Profile ,
                        '9999', f1.id, '0001');

        
    
            
            Map<Id,ZVP_UserStaff__c> usf2 = Util.getUserStaff(UserInfo.getUserId(), f1.id);
            
            system.debug(usf2);
            }

            test.stopTest();
        }
/*-----------------------------------------------------------------------*/  
        static testMethod void TestgetUserStaff_autoNum () {
            
             Account f1 = TestFactory.CreateFranchiseAccount('9999');

            ZVP_Account_Control__c ac = [select id, ZVP_Last_Staff_Number__c
                                     from ZVP_Account_Control__c
                            where ZVP_Account__c = :f1.id ];
            ac.ZVP_Last_Staff_Number__c = 1;
            update ac;

            test.startTest();
            /*
            zvp_UserStaff__c us = (zvp_UserStaff__c)TestFactory.createSObject(new zvp_UserStaff__c());
            us.ZVP_Account__c = f1.id;
            us.ZVP_Account_Control__c = ac.id;
            us.ZVP_Active__c = true;
            insert us;       
            */
            test.stopTest();
        }                                
/*-----------------------------------------------------------------------*/ 
    static testMethod void TestAddBusinessDays () {
             
        
            test.startTest();
            date finaldate = Util.AddBusinessDays(Date.today(),15);
            Boolean b1 = Util.IsSunday(Date.today());
            DateTime dt1 = Util.DatetoDateTime(Date.Today());
            Datetime dt2 = Util.addBusinessDays(system.now(), -1);
            system.debug(finaldate);
            
            test.stopTest();
        }
                
 /*-----------------------------------------------------------------------*/ 
            
public static Valpak__c vp = TestFactory.setValpakConfig();
 
/*-----------------------------------------------------------------------*/ 
  
    Boolean b = Util.isUserCPQ(UserInfo.getUserId());


/*-----------------------------------------------------------------------*/ 
 static testMethod void TestintoString () {
             
        
            test.startTest();
            string s = Util.intToString(20000);
            system.debug(s);
            
            test.stopTest();
        }

    static testMethod void TestingAll () {
         test.startTest();
        id temp = Util.getFranchiseQueueId('0000');
        string tmp = Util.getFranchiseQueueId('0000');
        EmailTemplate  adummy = Util.getEmailtemplateByName('0000');
        List<ZVP_Category_Confidence__c> lstcc = Util.getCatgConfidences();

        ZVP_NAIC__c adummynai = util.getNaicbyExtId('0000');
        ZVP_UserStaff__c usdummy =  Util.mapUserStaffByKey('0000000');
        collaborationgroup dummygro = Util.getChatterGrpbyName('test');
        Account dummyacct = Util.getFranbyExtId('0000');
        string s = util.decimalToString(11234);

        Boolean b2 = Util.isUserCPQ(UserInfo.getUserId());

        EmailTemplate  adummyTemplate = Util.getEmailtemplateByName('Test');

        Util.sendMail( 'vptest@valpak.com',
                'Test Subject ' ,
                'Test Body' );
        test.stopTest();
    }

    static testMethod void TestPickList () {
    Test.StartTest();
        Map<String, String> mapPOs = new Map<String, String>();
        List<String> pv = Util.getPickListValues('ZVP_UserStaff__c', 'ZVP_Staff_Position__c');
    Test.stopTest();
    }

    static testMethod void TestOthers () {
        Test.StartTest();
    Datetime dt =   Util.StringtoDateTime('20200922101213');

    Util.wait(0);
    Util.ShowApexPageError('Test');
    util.isAsyncProcess();
    ZVP_NAIC__c naic =  Util.getNaicbyId(null);
    collaborationgroup chgrp = Util.getChatterGrpbyId(null);
    Map<Id,ZVP_UserStaff__c> usf1 = util.mapUserFranchisesByUser(UserInfo.getUserId());
    ZVP_User_Defaults__c ud = Util.getUserDefaults( null , UserInfo.getUserId());  
    Util.futureLeadReassign(null);
    String s = util.getQueueFranchiseNum(null);
    Group g = util.getGrpbyName('3261-Test')  ;
    EmailTemplate et = Util.getEmailTemplatebyId(null);
    EmailTemplate  et2 = util.getEmailtemplateByDevName('Test');
    string env = util.getServerURL();
    date d2 = util.string_to_Date('08/29/1999');
    date d3 = util.string_to_Date('2025-08-29');
    String s2 = util.upperCase('abcd');
    Set<Id> ids = new Set<id>();
    util.getCommissionPlans(ids);
    List<ZVP_Commission_Component__c> cp = util.getCommissionPlans('test');
    try{
        String s3 = Util.ForceRaiseError('Test');
    }
    catch (Exception e) {}
    
    String s4 = util.getDocumentURL();
    util.sendAlert( 'ZVP_Renewal_Time' , UserInfo.getUserId(), 'Title', 'Body', UserInfo.getUserId());
    Valpak_Pardot_Lead_Source__c ls = Util.getLeadSourceMap('FHP');

    system.debug(Util.getEmailtemplateByName('Test'));

    system.debug(Util.getVariants());

    Test.stopTest();
}
static testMethod void TestIntfControls () {
    Test.StartTest();
    Boolean isActive = Util.getInterfaceisActive('TestKey');
    Boolean isHold = Util.getInterfaceisHold('TestKey');
    Test.stopTest();
}

static testMethod void TestsendMail () {
    Test.StartTest();
   Util.sendMail(UserInfo.getUserEmail() , 'Test', 'Test body');
   Test.stopTest();
}

static testMethod void TestProducts () {
    Test.StartTest();
    Util.getProductbyCode('Test');
    try {
        Util.raiseError('Test','');
    } catch (Exception e) {
        
    }
    Test.stopTest();
 }


static testMethod void TestSplitsIds () {
    Test.StartTest();
    List<Id> sampleIds = new List<Id>();
    for ( User u: [Select Id from User]  ){
        sampleIds.add(u.id);
    }
    Util.CreateSplitLists(sampleIds, 10);
    
    
    system.debug('First:' +  Util.splitIds(sampleIds, 10));
    Test.stopTest();
 }
 
 @isTest
    static void testsplitStrs() {
        Test.StartTest();
        List<String> input = new List<String>{'A', 'B', 'C', 'D', 'E'};
        Integer n = 3;

        List<String> result = Util.splitStrs(input, n);
        Test.stopTest();
    }

    @isTest
    static void testgetEndOfNextMonth() {
        Test.StartTest();

        system.debug(Util.getEndOfNextMonth( Date.today() ));

        Test.stopTest();
    }
    }