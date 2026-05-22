@isTest
private class Test_sfRest_GraphicStatusInterface {
Public Static Account f1 = TestFactory.CreateFranchiseAccount('9999');
Public Static Account c1 = TestFactory.CreateFranchiseProspectAccount(f1, true);
    static testMethod void myUnitTest1() {
      
      List<sfRest_GraphicStatusInterface.OrderStatus> osin = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      List<sfRest_GraphicStatusInterface.OrderStatus> osout = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      
      sfRest_GraphicStatusInterface.OrderStatus os = new sfRest_GraphicStatusInterface.OrderStatus();
      
      os.GraphicBatch = '9999012345';
      os.AdvertiserExtId = c1.zvp_external_ID__c;
      osin.add(os);
      osout = sfRest_GraphicStatusInterface.IntfPost(osin);  
    }
    static testMethod void myUnitTest2() {

      List<sfRest_GraphicStatusInterface.OrderStatus> osin = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      List<sfRest_GraphicStatusInterface.OrderStatus> osout = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      
      sfRest_GraphicStatusInterface.OrderStatus os = new sfRest_GraphicStatusInterface.OrderStatus();
      
      os.GraphicBatch = '9999012346';
        // No Franchise Client
      osin.add(os);
      osout = sfRest_GraphicStatusInterface.IntfPost(osin);  
    }  
    
    static testMethod void myUnitTest3() {
      
      List<sfRest_GraphicStatusInterface.OrderStatus> osin = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      List<sfRest_GraphicStatusInterface.OrderStatus> osout = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      
      c1.type = 'Client';
      c1.zvp_external_ID__c = '99990123';
      update c1;
      
      sfRest_GraphicStatusInterface.OrderStatus os = new sfRest_GraphicStatusInterface.OrderStatus();
      
      os.GraphicBatch = '9999012347';
      os.Print_Hold = 'Y';
      os.VersionDescription = 'Test Ad Ver1';
      os.AdvertiserExtId = c1.zvp_external_ID__c;
      osin.add(os);
      osout = sfRest_GraphicStatusInterface.IntfPost(osin);
      
            sfRest_GraphicStatusInterface.OrderStatus os2 = new sfRest_GraphicStatusInterface.OrderStatus();
      
      os2.GraphicBatch = '9999012348';
      os2.Print_Hold = 'Y';
      os2.ParentOrderID = '9999012347';
      os2.VersionDescription = 'Test Ad Ver2';
      os2.AdvertiserExtId = c1.zvp_external_ID__c;
      
        osin.add(os2);
      osout = sfRest_GraphicStatusInterface.IntfPost(osin);   // Call 2nd Time to Update 
    }    
    
    static testMethod void myMultiClient() {

      List<sfRest_GraphicStatusInterface.OrderStatus> osin = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      List<sfRest_GraphicStatusInterface.OrderStatus> osout = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      
      Account c2 = TestFactory.CreateFranchiseProspectAccount(f1, false);
      c2.type = 'Client';
      c2.Name = 'Multi-Client Test 111';
      c2.ZVP_Email__c = 'multiClient@yaya.com';
      c2.zvp_external_ID__c = '99990129';
      insert c2;
      
      sfRest_GraphicStatusInterface.OrderStatus os = new sfRest_GraphicStatusInterface.OrderStatus();
      
      os.GraphicBatch = '9999012347';
      os.ClientSequence = 1;
      os.Print_Hold = 'Y';
      os.VersionDescription = 'Test Ad Ver1';
      os.AdvertiserExtId = c1.zvp_external_ID__c;
      osin.add(os);
      
      
      sfRest_GraphicStatusInterface.OrderStatus os2 = new sfRest_GraphicStatusInterface.OrderStatus();
      
      os2.GraphicBatch = '9999012348';
      os2.ClientSequence = 2;
      os2.Print_Hold = 'Y';
      os2.VersionDescription = 'Test Ad Ver2';
      os2.AdvertiserExtId = c2.zvp_external_ID__c;
      osin.add(os2);

      osout = sfRest_GraphicStatusInterface.IntfPost(osin);   // Call 2 Records
    } 
    static testMethod void mymdcOrderTest() {
      
      List<sfRest_GraphicStatusInterface.OrderStatus> osin = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      List<sfRest_GraphicStatusInterface.OrderStatus> osout = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      
      sfRest_GraphicStatusInterface.OrderStatus os = new sfRest_GraphicStatusInterface.OrderStatus();
      
      case cas = new Case();
      cas.accountid = c1.id;
      cas.Subject = 'Test Case 1';
      cas.RecordTypeId = util.getRecordType('ZVP_AD_Request_Record_Type');
      cas.ZVP_External_Graphic_ID__c = '123456';
      insert cas;

      os.GraphicBatch = '9999012345';
      os.AdvertiserExtId = c1.zvp_external_ID__c;
      os.ClientSequence = 1;
      os.GraphicReference = '123456';
      osin.add(os);
      osout = sfRest_GraphicStatusInterface.IntfPost(osin);  
      
    }
    static testMethod void myGraphicUpd() {

      List<sfRest_GraphicStatusInterface.OrderStatus> osin = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      List<sfRest_GraphicStatusInterface.OrderStatus> osout = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      
      
      sfRest_GraphicStatusInterface.OrderStatus os = new sfRest_GraphicStatusInterface.OrderStatus();
      
      os.GraphicBatch = '9999012347';
      os.ClientSequence = 1;
      os.Print_Hold = 'Y';
      os.VersionDescription = 'Test Ad Ver1';
      os.AdvertiserExtId = c1.zvp_external_ID__c;
      os.GraphicStatus = 'RFO';
      os.GraphicUrl = 'Test Url';
      osin.add(os);
      
      
      sfRest_GraphicStatusInterface.OrderStatus os2 = new sfRest_GraphicStatusInterface.OrderStatus();
      
      // Send Same record - to Catch Duplicates
      os2.GraphicBatch = '9999012347';
      os2.ClientSequence = 1;
      os2.Print_Hold = 'Y';
      os2.VersionDescription = 'Test Ad Ver2';
      os2.AdvertiserExtId = c1.zvp_external_ID__c;
      os2.GraphicStatus = 'RFO';
      os2.GraphicUrl = 'Test Url';
      osin.add(os2);

      osout = sfRest_GraphicStatusInterface.IntfPost(osin);   // Call 2 Records
    } 

    static testMethod void myRefGraphic() {
      
      List<sfRest_GraphicStatusInterface.OrderStatus> osin = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      List<sfRest_GraphicStatusInterface.OrderStatus> osout = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      
      c1.type = 'Client';
      c1.zvp_external_ID__c = '99990123';
      update c1;
      
      sfRest_GraphicStatusInterface.OrderStatus os = new sfRest_GraphicStatusInterface.OrderStatus();
      
      os.GraphicBatch = '9999012347';
      os.Print_Hold = 'Y';
      os.VersionDescription = 'Test Ad Ver1';
      os.AdvertiserExtId = c1.zvp_external_ID__c;
      osin.add(os);
      osout = sfRest_GraphicStatusInterface.IntfPost(osin);
      
            sfRest_GraphicStatusInterface.OrderStatus os2 = new sfRest_GraphicStatusInterface.OrderStatus();
      
      os2.GraphicBatch = '9999012348';
      os2.Print_Hold = 'Y';
      os2.GraphicReference = '9999012347';  // Ref Ad
      os2.VersionDescription = 'Test Ad Ver2';
      os2.AdvertiserExtId = c1.zvp_external_ID__c;
      
        osin.add(os2);
      osout = sfRest_GraphicStatusInterface.IntfPost(osin);   // Call 2nd Time to Update 
    }   
    static testMethod void myslhDVFields() {
      
      List<sfRest_GraphicStatusInterface.OrderStatus> osin = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      List<sfRest_GraphicStatusInterface.OrderStatus> osout = New List<sfRest_GraphicStatusInterface.OrderStatus>();
      
      sfRest_GraphicStatusInterface.OrderStatus os = new sfRest_GraphicStatusInterface.OrderStatus();
      
      ZVP_Sales_Line_Header__c slh = new ZVP_Sales_Line_Header__c();
      slh.ZVP_Franchise__c = f1.id;
      slh.ZVP_Short_Name__c = 'Test1';
      insert slh;

      ZVP_Distribution_Version__c dv = new ZVP_Distribution_Version__c();
      dv.ZVP_Sales_Line_Header__c = slh.id;
      dv.ZVP_Short_Name__c = 'Test DV1';
      insert dv;

      os.GraphicBatch = '9999012345';
      os.AdvertiserExtId = c1.zvp_external_ID__c;
      os.SalesLineHeaderId = slh.id;
      os.DistVersionId = dv.id;

      osin.add(os);
      osout = sfRest_GraphicStatusInterface.IntfPost(osin);  
    }
}