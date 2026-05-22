@isTest
public  class TaxCalculatorTest{
 
    // @TestSetup
    // static void setup() {
    //     System.debug('setup');
      
    // } 

    @IsTest
    public static void testSingleGeoCode() {
        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('TaxCalculator_MockSingleGeoCode'); 
        mock.setStatusCode(200);
        mock.setHeader('Content-Type', 'application/json');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
       // TaxCalculator.call_singlegeoCode('US', 'OverLand Park', 'KS', '66204');
        string returnData = TaxCalculator.call_singlegeoCode('US', 'OverLand Park', 'KS', '66204');

        Test.stopTest();
            
        system.debug('geocode - ' + returnData);
       // system.assert.isNotNull(geocode)
        
    }
    @IsTest
    public static void testSingleGeoCode_Fail() {
        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('TaxCalculator_MockSingleGeoCode');
        // set fail
        mock.setStatusCode(500);

        mock.setHeader('Content-Type', 'application/json');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        string returnData = TaxCalculator.call_singlegeoCode('US', 'OverLand Park', 'KS', '66204');

        Test.stopTest();

        System.assertEquals('', returnData);       
    }
    
    @IsTest
    public static void testCall_TaxDoc_Empty() {
        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('TaxCalculator_MockReturnTaxDoc');
        mock.setStatusCode(200);
        mock.setHeader('Content-Type', 'application/json');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();

        // just code coverage
        TaxCalculator.call_TaxDoc();
          
        Test.stopTest();
    }

    @IsTest
    public static void testCall_TaxDoc_Empty_Fail() {
        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('TaxCalculator_MockReturnTaxDoc');
        mock.setStatusCode(500);
        mock.setHeader('Content-Type', 'application/json');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();

        // just code coverage
        TaxCalculator.call_TaxDoc();
                
        Test.stopTest();

        //string jsonDataRet = JSON.serialize(tdr);
       // System.assertNotEquals('', jsonDataRet);
    }

    @IsTest
    public static void testCall_TaxDoc_Success() {
        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('TaxCalculator_MockReturnTaxDoc');
        mock.setStatusCode(200);
        mock.setHeader('Content-Type', 'application/json');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        TaxCalculator.taxDoc td = TaxCalculator.Get_TaxDoc();
        //call with values
        TaxCalculator.TaxDocRslt tdr  = TaxCalculator.call_TaxDoc(td);
        Test.stopTest();

        string jsonDataRet = JSON.serialize(tdr);
        System.debug('Tax Call Return Json Data:' + jsonDataRet );
        System.assertNotEquals('', jsonDataRet);
    }

    @IsTest
    public static void testCall_TaxDoc_Fail() {
        StaticResourceCalloutMock mock = new StaticResourceCalloutMock();
        mock.setStaticResource('TaxCalculator_MockReturnTaxDoc');
        mock.setStatusCode(500);
        mock.setHeader('Content-Type', 'application/json');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();       
        // call with value
        TaxCalculator.taxDoc td = TaxCalculator.Get_TaxDoc();
        TaxCalculator.TaxDocRslt tdr  = TaxCalculator.call_TaxDoc(td);
        Test.stopTest();

        string jsonDataRet = JSON.serialize(tdr);
        System.debug('Tax Call Return Json Data:' + jsonDataRet );
        system.assertEquals(500, tdr.taxCallErrorCode);
  
       //system.Debug(returnData);
    }

}