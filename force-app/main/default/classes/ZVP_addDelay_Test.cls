@IsTest
private class  ZVP_addDelay_Test {
    @TestSetup
    static void setup() {
        Test.startTest();

        Test.StopTest();
    }
    @IsTest
    static void testBehavior(){
        Test.startTest();
            List<ZVP_addDelay.Requests> reqs = new List<ZVP_addDelay.Requests>();
            ZVP_addDelay.Requests r = new ZVP_addDelay.Requests();
            r.numberofSecondsDelay = 1;
            reqs.add(r);
            ZVP_addDelay.execute(reqs);
        Test.StopTest();
    }
}