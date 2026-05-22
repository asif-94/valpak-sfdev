@IsTest
private class sfRest_FranchiseNTADefinitions_IntfTest {
    @TestSetup
    static void setup() {
        Test.startTest();
        Account franchiseAccount = TestFactory.CreateFranchiseAccount('9999');
        ZVP_FranchiseNTA__c fn1 = TestFactory.CreateFranchsieNTA(franchiseAccount, 'ZAA', true);
        ZVP_FranchiseNTA__c fn2 = TestFactory.CreateFranchsieNTA(franchiseAccount, 'ZAB', true);

        List<ZVP_Job__c> jobs = CPQ_TestUtils.createJobsWithNtas(franchiseAccount, 3, Date.today(),666666);
        List<ZVP_JobNTA__c> ntas = CPQ_TestUtils.createZVPJobNTAs(jobs);
        
        ZVP_Zip_Code__c z1 = new ZVP_Zip_Code__c(); 
        z1.Name = '33761';
        z1.ZVP_State__c = 'FL';
        Z1.ZVP_City__c = 'Largo';
        z1.ZVP_Franchise__c = franchiseAccount.id;
        insert z1;

        Test.stopTest();
    }
    static testMethod void FranNTADefTest() {

        Test.startTest();

        sfRest_FranchiseNTADefinitions_Interface.FranchiseNTADef intfdata = new sfRest_FranchiseNTADefinitions_Interface.FranchiseNTADef();
        intfdata.franNtas = new List<sfRest_FranchiseNTADefinitions_Interface.franNTAdata>();
        intfdata.franNtaRoutes = new List<sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata>();

        sfRest_FranchiseNTADefinitions_Interface.franNTAdata nta1 = new sfRest_FranchiseNTADefinitions_Interface.franNTAdata();
        nta1.FRANCHISE = '0000009999';
        nta1.NTA = 'AK';
        nta1.NTA_STATUS = 'A';
        nta1.PRIM_ZIPCD = '33731';
        nta1.NTA_NAME = 'Test AK Largo';
        nta1.LONGITUDE_X = 0.6758;
        nta1.LATITUDE_Y = 44.0012133;
        intfdata.franNtas.add(nta1);
        sfRest_FranchiseNTADefinitions_Interface.franNTAdata nta2 = new sfRest_FranchiseNTADefinitions_Interface.franNTAdata();
        nta2.FRANCHISE = '0000009999';
        nta2.NTA = 'CK';
        nta2.NTA_STATUS = 'A';
        nta2.PRIM_ZIPCD = '33761';
        nta2.NTA_NAME = 'Test CK';
        nta2.SCF_TYPE = '';
        intfdata.franNtas.add(nta2);
        sfRest_FranchiseNTADefinitions_Interface.franNTAdata nta3 = new sfRest_FranchiseNTADefinitions_Interface.franNTAdata();
        nta3.FRANCHISE = '0000009999';
        nta3.NTA = 'AK1';
        nta3.NTA_STATUS = 'A';
        nta3.PRIM_ZIPCD = '33761';
        nta3.NTA_NAME = 'Test AK 1';
        nta3.SCF_TYPE = '';
        nta3.PARENT_NTA = 'AK';
        intfdata.franNtas.add(nta3);        
        sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata ntaR2 = new sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata();
        ntaR2.FRANCHISE = '0000009999';
        ntaR2.NTA = 'CK';
        ntaR2.ZIP_CODE = '33111';
        ntaR2.CARRIER_RT = 'R01';
        ntaR2.CARR_COUNT = 5467;
        intfdata.franNtaRoutes.add(ntaR2);
        // Route w/o NTA
        sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata ntaR3 = new sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata();
        ntaR3.FRANCHISE = '0000009999';
        ntaR3.NTA = 'ZZZ';
        ntaR3.ZIP_CODE = '33761';
        ntaR3.CARRIER_RT = 'R01';
        ntaR3.CARR_COUNT = 5467;
        intfdata.franNtaRoutes.add(ntaR3);

        System.debug(
        sfRest_FranchiseNTADefinitions_Interface.IntfPost('0000009999', intfdata));

        Test.stopTest();
    }

    static testMethod void FranNTADefChange() {

        Test.startTest();

        sfRest_FranchiseNTADefinitions_Interface.FranchiseNTADef intfdata = new sfRest_FranchiseNTADefinitions_Interface.FranchiseNTADef();
        intfdata.franNtas = new List<sfRest_FranchiseNTADefinitions_Interface.franNTAdata>();
        intfdata.franNtaRoutes = new List<sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata>();

        for( ZVP_FranchiseNTA__c fn: [select Id, Name, ZVP_NTA__c, ZVP_NTA_Name__c
                from ZVP_FranchiseNTA__c] ){
            sfRest_FranchiseNTADefinitions_Interface.franNTAdata nta1 = new sfRest_FranchiseNTADefinitions_Interface.franNTAdata();
            nta1.FRANCHISE = '0000009999';
            nta1.NTA = fn.ZVP_NTA__c;
            nta1.NTA_NAME = fn.ZVP_NTA_Name__c + 'Test Case';
            intfdata.franNtas.add(nta1);
        }
 
        for ( ZVP_Franchise_NTA_Route__c fnr: [Select id, Name, ZVP_FranchiseNTA__r.ZVP_NTA__c,
                        ZVP_ZIP_Code__c,ZVP_Carrier_Route__c
            from ZVP_Franchise_NTA_Route__c]){
            sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata ntaR2 = new sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata();
            ntaR2.FRANCHISE = '0000009999';
            ntaR2.NTA = fnr.ZVP_FranchiseNTA__r.ZVP_NTA__c;
            ntaR2.ZIP_CODE = fnr.ZVP_ZIP_Code__c;
            ntaR2.CARRIER_RT = fnr.ZVP_Carrier_Route__c;
            ntaR2.CARR_COUNT = 5467;
            intfdata.franNtaRoutes.add(ntaR2);
        }

        System.debug(
        sfRest_FranchiseNTADefinitions_Interface.IntfPost('0000009999', intfdata));

        Test.stopTest();
}
/*
static testMethod void FranNTADefInvalidFran() {
    sfRest_FranchiseNTADefinitions_Interface.FranchiseNTADef intfdata = new sfRest_FranchiseNTADefinitions_Interface.FranchiseNTADef();
        intfdata.franNtas = new List<sfRest_FranchiseNTADefinitions_Interface.franNTAdata>();
        intfdata.franNtaRoutes = new List<sfRest_FranchiseNTADefinitions_Interface.franNTARoutedata>();

Test.startTest();
System.debug(
        sfRest_FranchiseNTADefinitions_Interface.IntfPost('1111', intfdata));

Test.stopTest();
}

*/
    }