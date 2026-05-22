@IsTest
private class ValpakInterfaceControlsTest {

    @TestSetup
    static void setup() {
        System.debug('setup');
        Test.startTest();
        
        Test.stopTest();
    }

    @IsTest
    static void testBehavior(){
        Test.startTest();

        List<String> intfkeys = new List<String>();
        intfkeys.add('SF_VPO_Worklist_Order_Interface');
        ValpakInterfaceControls.getInterfaceisActive(intfkeys);
        Test.stopTest();
    }
}