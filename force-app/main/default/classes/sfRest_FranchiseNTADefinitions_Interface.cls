@RestResource(urlMapping='/FranchiseNTADefinitionsInterface/*')
global with sharing class  sfRest_FranchiseNTADefinitions_Interface {
 //------------------------------------------------------------------------------
/*
1. SAP->SF Franchise NTA and Franchise NTA Routes Interface
    1. Upsert to Fran NTA and Franchise NTA Routes
    2. Delete any Missing Fran NTAs and FranNTA Routes
    3. Update Job NTA Desc for all Future Jobs
*/    
//------------------------------------------------------------------------------
	
@HttpPost
    global static FranchiseNTADef IntfPost(String Franchise, FranchiseNTADef intfd) {

        Transient  Map<String,ZVP_FranchiseNTA__c> franNTAs = new Map<String,ZVP_FranchiseNTA__c>();
        Transient  Map<String,ZVP_Franchise_NTA_Route__c> franNTARouts = New Map<String,ZVP_Franchise_NTA_Route__c>();
        Transient  Map<String,ZVP_Zip_Code__c> zipCodes = New Map<String,ZVP_Zip_Code__c>();
        Set<Id> FranNTAtoDel = new Set<ID>();
        Set<Id> FranNTARoutetoDel = new Set<ID>();
        Set<String> zips = new Set<String>();
        
        system.debug('Input:' + +JSON.serialize( intfd));
        // Validate the Franchise in SFDC
        if ( Franchise == null )    return intfd;
        //Account FranchiseAccount = Util.getFranbyExtId(Franchise);

        Account FranchiseAccount = new Account();
        FranchiseAccount = [SELECT Id, Name, AccountNumber 
            FROM Account WHERE type = 'Franchise'
            and ( AccountNumber = :Franchise OR ZVP_External_Id__c = :Franchise ) LIMIT 1];
        if ( FranchiseAccount == null){
            intfd.Returncode = 1;
            intfd.ReturnMessage = 'Franchise Account Not Found :' + Franchise ;
            return intfd;
        }
        String Franchise_4Digits = FranchiseAccount.AccountNumber;
        // Find All Fran NTAs and Routs for given Franchise 4 Digit-NTA Format
        Transient List<ZVP_FranchiseNTA__c> lstFranNTAs = CPQ_Utils.queryAllSObjectFields('ZVP_FranchiseNTA__c', '', 'WHERE ZVP_Franchise__r.ZVP_External_ID__c = \'' + Franchise + '\'' );
        if ( lstFranNTAs != null && lstFranNTAs.size() > 0 ){
        for ( SObject s: lstFranNTAs ){
            ZVP_FranchiseNTA__c fn = (ZVP_FranchiseNTA__c) s;
            franNTAs.put(fn.Name, fn); 
            FranNTAtoDel.add(fn.id);        
        }
        //system.debug('Fran NTAs:' +JSON.serialize( franNTAs));
        }

        Transient List<ZVP_Franchise_NTA_Route__c> lstFranNTARts = CPQ_Utils.queryAllSObjectFields('ZVP_Franchise_NTA_Route__c', ',ZVP_FranchiseNTA__r.ZVP_Franchise_s_Number__c, ZVP_FranchiseNTA__r.Name', 
                            'WHERE ZVP_FranchiseNTA__r.ZVP_Franchise__r.ZVP_External_ID__c  = \'' + Franchise + '\'' );
        if ( lstFranNTARts != null && lstFranNTARts.size() > 0){ 
            for ( Sobject s: lstFranNTARts ){
                ZVP_Franchise_NTA_Route__c fnr = (ZVP_Franchise_NTA_Route__c) s;
                String key = fnr.ZVP_FranchiseNTA__r.Name + '-' + fnr.ZVP_ZIP_Code__c + '-' + fnr.ZVP_Carrier_Route__c;
                key = key.replaceAll('null', '');
                franNTARouts.put(key, fnr);
                FranNTARoutetoDel.add(fnr.id);
            }
        }
        // Read all Zip Codes Data
        for ( franNTAdata sapfn : intfd.franNtas){
            zips.add(sapfn.PRIM_ZIPCD);
        }
        for ( franNTARoutedata sapfnr : intfd.franNtaRoutes){
            zips.add(sapfnr.ZIP_CODE);
        }
        for ( ZVP_Zip_Code__c z: [ select id, Name from ZVP_Zip_Code__c where Name in :zips] ){
            zipCodes.put(z.name, z);
        }

        //system.debug('Fran NTAs:' +JSON.serialize(  franNTARouts ));

        // Main Process to loop thru input Data and Find the records to Update/Insert
        List<ZVP_FranchiseNTA__c> franNTAs_Upsert = new List<ZVP_FranchiseNTA__c>();
        List<ZVP_Franchise_NTA_Route__c> franNTARoutes_Upsert = new List<ZVP_Franchise_NTA_Route__c>();
        List<ZVP_FranchiseNTA__c> lstNtaParents = new List<ZVP_FranchiseNTA__c>();

        Transient  Map<String,String> mapNTAName = new Map<String,String>();

        for ( franNTAdata sapfn : intfd.franNtas){
            String key = Franchise_4Digits + '-' + sapfn.NTA;

            ZVP_FranchiseNTA__c fn = new ZVP_FranchiseNTA__c();
            // Find any Existing record for the same Fran-NTA
            if ( franNTAs.get(key) <> null){
                fn = franNTAs.get(key);     // Start w/ Existing Record
                FranNTAtoDel.remove(fn.id); // Update Record so No Delete
                
                mapNTAName.put(sapfn.NTA, sapfn.NTA_NAME);    // NTA -> Desc Mapping
            }
            fn.Name = key;
            fn.ZVP_Franchise__c = FranchiseAccount.id;
            fn.ZVP_NTA__c = sapfn.NTA;
            fn.ZVP_Mailing_Type__c = sapfn.MAIL_TYPE;
            fn.ZVP_Active__c = (sapfn.NTA_STATUS == 'A') ? true : false;
            fn.ZVP_PrimaryZip__c = sapfn.PRIM_ZIPCD;
            fn.ZVP_City__c = sapfn.CITY;
            fn.ZVP_County_Name__c = sapfn.COUNTY_NAME;
            fn.ZVP_DMA_Name__c = sapfn.DMA_NAME;
            fn.ZVP_NTA_Geo_Location__Latitude__s = sapfn.LATITUDE_Y;
            fn.ZVP_NTA_Geo_Location__Longitude__s = sapfn.LONGITUDE_X;
            fn.ZVP_NTA_Name__c = sapfn.NTA_NAME;
            fn.ZVP_NTA_Qty__c = sapfn.NTA_QTY;
            fn.ZVP_SCF_Desc__c = sapfn.SCF_DESCR;
            fn.ZVP_SCF_Type__c = sapfn.SCF_TYPE;
            fn.ZVP_SCF__c = sapfn.SCF;
            fn.ZVP_State__c = sapfn.STATE;
            fn.ZVP_Tax_Jurisdiction_Code__c = sapfn.TXJCD;
            fn.ZVP_Total_Address_Count__c = sapfn.TOTAL_ADDR_CNT;
            fn.ZVP_PrimaryZip_4__c = sapfn.PRIM_ZIPP4;
            fn.ZVP_Regional_Code__c = sapfn.REGIONAL_CODE;
            fn.ZVP_Procure_Vendor__c = sapfn.VENDOR;
            fn.ZVP_Number_of_Pages__c = sapfn.NUM_PAGES;
            fn.ZVP_Number_of_Off_Page_orders_allowed__c = sapfn.NUM_OFF_ALLOWED;
            fn.ZVP_Number_of_DML_orders_allowed__c = sapfn.NUM_DML_ALLOWED;
            fn.ZVP_WRAP_GEO_PROFILE_ID__c = sapfn.WRAP_GEO_PROFILE_ID;
            fn.ZVP_LIST_VENDOR__c = sapfn.LIST_VENDOR;
            fn.ZVP_Legacy_Id__c = sapfn.EXTERNAL_ID;
            if ( zipCodes.get(sapfn.PRIM_ZIPCD) != null)
                fn.ZVP_Zip_Lookup__c = zipCodes.get(sapfn.PRIM_ZIPCD).id;

            franNTAs_Upsert.add(fn);

        }
        //upsert franNTAs_Upsert;
        Schema.SObjectField franNTAkeyField = ZVP_FranchiseNTA__c.Fields.Name;
        Database.UpsertResult[] upsertResult = Database.upsert(franNTAs_Upsert, franNTAkeyField, false);

        Transient  Map<String,SObject> newFranNTAs = CPQ_Utils.getMapByProp(franNTAs_Upsert, 'Name');  // Get Ids by Key

        for ( franNTARoutedata sapfnr : intfd.franNtaRoutes){
            String key = Franchise_4Digits + '-' + sapfnr.NTA + '-' + sapfnr.ZIP_CODE + '-' + sapfnr.CARRIER_RT;

            ZVP_Franchise_NTA_Route__c fnrt = new ZVP_Franchise_NTA_Route__c();
            ZVP_FranchiseNTA__c fn = (ZVP_FranchiseNTA__c) newFranNTAs.get(Franchise_4Digits + '-' + sapfnr.NTA);
            if ( fn == null )   {
                intfd.Returncode = 9;
                intfd.ReturnMessage = 'Franchise NTA Record Not found:' + Franchise_4Digits + '-' + sapfnr.NTA +
                                                    sapfnr.ZIP_CODE + sapfnr.CARRIER_RT;
                continue;
            }

            // Find any Existing record for the same Fran-NTA
            if ( franNTARouts.get(key) <> null){
                fnrt = franNTARouts.get(key);     // Start w/ Existing Record
                FranNTARoutetoDel.remove(fnrt.id); // Update Record so No Delete
            }
            else {
                fnrt.ZVP_FranchiseNTA__c = fn.id;
            }
            
            fnrt.ZVP_ZIP_Code__c = sapfnr.ZIP_CODE;
            fnrt.ZVP_Carrier_Route__c = sapfnr.CARRIER_RT;
            fnrt.ZVP_Carrier_Count__c = sapfnr.CARR_COUNT;
            fnrt.ZVP_City__c = sapfnr.CITY;
            fnrt.ZVP_State__c = sapfnr.STATE;
            fnrt.ZVP_Route_Geo_Location__Latitude__s = sapfnr.LATITUDE_Y;
            fnrt.ZVP_Route_Geo_Location__Longitude__s = sapfnr.LONGITUDE_X;
            fnrt.ZVP_Zip_4__c = sapfnr.ZIPP4;
            fnrt.ZVP_Tax_Jurisdiction_Code__c = sapfnr.TXJCD;
            if ( zipCodes.get(sapfnr.ZIP_CODE) != null)
                fnrt.ZVP_Zip_Lookup__c = zipCodes.get(sapfnr.ZIP_CODE).id;
            franNTARoutes_Upsert.add(fnrt);

        }
        // Find and Assign Parent NTA
        for ( franNTAdata sapfn : intfd.franNtas){
            if ( sapfn.PARENT_NTA == '' || sapfn.PARENT_NTA == null || 
                sapfn.PARENT_NTA == sapfn.NTA )    continue;   // No Parent or NTA and Parent Same
            String ntakey = Franchise_4Digits + '-' + sapfn.NTA;
            ZVP_FranchiseNTA__c fn = (ZVP_FranchiseNTA__c) newFranNTAs.get(ntakey);
            String Parentkey = Franchise_4Digits + '-' + sapfn.PARENT_NTA;
            ZVP_FranchiseNTA__c Parentfn = (ZVP_FranchiseNTA__c) newFranNTAs.get(Parentkey);
            if ( fn != null && Parentfn != null)   {
                fn.ZVP_ParentNTA__c = Parentfn.id;      // Assign Parent Lookup
            }
            lstNtaParents.add(fn);
        }

        Upsert franNTARoutes_Upsert;

        if (lstNtaParents.size() > 0)
            update lstNtaParents;

        // Delete Fran NTA that are Not in New List
        if ( FranNTAtoDel.size() > 0){
            delete[Select Id from ZVP_FranchiseNTA__c where id in :FranNTAtoDel];
        }
        // Delete Fran NTA Routes that are Not in New List
        if ( FranNTARoutetoDel.size() > 0){
            delete[Select Id from ZVP_Franchise_NTA_Route__c where id in :FranNTARoutetoDel];
        }
        
        // Now Assign Franchise NTA Name to All Future Job NTAs
        List<ZVP_JobNTA__c> jobNTAsUpd = new List<ZVP_JobNTA__c>();
        if ( mapNTAName.size() > 0){
            For ( ZVP_JobNTA__c jn: [select Id, Name, ZVP_NTA__c,    
                ZVP_Job__r.ZVP_MailDate__c,      ZVP_NTA_Qty__c,  
                ZVP_NTA_Desc__c,  ZVP_Delete_Flag__c 
                from ZVP_JobNTA__c
                where ZVP_Job__r.ZVP_Franchise__c = :FranchiseAccount.Id
                    and ZVP_Job__r.ZVP_MailDate__c > TODAY 
                    and ZVP_NTA__c in :mapNTAName.keySet()      // NTAs
                    and ZVP_Delete_Flag__c  = false]){
            if ( jn.ZVP_NTA_Desc__c == mapNTAName.get(jn.ZVP_NTA__c)) Continue;   // Not Changed
            jn.ZVP_NTA_Desc__c = mapNTAName.get(jn.ZVP_NTA__c);
            jobNTAsUpd.add(jn);
        } 
        try {
            if (jobNTAsUpd.Size() > 0 )
                update jobNTAsUpd;              // Update Future Job/NTAs
            }catch(DmlException e) {
                System.debug('Update Future Job NTAs Failed: ' + e.getMessage());
                intfd.Returncode = 9;
                intfd.ReturnMessage = 'Update Future Job NTAs Failed::' + e.getMessage();

            }
    
        }       // NTA Names Change

        return intfd;				// Return Final Results Back
    }

//------------------------------------------------------------------------------

// Global Structure
global class FranchiseNTADef {
	global List<franNTAdata> franNtas = new List<franNTAdata>();
	global List<franNTARoutedata> franNtaRoutes = new List<franNTARoutedata>();

    global Integer Returncode	;
	global String ReturnMessage	;

    }
    global class franNTAdata {
        global  	String	FRANCHISE	;
        global  	String	NTA	;
        global  	Integer	NTA_QTY	;
        global  	String	NTA_STATUS	;
        global  	String	NTA_NAME	;
        global  	String	MAIL_TYPE	;
        global  	String	PRIM_ZIPCD	;
        global  	String	SCF	;
        global  	String	SCF_TYPE	;
        global  	String	SCF_DESCR	;
        global  	String	TXJCD	;
        global  	String	STATE	;
        global  	String	CITY	;
        global  	String	AUX_FRANCHISE	;
        global  	Integer	TOTAL_ADDR_CNT	;
        global  	Decimal	LONGITUDE_X	;
        global  	Decimal	LATITUDE_Y	;
        global  	Decimal	AREA	;
        global  	String	FIPS_CODE	;
        global  	String	DMA_NBR	;
        global  	String	COUNTY_NAME	;
        global  	String	DMA_NAME	;  
        global      String  PRIM_ZIPP4  ;
        global      String  EXTERNAL_ID  ;
        global      String  REGIONAL_CODE ; 
        global      String  VENDOR  ;
        global      String  PARENT_NTA;   
        global      Integer  NUM_PAGES ; 
        global      Integer  NUM_OFF_ALLOWED ; 
        global      Integer  NUM_DML_ALLOWED ;
        global      String  WRAP_GEO_PROFILE_ID; 
        global      String  LIST_VENDOR; 
    }  
    global class franNTARoutedata {
        global  	String	FRANCHISE	;
        global  	String	NTA	;
        global  	String	ZIP_CODE	;
        global  	String	CARRIER_RT	;
        global  	Integer	CARR_COUNT	;
        global  	Integer	HOME_COUNT	;
        global  	String	STATE	;
        global  	String	CITY	;
        global  	String	AUX_FRANCHISE	;
        global  	Decimal	LONGITUDE_X	;
        global  	Decimal	LATITUDE_Y	;
        global      String  ZIPP4; 
        global      String  TXJCD; 
    }    

}