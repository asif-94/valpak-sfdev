public with sharing class QuoteOrderLocationsController {
 

    @AuraEnabled
    public static SBQQ__Quote__c updateQuoteLocationBased(Id quoteId, Boolean locationBased){
        system.debug('quoteId: ' + quoteId);
        system.debug('locationBased: ' + locationBased);
        SBQQ__Quote__c  qt = [SELECT Id, SBQQ__Status__c, ZVP_Location_Based_Deal__c FROM SBQQ__Quote__c WHERE Id =:quoteId];
        if(qt.ZVP_Location_Based_Deal__c <> locationBased){
            qt.ZVP_Location_Based_Deal__c = locationBased;
            update qt;
            system.debug('update quote flag');
        }

      return qt;
    }

    @AuraEnabled(cacheable=true)
    public static list<quoteLineOption> getQuoteLineOptions(Id quoteId){
        system.debug('getQuoteLineOptions');
        list<SBQQ__QuoteLine__c> quoteLines = new list<SBQQ__QuoteLine__c>([SELECT Id, SBQQ__ProductCode__c, SBQQ__StartDate__c, SBQQ__Number__c, SBQQ__Quantity__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, SBQQ__EffectiveQuantity__c
                                                                        FROM SBQQ__QuoteLine__c 
                                                                        WHERE SBQQ__Quote__c =: quoteId
                                                                        AND SBQQ__ProductCode__c IN ('CL-CCODEAL', 'CL-CC')
                                                                        AND SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null
                                                                        ORDER BY SBQQ__ProductCode__c DESC, SBQQ__StartDate__c]);
     
        map<string, quoteLineOption> slhQLOMap = new map<string, quoteLineOption>();
        list<quoteLineOption> optList = new list<quoteLineOption>();

        Boolean effectiveCCO = false;
        for(SBQQ__QuoteLine__c ql : quoteLines){
            quoteLineOption opt = new quoteLineOption();
            if(ql.SBQQ__ProductCode__c == 'CL-CCODEAL') {
                opt.details = 'CCO Deal';
                opt.slhId = 'CCO Deal';
                //for eff qty just need 0 or 1 if at least one CCO bundle has eff qty. update logic will handle later
                if(ql.SBQQ__EffectiveQuantity__c <> 0){
                    opt.effQty = 1;
                    effectiveCCO = true;
                } else {
                    opt.effQty = 0;
                }

                //if there is at least one CCO with effective qty, then set should include effQty = 1
                if(effectiveCCO && opt.effQty == 1){
                    slhQLOMap.put(opt.slhId, opt);
                } else if(!effectiveCCO && opt.effQty == 0){
                    slhQLOMap.put(opt.slhId, opt);
                }

            } else{
                opt.details = ql.SBQQ__Number__c + ': Client Copies - ' + ql.SBQQ__StartDate__c.month() + '/' + ql.SBQQ__StartDate__c.day()+ '/' + ql.SBQQ__StartDate__c.year();
                opt.slhId = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
                if(ql.SBQQ__EffectiveQuantity__c == 0.00){
                    opt.effQty = 0;
                } else{
                    opt.effQty = ql.SBQQ__EffectiveQuantity__c;
                }
                slhQLOMap.put(opt.slhId, opt);
            }
            
        }
        
        //testing
        for(quoteLineOption qlo : slhQLOMap.values()){
            system.debug('qlo: ' + qlo);
        }

        optList.addAll(slhQLOMap.values());
        return optList;
    }
    

    @AuraEnabled(cacheable=true)
    public static list<AssociatedLocation> getAvailableLocations(Id quoteId){
        Set<Id> acctstoProcess = new Set<Id>();
        system.debug('getAvailableLocations called');
        system.debug('quoteId: ' + quoteId);
        acctstoProcess = CPQ_Utils.getIdSetFromList([SELECT SBQQ__Account__c FROM SBQQ__Quote__c WHERE Id = :quoteId], 'SBQQ__Account__c' );
        List<AssociatedLocation> assocLocList = new list<AssociatedLocation>([SELECT Id, LocationId, Location.Name, Location.VisitorAddress.ZVP_is_Good_Address__c,Location.VisitorAddress.Street, Location.VisitorAddress.City, Location.VisitorAddress.State, Location.VisitorAddress.PostalCode, Location.ZVP_Status__c
        FROM AssociatedLocation 
        WHERE ParentRecordId IN :acctstoProcess]);
        system.debug('locations count: ' + assocLocList.size());
        if ( assocLocList.size() == 0){  // No Locations Call Auto Create Locations
            QuoteLineTriggerHandler.createDefaultLoc(acctstoProcess);   // Call to Create Locations
        }
        return assocLocList;
    }

    @AuraEnabled(cacheable=true)
    public static List<quoteLineLocation> getExistingOrderLocations(Id quoteId){
        system.debug('getExistingOrderLocations called');
        list<quoteLineLocation> qlLocList = new list<quoteLineLocation>();

        list<SBQQ__QuoteLine__c> quoteLines = new list<SBQQ__QuoteLine__c>([
            SELECT Id, SBQQ__ProductCode__c, SBQQ__StartDate__c, SBQQ__Number__c, SBQQ__Quantity__c, 
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, SBQQ__EffectiveQuantity__c, SBQQ__Product__r.Name
            FROM SBQQ__QuoteLine__c 
            WHERE SBQQ__Quote__c =: quoteId
            AND SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null
            AND SBQQ__ProductCode__c IN ('CL-CCODEAL', 'CL-CC')]);
        
        set<Id> slhIds = new set<Id>();
        for(SBQQ__QuoteLine__c ql : quoteLines){
            slhIds.add(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
        }

        List<ZVP_Order_Location__c> locList = new list<ZVP_Order_Location__c>([
            SELECT Id, ZVP_Sales_Line_Header__c, ZVP_Location__c, ZVP_Location__r.Name, ZVP_Location__r.VisitorAddress.Street, ZVP_Location__r.VisitorAddress.City, ZVP_Location__r.VisitorAddress.State, ZVP_Location__r.VisitorAddress.PostalCode, ZVP_Location__r.ZVP_Status__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c 
            FROM ZVP_Order_Location__c 
            WHERE ZVP_Sales_Line_Header__c IN :slhIds
            AND ZVP_Pending_Delete__c = FALSE
        ]);

        map<Id, list<ZVP_Order_Location__c>> slhOrdLocMap = new map<Id, list<ZVP_Order_Location__c>>();
        for(ZVP_Order_Location__c  ol : locList){
            list<ZVP_Order_Location__c> ordLocList = new list<ZVP_Order_Location__c>();
            if(slhOrdLocMap.containsKey(ol.ZVP_Sales_Line_Header__c)){
                ordLocList = slhOrdLocMap.get(ol.ZVP_Sales_Line_Header__c);
            }
            ordLocList.add(ol);
            slhOrdLocMap.put(ol.ZVP_Sales_Line_Header__c, ordLocList);
        }


        for(SBQQ__QuoteLine__c ql : quoteLines){
            if(!slhOrdLocMap.containsKey(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c ) ) continue; //no existing order locations
            
            for(ZVP_Order_Location__c ordLoc : slhOrdLocMap.get(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c ) ){
                quoteLineLocation qll = new quoteLineLocation();
                qll.qlDetails = ql.SBQQ__Number__c + ': ' + ql.SBQQ__Product__r.Name + ' - ' + ql.SBQQ__StartDate__c.month() + '/' + ql.SBQQ__StartDate__c.day()+ '/' + ql.SBQQ__StartDate__c.year();
                system.debug('quoteLine details: ' + qll.qlDetails);
                qll.slhId = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
                qll.ProductCode = ql.SBQQ__ProductCode__c;
                qll.slhLocKey = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c + '-' + ordLoc.ZVP_Location__c; 
                qll.LocationId = ordLoc.ZVP_Location__c; 
                qll.LocationName = ordLoc.ZVP_Location__r.Name;
                qll.AddressStreet = ordLoc.ZVP_Location__r.VisitorAddress.Street;
                qll.AddressCity = ordLoc.ZVP_Location__r.VisitorAddress.City;
                qll.AddressState = ordLoc.ZVP_Location__r.VisitorAddress.State;
                qll.AddressZip = ordLoc.ZVP_Location__r.VisitorAddress.PostalCode;
                qll.AddressStatus = ordLoc.ZVP_Location__r.ZVP_Status__c;
                qll.PendingDelete = ordLoc.ZVP_Pending_Delete__c;
                qll.PendingAdd = ordLoc.ZVP_Pending_Add__c;
                qlLocList.add(qll);  
            }
        }
        

        system.debug('qlLocList size: ' + qlLocList.size());
        return qlLocList;
    }

    //upsert order locations 
    //CCO get same locations for all SLH
    @AuraEnabled
    public static List<errorData> updateOrderLocations(string slhId, list<string> selectedRecords, Id quoteId, Boolean useSameAddress){
        //selected records list will be location Ids
        system.debug('useSameAddress: ' + useSameAddress);

        List<errorData> failedUpdateList = new List<errorData>();

        SBQQ__Quote__c qt = [SELECT Id, SBQQ__Status__c, SBQQ__Type__c
                            FROM SBQQ__Quote__c 
                            WHERE Id = :quoteId];

        set<string> slhIds = new set<string>();
        if(slhId=='CCO Deal'){
            for(SBQQ__QuoteLine__c ql : [SELECT Id, SBQQ__ProductCode__c, SBQQ__StartDate__c, SBQQ__Number__c, SBQQ__Quantity__c, 
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, SBQQ__EffectiveQuantity__c, SBQQ__Product__r.Name
            FROM SBQQ__QuoteLine__c 
            WHERE SBQQ__Quote__c =: quoteId
            AND SBQQ__ProductCode__c = 'CL-CCODEAL'
            AND SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null
            AND SBQQ__EffectiveQuantity__c <> 0]){
                system.debug('CCO SLH: ' + ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                slhIds.add(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
            }
        } else if(useSameAddress){
            for(SBQQ__QuoteLine__c ql : [SELECT Id, SBQQ__ProductCode__c, SBQQ__StartDate__c, SBQQ__Number__c, SBQQ__Quantity__c, 
            SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, SBQQ__EffectiveQuantity__c, SBQQ__Product__r.Name
            FROM SBQQ__QuoteLine__c 
            WHERE SBQQ__Quote__c =: quoteId
            AND SBQQ__ProductCode__c = 'CL-CC'
            AND SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null
            AND SBQQ__EffectiveQuantity__c <> 0]){
                system.debug('CC SLH: ' + ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                slhIds.add(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
            }
        } else{
            system.debug('SLH: ' + slhId);
            slhIds.add(slhId);
        }

        system.debug('slhIds size: ' + slhIds.size());
        List<ZVP_Order_Location__c> currLocations = new list<ZVP_Order_Location__c>([
            SELECT Id, ZVP_Sales_Line_Header__c, ZVP_Location__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c 
            FROM ZVP_Order_Location__c 
            WHERE ZVP_Sales_Line_Header__c IN :slhIds
        ]);
        map<Id, list<Id>> slhLocIdMap = new map<Id, list<Id>>();
        map<Id, list<ZVP_Order_Location__c>> slhLocMap = new map<Id, list<ZVP_Order_Location__c>>();
        for(ZVP_Order_Location__c ol : currLocations){
            list<Id> tempList = new list<Id>();
            if(slhLocIdMap.containsKey(ol.ZVP_Sales_Line_Header__c)) tempList = slhLocIdMap.get(ol.ZVP_Sales_Line_Header__c);
            tempList.add(ol.ZVP_Location__c);
            slhLocIdMap.put(ol.ZVP_Sales_Line_Header__c, tempList);

            list<ZVP_Order_Location__c> tempList2 = new list<ZVP_Order_Location__c>();
            if(slhLocMap.containsKey(ol.ZVP_Sales_Line_Header__c)) tempList2 = slhLocMap.get(ol.ZVP_Sales_Line_Header__c);
            tempList2.add(ol);
            slhLocMap.put(ol.ZVP_Sales_Line_Header__c , tempList2);
        }

        
        List<ZVP_Order_Location__c> upsertOrderLoc = new List<ZVP_Order_Location__c>();
        List<ZVP_Order_Location__c> deleteOrderLoc = new List<ZVP_Order_Location__c>();

        if(qt.SBQQ__Status__c == 'Draft'){

            for(string slh : slhIds){
                system.debug('slh: ' + slh); 
                if(slhLocMap.containsKey(slh)){
                    for(ZVP_Order_Location__c currOrdLoc : slhLocMap.get(slh)){
                        system.debug('currOrdLoc Id ' + currOrdLoc);
                        system.debug('qt.SBQQ__Type__c ' + qt.SBQQ__Type__c);

                        //if not amendment and existing location not in desired then delete existing
                        if(qt.SBQQ__Type__c <> 'Amendment' && !selectedRecords.contains(currOrdLoc.ZVP_Location__c)){
                            deleteOrderLoc.add(currOrdLoc);
                            system.debug('1 delete ' + currOrdLoc);
                        } 
                        //else if amendment and original existing location not in desired then set to pending delete true
                        else if(qt.SBQQ__Type__c == 'Amendment' && currOrdLoc.ZVP_Pending_Add__c == FALSE && !selectedRecords.contains(currOrdLoc.ZVP_Location__c)){
                            currOrdLoc.ZVP_Pending_Delete__c = TRUE;
                            upsertOrderLoc.add(currOrdLoc); 
                            system.debug('2 set pending delete ' + currOrdLoc);
                        }
                        //else if amendment and draft added existing location not in desired then delete
                        else if(qt.SBQQ__Type__c == 'Amendment' && currOrdLoc.ZVP_Pending_Add__c == TRUE && !selectedRecords.contains(currOrdLoc.ZVP_Location__c)){
                            deleteOrderLoc.add(currOrdLoc);
                            system.debug('3 delete ' + currOrdLoc);
                        }

                        //else if amendment and pending delete existing location is in desired then set pending delete to false
                        else if(qt.SBQQ__Type__c == 'Amendment' && currOrdLoc.ZVP_Pending_Delete__c == TRUE && selectedRecords.contains(currOrdLoc.ZVP_Location__c)){
                            currOrdLoc.ZVP_Pending_Delete__c = FALSE;
                            upsertOrderLoc.add(currOrdLoc);
                            system.debug('4 clear pending delete ' + currOrdLoc);
                        }
                        //else no change

                    }
                }

                list<Id> existLocIds = new list<Id>();
                if(slhLocIdMap.containsKey(slh))  existLocIds = slhLocIdMap.get(slh);              

                for(string locId : selectedRecords){
                    system.debug('locId: ' + locId);
                    //if desired location not in existing then insert as pending add true
                    if(!existLocIds.contains(LocId) || existLocIds.size()==0){
                        ZVP_Order_Location__c newOL = new ZVP_Order_Location__c();
                        newOL.ZVP_Sales_Line_Header__c = slh;
                        newOL.ZVP_Location__c = locId;
                        newOL.ZVP_Pending_Add__c = TRUE;
                        upsertOrderLoc.add(newOL);
                        system.debug('5 insert new ' + newOL);
                    }
                    //else no change
                }

            } //end slh loop


        }


        if(upsertOrderLoc.size()>0) { 

            // Find Any Locations that are Not have Clipp Business Id then Touch Those Records
            Set<Id> locIds = CPQ_Utils.getIdSetFromList(upsertOrderLoc, 'ZVP_Location__c');
            List<Schema.Location> lstLocs = [SELECT Id, Name FROM Location 
                        WHERE Id in :locIds
                        and ZVP_Clipp_Business_Location_Id__c = null];
            if ( lstLocs.size() > 0){
                system.debug('Locations Touch:' + lstLocs.size());
                update lstLocs;     // Just Touch to Send to ESP
            }

            //upsert records allowing for partial success
            Database.UpsertResult[] srList = Database.upsert(upsertOrderLoc, false);
            
            // Iterate through each returned result
            for (Database.UpsertResult sr : srList) {
                Integer result = srList.indexOf(sr);
                ZVP_Order_Location__c ordLoc = upsertOrderLoc.get(result);
                system.debug('Attempted to upsert order location: ' + ordLoc.ZVP_Sales_Line_Header__c + '-' + ordLoc.ZVP_Location__c);
                
                if (sr.isSuccess()) {
                    // Operation was successful, so get the ID of the record that was processed
                    System.debug('Successfully upserted order location ID: ' + sr.getId());
                }
                else {
                    // Operation failed, so get all errors                
                    for(Database.Error err : sr.getErrors()) {
                        System.debug('The following error has occurred for order location: ' + ordLoc.Name);                    
                        System.debug(err.getStatusCode() + ': ' + err.getMessage());
                        System.debug('Fields that affected this error: ' + err.getFields());
                        errorData e =  new errorData();
                        e.id = ordLoc.id;
                        e.Name = ordLoc.ZVP_Sales_Line_Header__c + '-' + ordLoc.ZVP_Location__c;
                        e.ErrorDetails = 'Upsert Failed. ' + err.getStatusCode() + ': ' + err.getMessage() + ' Fields that affected this error: ' + err.getFields();
                        failedUpdateList.add(e);
                    }
                }
            }  
        }

        if(deleteOrderLoc.size()>0){
            //upsert records allowing for partial success
            Database.DeleteResult[] srList = Database.delete(deleteOrderLoc, false);

            // Iterate through each returned result
            for (Database.DeleteResult sr : srList) {
                Integer result = srList.indexOf(sr);
                ZVP_Order_Location__c ordLoc = deleteOrderLoc.get(result);
                system.debug('Attempted to delete order location: ' + ordLoc.ZVP_Sales_Line_Header__c + '-' + ordLoc.ZVP_Location__c);
                
                if (sr.isSuccess()) {
                    // Operation was successful, so get the ID of the record that was processed
                    System.debug('Successfully deleted order location ID: ' + sr.getId());
                }
                else {
                    // Operation failed, so get all errors                
                    for(Database.Error err : sr.getErrors()) {
                        System.debug('The following error has occurred for order location: ' + ordLoc.Name);                    
                        System.debug(err.getStatusCode() + ': ' + err.getMessage());
                        System.debug('Fields that affected this error: ' + err.getFields());
                        errorData e =  new errorData();
                        e.id = ordLoc.id;
                        e.Name = ordLoc.ZVP_Sales_Line_Header__c + '-' + ordLoc.ZVP_Location__c;
                        e.ErrorDetails = 'Delete Failed. ' + err.getStatusCode() + ': ' + err.getMessage() + ' Fields that affected this error: ' + err.getFields();
                        failedUpdateList.add(e);
                    }
                }
            }  
       
        }


        return failedUpdateList;
     }



    
    public class quoteLineLocationMap {
        @AuraEnabled public Id slhId { get; set; }
        @AuraEnabled public Id qlId { get; set; }
        @AuraEnabled public list<Location> locations { get; set; } 
    }
    
    public class quoteLineLocation {
        @AuraEnabled public String slhLocKey {get; set;} //slh + location
        @AuraEnabled public String qlDetails {get;set;}
        @AuraEnabled public Id LocationId { get; set; }
        @AuraEnabled public Id slhId { get; set; }
        @AuraEnabled public String LocationName { get; set; }
        @AuraEnabled public String AddressStreet { get; set; }
        @AuraEnabled public String AddressCity { get; set; }
        @AuraEnabled public String AddressState { get; set; }
        @AuraEnabled public String AddressZip { get; set; }
        @AuraEnabled public String AddressStatus { get; set; }
        @AuraEnabled public Boolean PendingDelete {get;set;}
        @AuraEnabled public Boolean PendingAdd {get;set;}
        @AuraEnabled public String ProductCode {get;set;}

    }

    public class quoteLineOption {
        @AuraEnabled public String details { get; set; }
        @AuraEnabled public String slhId { get; set; }
        @AuraEnabled public Decimal effQty { get; set; }
    }

    public class errorData{
        @AuraEnabled public ID id;
        @AuraEnabled public String Name ;
        @AuraEnabled public String ErrorDetails;
	}

    
}