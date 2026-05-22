@isTest
public class QuoteOrderLocationsControllerTest {
    @TestSetup
    static void setup() {
        CPQ_TestUtils.TestData ClptestData = new  CPQ_TestUtils.TestData('Clipper');
        Test.startTest();

        ClptestData.createQuoteData();
        Test.stopTest();

        Account acct = ClptestData.account;
        Account franAcct = ClptestData.franchiseAccount;

        //add sales line headers
        list<ZVP_Sales_Line_Header__c> slhList = new list<ZVP_Sales_Line_Header__c>();

        list<SBQQ__QuoteLine__c> qlccoList = new list<SBQQ__QuoteLine__c>([SELECT SBQQ__RequiredBy__c 
                                                                            FROM SBQQ__QuoteLine__c
                                                                            WHERE SBQQ__ProductCode__c IN ('CL-CCODEAL', 'CL-CC') 
                                                                            ]);

       set<Id> reqId = new set<Id>();
       for(SBQQ__QuoteLine__c cql : qlccoList){
            reqId.add(cql.SBQQ__RequiredBy__c );
       }                                                                     

        list<SBQQ__QuoteLine__c> qlList = new list<SBQQ__QuoteLine__c>([SELECT Id, ZVP_Sales_Line_Header__c 
                                                                        FROM SBQQ__QuoteLine__c 
                                                                        WHERE  ZVP_Sales_Line_Header__c = null
                                                                        AND Id IN: reqId
                                                                        ]);

        for(SBQQ__QuoteLine__c ql : qlList ){
            system.debug('ql : ' + ql.Id);
            ZVP_Sales_Line_Header__c zVPSalesLineHeader = new ZVP_Sales_Line_Header__c();
            zVPSalesLineHeader.ZVP_Franchise__c = franAcct.Id;
            zVPSalesLineHeader.ZVP_Multi_Client_Flag__c = false;
            zVPSalesLineHeader.ZVP_Short_Name__c = 'SLH Name';
            slhList.add(zVPSalesLineHeader);
        }
        system.debug('slhList: ' + slhList.size());
        insert slhList;

        integer i = 0;
        for(SBQQ__QuoteLine__c ql2 : qlList){
            ql2.ZVP_Sales_Line_Header__c = slhList[i].Id;
            i++;
        }

        SBQQ.TriggerControl.disable();
        update qlList;
        SBQQ.TriggerControl.enable();


        //create locations
        list<Schema.Location> locLst = new list<Schema.Location>();
        Schema.Location loc = new Schema.Location();
        loc.Name = 'TestLocation';
        loc.LocationType = 'Store';
        loc.ZVP_Status__c = 'Active';
        locLst.add(loc);
        
        Schema.Location loc2 = new Schema.Location();
        loc2.Name = 'TestLocation2';
        loc2.LocationType = 'Store';
        loc2.ZVP_Status__c = 'Active';
        locLst.add(loc2);

        insert locLst;

        list<Schema.Address> addList = new list<Schema.Address>();
        Schema.Address ads = new Schema.Address();
        ads.LocationType = 'Store';
        ads.Street = '123 Sesame St';
        ads.City = 'Test City';
        ads.State = 'FL';
        ads.PostalCode = '33764';
        ads.Country = 'US';
        ads.ParentId = locLst[0].Id;
        addList.add(ads);

        Schema.Address ads2 = new Schema.Address();
        ads2.LocationType = 'Store';
        ads2.Street = '123 Sesame St';
        ads2.City = 'Test City';
        ads2.State = 'FL';
        ads2.PostalCode = '33764';
        ads2.Country = 'US';
        ads2.ParentId = locLst[1].Id;
        addList.add(ads2);
        insert addList;
/*
        list<Schema.Location> locatList = new list<Schema.Location>([SELECT Id, VisitorAddressId FROM Location]);
        integer j = 0;
        for(Schema.Location locat : locatList){
            locat.VisitorAddressId = addList[j].Id;
            j++;
        }
        update locatList;
        */
        integer j = 0;
        for(Schema.Location locat : locLst){
            locat.VisitorAddressId = addList[j].Id;
            j++;
        }
        update locLst;

        list<AssociatedLocation> asLocLst = new list<AssociatedLocation>();
        AssociatedLocation asLoc = new AssociatedLocation();
        asLoc.ParentRecordId = acct.Id;
        asLoc.LocationId = locLst[0].Id;
        asLocLst.add(asLoc);

        AssociatedLocation asLoc2 = new AssociatedLocation();
        asLoc2.ParentRecordId = acct.Id;
        asLoc2.LocationId = locLst[1].Id;
        asLocLst.add(asLoc2);

        insert asLocLst;
    } 

    @IsTest
    public static void testUpdateQuoteLocationBased(){
        SBQQ__Quote__c qt = [SELECT Id, ZVP_Location_Based_Deal__c FROM SBQQ__Quote__c LIMIT 1];

        Boolean locBased = !qt.ZVP_Location_Based_Deal__c;
        SBQQ__Quote__c updatedQt = QuoteOrderLocationsController.updateQuoteLocationBased(qt.Id, locBased);


        System.assertEquals(locBased, updatedQt.ZVP_Location_Based_Deal__c);
    }

    @IsTest
    public static void testGetQuoteLineOptions(){
        SBQQ__Quote__c qt = [SELECT Id, ZVP_Location_Based_Deal__c FROM SBQQ__Quote__c LIMIT 1];

        list<QuoteOrderLocationsController.quoteLineOption> qloList = QuoteOrderLocationsController.getQuoteLineOptions(qt.Id);
        system.debug('qloList.size(): ' + qloList.size());
        System.assert(qloList.size()>0);
    }


    @IsTest
    public static void testGetAvailableLocations(){
        SBQQ__Quote__c qt = [SELECT Id, ZVP_Location_Based_Deal__c FROM SBQQ__Quote__c LIMIT 1];

        List<AssociatedLocation> asLocList = QuoteOrderLocationsController.getAvailableLocations(qt.Id);

        system.debug('asLocList.size(): ' + asLocList.size());
        System.assert(asLocList.size()>0);


    }

    @IsTest
    public static void testOrderLocations(){
        
        SBQQ__Quote__c qt = [SELECT Id, ZVP_Location_Based_Deal__c FROM SBQQ__Quote__c LIMIT 1];
        list<SBQQ__QuoteLine__c> quoteLines = new list<SBQQ__QuoteLine__c>([SELECT Id, SBQQ__ProductCode__c, SBQQ__StartDate__c, SBQQ__Number__c, SBQQ__Quantity__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, SBQQ__EffectiveQuantity__c
                                                                        FROM SBQQ__QuoteLine__c 
                                                                        WHERE SBQQ__Quote__c =: qt.Id
                                                                        AND SBQQ__ProductCode__c IN ('CL-CCODEAL', 'CL-CC')]);

        
        list<schema.location> locList = [SELECT Id FROM Location];
        string slh = 'CCO Deal';
        list<string> selectedRecords = new list<string>();
        selectedRecords.add((string)locList[0].Id);
        boolean useSameAddress = false;

        List<QuoteOrderLocationsController.errorData> results = QuoteOrderLocationsController.updateOrderLocations(slh, selectedRecords, qt.Id, useSameAddress);

        List<QuoteOrderLocationsController.quoteLineLocation> ordLoc = QuoteOrderLocationsController.getExistingOrderLocations(qt.Id);
        system.debug('existing ord loc size: ' + ordLoc.size());
        system.assert(ordLoc.size()>0);

        selectedRecords.clear();
        selectedRecords.add((string)locList[1].Id);

        List<QuoteOrderLocationsController.errorData> results2 = QuoteOrderLocationsController.updateOrderLocations(slh, selectedRecords, qt.Id, useSameAddress);

        List<QuoteOrderLocationsController.quoteLineLocation> ordLoc2 = QuoteOrderLocationsController.getExistingOrderLocations(qt.Id);
        system.debug('existing ord loc size: ' + ordLoc2.size());
        system.assert(ordLoc2.size()>0);
    }




    }