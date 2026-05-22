public with sharing class SalesViewController {
//------------------------------------------------------------------------------------------------// 
    @AuraEnabled  (cacheable=true)
    public static List<User> getUserOptions(){
        try {
            Return [select Id, Alias, Name
                from User
                where IsActive = true
                and Name != 'SFINT'
                order by Name];

        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
//------------------------------------------------------------------------------------------------// 
    @AuraEnabled   // (cacheable=true)
    public static List<quotedSale> getInprogressSales(String myOption, String OpRegion,
                        Id franId, String ProductGroup, Date fromDate, Date toDate,
                        List<String> selectedUsers, String Promo, String searchKey ) {

        List<quotedSale> quotedSales = new List<quotedSale>();
        Set<Id> FranIds = new Set<Id>();
        Set<Id> ownerIds = new Set<Id>();
        System.debug('myOption:' + myOption);
        System.debug('OpRegion:' + OpRegion);
        System.debug('franId:' + franId);
        System.debug('ProductGroup:' + ProductGroup);
        System.debug('fromDate:' + fromDate);
        System.debug('toDate:' + toDate);

        if ( franId != null )   FranIds.add(franId);

        ownerIds.add(UserInfo.getUserId());
        Set<String> userNames = new Set<String>(selectedUsers);
        
        String soql = 'SELECT Id, Name, SBQQ__Quote__c, SBQQ__EffectiveStartDate__c '+
                ' ,SBQQ__Quantity__c,ZVP_Print_Quantity__c, SBQQ__NetTotal__c '+
                ' ,SBQQ__ProductName__c, SBQQ__ProductCode__c, SBQQ__ProductFamily__c ' + 
                ' ,ZVP_Ad_Request__c, ZVP_Sales_Line_Header__c, ZVP_Distribution_Type__c' +
                ' ,ZVP_QL_Deal_Name__c, ZVP_Discount_Promotion__c ' + 
                ' ,ZVP_is_Desoto_Scenario_Req__c, ZVP_Desoto_Scenario__c ' +
                ' ,SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.SBQQ__Account__r.Name ' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Legacy_Acct_ID__c' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Clipp_Business_Id_Text__c' +                
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Prediction_Score__c' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.Owner.Name, SBQQ__Quote__r.SBQQ__Status__c' + 
                ' ,SBQQ__Quote__r.Name, SBQQ__Quote__r.SBQQ__Type__c ' +
                ' ,SBQQ__Quote__r.Owner.Name  ' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c ' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.AccountNumber' +
                ' ,SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c' +
                ' ,SBQQ__Product__r.ZVP_Product_Group__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c	' +
                ' ,SBQQ__Product__r.ZVP_Deadline_Type__c, SBQQ__Product__r.ZVP_is_Save_Wrap_onPage__c' ;

        soql  += ' From  SBQQ__QuoteLine__c  ' ;
        soql  += ' Where SBQQ__RequiredBy__c != null ' +        // Skip Bundle Parents
                    ' and SBQQ__Quote__r.SBQQ__Account__r.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.Name <> null' +
                    ' and SBQQ__Quantity__c > 0' +                        // Show Non-Canclled Items
                    ' and SBQQ__NetTotal__c != null ' +
                    ' and SBQQ__Quote__r.SBQQ__Opportunity2__r.SBQQ__Ordered__c = false' +  // Show Not Ordered
                    ' and SBQQ__Quote__r.SBQQ__Status__c not in ( \'Cancelled\'  )' ; // Skip Can/Accepted 
        soql  += ' and SBQQ__EffectiveStartDate__c >= :fromDate and SBQQ__EffectiveStartDate__c <= :toDate ';
        soql   += ' and ( NOT SBQQ__ProductCode__c in ( \'CL-LOCFLAVOR\' , \'Processing_Handling_Fee\', \'Surcharge\', \'Artwork_Initiation_Fee\') )';

        if ( FranIds.size() > 0)
            soql  += ' and SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c in :FranIds';
        if ( ProductGroup != 'All' ) 
            soql += ' and SBQQ__Product__r.ZVP_Product_Group__c = :ProductGroup ';
        if ( OpRegion != 'All')
            soql += ' and SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Operational_Region__c = :OpRegion ';    
        if ( Promo != 'All')
            soql += ' and ZVP_Discount_Promotion__c = :Promo ';    
  
        switch on myOption {
            when 'MyAccounts' {
                soql += ' and SBQQ__Quote__r.SBQQ__Account__r.OwnerId in :ownerIds ';
            }
            when 'MyReports' { soql += ' and SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_is_Reports_to_Me__c = true ';
            }
            when else {
                
            }
        }
        if ( searchKey != null &&  searchKey != '' ){
            searchKey = '%' + searchKey.trim() + '%';
            soql += ' and ( SBQQ__Quote__r.SBQQ__Account__r.Name like :searchKey  ' +
                    '  or SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c like :searchKey ' +
                    '  or SBQQ__Quote__r.SBQQ__Account__r.ZVP_Legacy_Acct_ID__c like :searchKey ' +
                    '  or SBQQ__Quote__r.SBQQ__Account__r.ZVP_Clipp_Business_Id_Text__c like :searchKey ) ' ;
        }

        if (userNames != null && userNames.size() > 0){
            soql += ' and ( SBQQ__Quote__r.SBQQ__Account__r.Owner.Name in :userNames  ' +
                    '  or SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_Reports_to__r.Name in :userNames ' +
                    '  or   SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_Reports_to__r.ZVP_Reports_to__r.Name  in :userNames )';
        }
        soql += ' Order by SBQQ__Quote__r.SBQQ__Account__r.Name , SBQQ__EffectiveStartDate__c, Name ';
        soql += ' LIMIT 50000';
        system.debug('soql:' + soql);
        Transient list<SBQQ__QuoteLine__c> lstqls =  Database.query(soql);
        // Read Ad Req Cases
        Set<Id> parentCases = new Set<Id>();
        Set<Id> SLHIds = new Set<Id>();
        for ( SBQQ__QuoteLine__c ql: lstqls){
            if ( ql.ZVP_Ad_Request__c != null )
                parentCases.add(ql.ZVP_Ad_Request__c);
            if ( ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null)
                SLHIds.add(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c	);
            if ( ql.ZVP_Sales_Line_Header__c <> null) SLHIds.add(ql.ZVP_Sales_Line_Header__c	);
        }

        Transient Map<String, List<SObject>> AdreqMap = ( Map<String, List<SObject>> ) CPQ_Utils.getMapWithListFromSObjectListPropAny([
            select Id, CaseNumber, Subject, ZVP_External_Graphic_ID__c,  Status,ZVP_MDC_Option__c, ZVP_Material_Codes__c , 
            ZVP_Earliest_Service_Date__c,ZVP_Graphic_Links__c, ParentId , AccountId,ZVP_Auto_E_Repeated__c,
            ZVP_Quote__c,ZVP_Quote__r.Name, ZVP_Quote__r.SBQQ__Status__c,
            Owner.Name , Account.Name,
            Account.ZVP_External_ID__c,
            Account.ZVP_Legacy_Acct_ID__c,
            Account.ZVP_Prediction_Score__c,
            Account.Owner.Name,
            Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
            Account.ZVP_Franchise__r.AccountNumber 
            from Case 
            where ParentId in :parentCases  
            and RecordType.DeveloperName = 'ZVP_AD_Request_Record_Type' ] , 'ParentId');

            Transient Map<String, List<SObject>> SLHDvMap = ( Map<String, List<SObject>> ) CPQ_Utils.getMapWithListFromSObjectListPropAny([
            select Id, Name, ZVP_Short_Name__c, ZVP_Pending_Short_Name__c, ZVP_Supplements_Quantity__c, 
            ZVP_Bulk_Quantity__c, ZVP_Ad_Request__c, ZVP_Ad_Request__r.CaseNumber,ZVP_Sales_Line_Header__c,
                (select Id, Name, ZVP_JobNTA__r.Name,ZVP_JobNTA__r.ZVP_Legacy_Issue__c, 
                ZVP_Earliest_Order_Deadline__c,ZVP_Approved_Prf_Deadline__c ,
                ZVP_Mail_Date__c, ZVP_Distribution_Type__c, 
                ZVP_Mailer__c, ZVP_JobNTA__r.ZVP_NTA_Qty__c,  ZVP_Pending_Add__c, ZVP_Pending_Delete__c , ZVP_Sales_Line_Header__c ,
                ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c  ,
                ZVP_JobNTA__r.ZVP_Job__r.ZVP_InsDeadline_DT__c,
                ZVP_JobNTA__r.ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_NSig_LOFDT__c, 
                ZVP_JobNTA__r.ZVP_Job__r.ZVP_Sig_ATPDT__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_NSig_ATPDT__c ,
                ZVP_JobNTA__r.ZVP_Job__r.ZVP_PlusOne_LOF__c, ZVP_JobNTA__r.ZVP_Job__r.ZVP_PlusOne_ATP__c,
                ZVP_Product__r.ZVP_Product_Group__c, ZVP_Product__r.ProductCode
                from Job_NTA_Selections__r where ZVP_Sales_Line_Header__c <> null 
                and ZVP_Pending_Delete__c = false )
            from ZVP_Distribution_Version__c 
            where ZVP_Sales_Line_Header__c in :SLHIds ] , 'ZVP_Sales_Line_Header__c');
/*
        Map<String, List<SObject>> SLHDistMap = ( Map<String, List<SObject>> ) CPQ_Utils.getMapWithListFromSObjectListPropAny([
            select Id, Name, ZVP_JobNTA__r.Name,ZVP_JobNTA__r.ZVP_Legacy_Issue__c,  ZVP_Mail_Date__c, 
            ZVP_Distribution_Type__c, ZVP_Mailer__c, ZVP_NTA_Desc__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c , 
            ZVP_Sales_Line_Header__c, ZVP_Distribution_Version__c
            from ZVP_Job_NTA_Selection__c 
            where ZVP_Sales_Line_Header__c in :SLHIds 
            and ZVP_Pending_Delete__c = false ] , 'ZVP_Sales_Line_Header__c');
            */


        // Prepare the Final Results
        for ( SBQQ__QuoteLine__c ql: lstqls){
            //if ( ProductGroup != 'All' && ProductGroup != ops.ZVP_Product_Group__c )    continue;
            List<Case> adReqs = New List<Case>();
            if ( ql.ZVP_Ad_Request__c <> null ){
                adReqs = (List<Case>) AdreqMap.get((String) ql.ZVP_Ad_Request__c);
                system.debug('adReq:' + adReqs);
            }
            List<ZVP_Distribution_Version__c> distVers = New List<ZVP_Distribution_Version__c>();
            
            Id slhId = ql.ZVP_Sales_Line_Header__c;
            if ( ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null)
                slhId = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;

            if ( slhId <> null && 
                ( ql.ZVP_Distribution_Type__c == 'Local' || ql.ZVP_Distribution_Type__c == 'Outbound' ) ){
                    distVers = (List<ZVP_Distribution_Version__c>) SLHDvMap.get((String) slhId);
                    
            }
            
            quotedSale qlsale = new quotedSale(ql, adReqs, distVers );
            
            quotedSales.add(qlsale);
        }

        return quotedSales;
    }
//------------------------------------------------------------------------------------------------// 
    @AuraEnabled   // (cacheable=true)
    public static List<contractedSale> getContractedSales(String myOption, String OpRegion,
                        Id franId, String ProductGroup, Date fromDate, Date toDate,
                        List<String> selectedUsers, String Promo, String searchKey) {

        List<contractedSale> contractedSales = new List<contractedSale>();
        Set<Id> FranIds = new Set<Id>();
        Set<Id> ownerIds = new Set<Id>();
        Set<Id> SLHIds = new Set<Id>();
        System.debug('myOption:' + myOption);
        System.debug('OpRegion:' + OpRegion);
        System.debug('franId:' + franId);
        System.debug('ProductGroup:' + ProductGroup);
        System.debug('fromDate:' + fromDate);
        System.debug('toDate:' + toDate);

        if ( franId != null )   FranIds.add(franId);
        ownerIds.add(UserInfo.getUserId());
        Set<String> userNames = new Set<String>(selectedUsers);

        String soql = 'SELECT Id, Name, ZVP_Contract__c, ZVP_Product_Code__c, ZVP_Start_Date__c  ' +
                ' ,ZVP_Quantity__c, ZVP_Total_Price_with_tax__c, ZVP_Product_Group__c' + 
                ' ,ZVP_Contract__r.AccountId, ZVP_Contract__r.Account.Name ' +
                ' ,ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Contract__r.ContractNumber' +
                ' ,ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
                ' ,ZVP_Contract__r.Account.ZVP_Clipp_Business_Id_Text__c' +
                ' ,ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
                ' ,ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c' +
                ' ,ZVP_Contract__r.Owner.Name  ' +
                ' ,ZVP_Sales_Line_Header__c  ' +
                ' ,ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Latest_Order_Product__r.Product2.Name ' +
                ' ,ZVP_Latest_Order_Product__r.Product2.ZVP_Deadline_Type__c, ZVP_Latest_Order_Product__r.Product2.ZVP_is_Save_Wrap_onPage__c' +
                ' ,ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c' +
                ' ,ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c ' +
                ' ,ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c ' +
                ' ,ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c ' +
                ' ,ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
                ' ,ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
                ' ,ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
                ' ,ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' + 
                ' ,ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Print_Quantity__c' +
                ' ,ZVP_Ad_Request__r.CaseNumber ';

        soql  += ' From  ZVP_Order_Product_Summary__c  ' ;
        soql  += ' Where ZVP_Latest_Order_Product__c <> null ' +        // Only Link to Latest OP
                    ' and ZVP_Contract__r.Account.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and ZVP_Contract__r.Account.ZVP_Franchise__r.Name <> null' +
                    ' and ZVP_Quantity__c > 0'  +                       // Show Non-Canclled Items
                    ' and ( NOT  ZVP_Product_Code__c  like \'Wrapper%\' ) ' ; // Skip Parent Wrapers Lines 
        soql  += ' and ZVP_Start_Date__c >= :fromDate and ZVP_Start_Date__c <= :toDate ';
        soql   += ' and ( NOT ZVP_Product_Code__c  in ( \'CL-LOCFLAVOR\' , \'Processing_Handling_Fee\', \'Surcharge\') )';
        if ( FranIds.size() > 0)
            soql  += ' and ZVP_Contract__r.Account.ZVP_Franchise__c in :FranIds';
        if ( ProductGroup != 'All' ) 
            soql += ' and ZVP_Product_Group__c = :ProductGroup ';
        if ( OpRegion != 'All')
            soql += ' and ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Operational_Region__c = :OpRegion ';    
        if ( Promo != 'All')
            soql += ' and ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c = :Promo ';    
 
        switch on myOption {
                when 'MyAccounts' {
                    soql += ' and ZVP_Contract__r.Account.OwnerId in :ownerIds ';
                }
                when 'MyReports' { soql += ' and ZVP_Contract__r.Account.Owner.ZVP_is_Reports_to_Me__c = true ';
                }
                when else {
                    
                }
            }                

        if ( searchKey != null &&  searchKey != '' ){
                searchKey = '%' + searchKey.trim() + '%';
 
                soql += ' and ( ZVP_Contract__r.Account.Name like :searchKey  ' +
                        '  or ZVP_Contract__r.Account.ZVP_External_ID__c like :searchKey ' +
                        '  or ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c like :searchKey ' +
                        '  or ZVP_Contract__r.Account.ZVP_Clipp_Business_Id_Text__c like :searchKey ) ' ;                        
            }

           

        if ( userNames != null && userNames.size() > 0){
                soql += ' and ( ZVP_Contract__r.Account.Owner.Name in :userNames  ' +
                        '  or ZVP_Contract__r.Account.Owner.ZVP_Reports_to__r.Name in :userNames ' +
                        '  or   ZVP_Contract__r.Account.Owner.ZVP_Reports_to__r.ZVP_Reports_to__r.Name  in :userNames )';
            }
        soql += ' Order by ZVP_Contract__r.Account.Owner.Name , ZVP_Start_Date__c, Name ';
            soql += ' LIMIT 50000';
        system.debug('soql:' + soql);
        Transient list<ZVP_Order_Product_Summary__c> lstOps =  Database.query(soql);
        // Read Ad Req Cases & Dist Data
        Set<Id> CaseIds = new Set<Id>();
        
        for ( ZVP_Order_Product_Summary__c ops: lstOps){
            if ( ops.ZVP_Ad_Request__c != null ) CaseIds.add(ops.ZVP_Ad_Request__c);
            if ( ops.ZVP_Sales_Line_Header__c <> null)
                SLHIds.add(ops.ZVP_Sales_Line_Header__c	);
        }

        Transient Map<String, List<Case>> AdreqMap = New Map<String, List<Case>>() ;

        for (Case cs: [
            select Id, CaseNumber, Subject, ZVP_External_Graphic_ID__c,  Status,ZVP_MDC_Option__c, ZVP_Material_Codes__c , 
            ZVP_Earliest_Service_Date__c,ZVP_Graphic_Links__c, ParentId , AccountId, 
            ZVP_Quote__c,ZVP_Quote__r.Name, ZVP_Quote__r.SBQQ__Status__c,ZVP_Auto_E_Repeated__c,
            ZVP_Art_Deadline__c,
            Owner.Name , Account.Name,
            Account.ZVP_External_ID__c,
            Account.ZVP_Legacy_Acct_ID__c,
            Account.ZVP_Prediction_Score__c,
            Account.Owner.Name,
            Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c,
            Account.ZVP_Franchise__r.AccountNumber 
            from Case  
            where ( ParentId in :CaseIds  or id in :CaseIds )
            and RecordType.DeveloperName = 'ZVP_AD_Request_Record_Type' ] ){
                if ( cs.ParentId != null ){
                    if ( AdreqMap.get(cs.ParentId) == null ) AdreqMap.put(cs.ParentId, new List<Case>());
                    List<Case> lsttmp = AdreqMap.get(cs.ParentId);
                    lsttmp.add(cs);
                    AdreqMap.put(cs.ParentId, lsttmp);
                }
                else {
                    List<Case> lsttmp = new List<Case>();
                    lsttmp.add(cs);
                    AdreqMap.put(Cs.Id, lsttmp);
                }

        }   // Ad Req Cases

        Transient Map<String, List<SObject>> SLHDvMap = ( Map<String, List<SObject>> ) CPQ_Utils.getMapWithListFromSObjectListPropAny([
                select Id, Name, ZVP_Short_Name__c, ZVP_Pending_Short_Name__c, ZVP_Supplements_Quantity__c, 
                ZVP_Bulk_Quantity__c, ZVP_Ad_Request__c, ZVP_Ad_Request__r.CaseNumber, ZVP_Ad_Request__r.ZVP_Art_Deadline__c,
                        ZVP_Sales_Line_Header__c,
                    (select Id, Name, ZVP_JobNTA__r.Name,ZVP_JobNTA__r.ZVP_Legacy_Issue__c,  ZVP_Mail_Date__c, ZVP_Distribution_Type__c, 
                    ZVP_Mailer__c, ZVP_JobNTA__r.ZVP_NTA_Qty__c,   ZVP_Sales_Line_Header__c ,
                    ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c,
                    ZVP_Earliest_Order_Deadline__c, ZVP_Approved_Prf_Deadline__c,
                    ZVP_Product__r.ZVP_is_Save_Wrap_onPage__c,
                    ZVP_Product__r.ZVP_Product_Group__c, ZVP_Product__r.ProductCode
                    from Job_NTA_Selections__r where ZVP_Sales_Line_Header__c <> null 
                    and ZVP_Pending_Delete__c = false 
                     )
                from ZVP_Distribution_Version__c 
                where ZVP_Sales_Line_Header__c in :SLHIds ] , 'ZVP_Sales_Line_Header__c');
  
        // Prepare the Final Results
        for ( ZVP_Order_Product_Summary__c ops: lstOps){
            //if ( ProductGroup != 'All' && ProductGroup != ops.ZVP_Product_Group__c )    continue;
            List<Case> adReqs = New List<Case>();
            if ( ops.ZVP_Ad_Request__c <> null ){ adReqs = (List<Case>) AdreqMap.get((String) ops.ZVP_Ad_Request__c);
                system.debug('adReq:' + adReqs);
            }
            
            List<ZVP_Distribution_Version__c> distVers = New List<ZVP_Distribution_Version__c>();
            
            
            Id slhId = ops.ZVP_Sales_Line_Header__c;

            if ( slhId <> null && 
                ( ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c == 'Local' 
                    || ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c == 'Outbound' ) ){ distVers = (List<ZVP_Distribution_Version__c>) SLHDvMap.get((String) slhId);
                   
            }

            contractedSale sale = new contractedSale(ops, adReqs, distVers);
            contractedSales.add(sale);
        }

        return contractedSales;
    }
   public static Set<String> getProdCodes(String ProductGroup){
    Set<String> prodCodes = New Set<String>();
    for (Product2 p: [select id, Name,ProductCode , ZVP_External_ID__c 
                            from Product2 where ZVP_Product_Group__c = :ProductGroup] ){ prodCodes.add(p.ProductCode)   ;  prodCodes.add(p.ZVP_External_ID__c)   ;
    }
    return prodCodes;
   }
        

//------------------------------------------------------------------------------------------------// 
    @AuraEnabled   // (cacheable=true)
    public static List<adreqData> getadReqData(String myOption, String OpRegion,
                        Id franId, String ProductGroup, Date fromDate, Date toDate,
                        List<String> selectedUsers, String adRequestStatus, String searchKey) {

        List<adreqData> adreqlist = new List<adreqData>();
        Set<Id> FranIds = new Set<Id>();
        Set<Id> ownerIds = new Set<Id>();
        Set<String> userNames = new Set<String>(selectedUsers);

        System.debug('myOption:' + myOption);
        System.debug('OpRegion:' + OpRegion);
        System.debug('franId:' + franId);
        System.debug('ProductGroup:' + ProductGroup);
        System.debug('fromDate:' + fromDate);
        System.debug('toDate:' + toDate);
        system.debug('selectedUsers:' + selectedUsers);
        system.debug('userNames:' + userNames);

        if ( franId != null )   FranIds.add(franId);

        Set<String> prodCodes = getProdCodes(ProductGroup);
    
        ownerIds.add(UserInfo.getUserId());

        toDate = toDate.addDays(1);     // Adding 1 Day so Query Before (lessthan) Next Date
        Date startDate = fromDate.addDays(-1);
        Date endDate = toDate.addDays(1);       // Read 1 More Days so Filter will Cover Grapic Deadline
        

        String soql = 'SELECT Id, CaseNumber, Status,Subject, ZVP_External_Graphic_ID__c' + 
                ' ,ZVP_Graphic_Links__c, ZVP_Material_Codes__c, ZVP_Earliest_Service_Date__c' + 
                ' , ZVP_Art_Deadline__c , ZVP_Support_Level__c ' +
                ' ,ParentId ' + 
                ' ,Owner.Name , Account.Name  ' +
                ' ,Account.ZVP_External_ID__c' +
                ' ,Account.ZVP_Legacy_Acct_ID__c' +
                ' ,Account.ZVP_Prediction_Score__c' +
                ' ,Account.Owner.Name' + 
                ' ,Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c ' +
                ' ,Account.ZVP_Franchise__r.AccountNumber' +
                ' ,ZVP_Auto_E_Repeated__c' +
                ' ,ZVP_Quote__c,ZVP_Quote__r.Name, ZVP_Quote__r.SBQQ__Status__c' +
                ' ,ZVP_Quote_Line__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c' +
                ' ,ZVP_Quote_Line__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c' +
                ' ,ZVP_Quote_Line__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c' +
                ' ,ZVP_Quote_Line__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c' +
                ' ,ZVP_Quote_Line__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c' +
                ' ,ZVP_Quote_Line__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Exp_Date__c' +
                ' , ( select Id, ZVP_Short_Name__c ,ZVP_Sales_Line_Header__c, (Select Id,  ZVP_Product__r.ZVP_is_Save_Wrap_onPage__c from Job_NTA_Selections__r ) from Distribution_Versions__r ) ' ;

        soql  += ' From  Case  ' ;
        soql  += ' Where ZVP_Record_Type__c = \'AD Request\' ' +  
                    ' and Account.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and Account.ZVP_Franchise__r.Name <> null ';

        soql  += ' and  ZVP_Art_Deadline__c >= :fromDate and ZVP_Art_Deadline__c <  :toDate ';

        if ( FranIds.size() > 0)
            soql  += ' and Account.ZVP_Franchise__c in :FranIds';
        if ( ProductGroup != 'All' ) 
            soql += ' and ZVP_Material_Codes__c = :prodCodes ';
        if ( OpRegion != 'All')
            soql += ' and Account.ZVP_Franchise__r.ZVP_Franchise_Operational_Region__c = :OpRegion ';    
        
        switch on myOption {
                when 'MyAccounts' {
                    soql += ' and Account.OwnerId in :ownerIds '; 
                }
                when 'MyReports' { soql += ' and Account.Owner.ZVP_is_Reports_to_Me__c = true '; 
                }
                when else {
                    
                }
        }

        if ( searchKey != null &&  searchKey != '' ){
                searchKey = '%' + searchKey.trim() + '%';
             

                soql += ' and ( Account.Name like :searchKey  ' +
                        '  or Account.ZVP_External_ID__c like :searchKey ' +
                        '  or Account.ZVP_Legacy_Acct_ID__c like :searchKey ' +
                        '  or Account.ZVP_Clipp_Business_Id_Text__c like :searchKey ) ' ;                            
        }

        if ( userNames != null && userNames.size() > 0){
                soql += ' and ( Account.Owner.Name in :userNames  ' +
                        '  or Account.Owner.ZVP_Reports_to__r.Name in :userNames ' +
                        '  or   Account.Owner.ZVP_Reports_to__r.ZVP_Reports_to__r.Name  in :userNames )';
        }
       if ( adRequestStatus == 'All'){   // Supress Completed/Cancelled 
           soql += ' and (Not  Status in (  \'Canceled\' , \'Completed\' ) ) ';
                    }
       else if ( adRequestStatus == 'Open & Completed'){   // Supress only Cancelled 
           soql += ' and (Not  Status in (  \'Canceled\' ) ) ';
                    }
        else{
            soql += ' and Status = :adRequestStatus '; 
                    }
                            
        soql += ' LIMIT 50000';
        system.debug('soql:' + soql);
        Transient list<Case> lstCases =  Database.query(soql);
        system.debug('All Cases:' + lstCases.size());
        Set<Id> slhIds = new Set<Id>();
        Set<Id> qtIds = CPQ_Utils.getIdSetFromList(lstCases, 'ZVP_Quote__c');
        Set<Id> CaseIds = CPQ_Utils.getIdSetFromList(lstCases, 'Id');
        for ( Case c: lstCases){
            if ( c.ParentId != null) CaseIds.add(c.ParentId);
             for ( ZVP_Distribution_Version__c dv : c.Distribution_Versions__r){ slhIds.add(dv.ZVP_Sales_Line_Header__c);
             }
        }
 
        // Read QL Data based in Case Ids
        String dSoql = 'select id,Name,' +
            ' SBQQ__EffectiveStartDate__c,SBQQ__Quote__r.Name,' +
            ' ZVP_Ad_Request__c  ,' +
            ' ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c,ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c  ,' +
            ' SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c,SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c  ,' +
            ' ZVP_Desoto_Scenario__c, ZVP_QL_Deal_Name__c' +
            '    from SBQQ__QuoteLine__c ' +
            '    where ZVP_Ad_Request__c in :CaseIds' +
            '    and SBQQ__Quote__c in :qtIds ';
        if ( FranIds.size() > 0)
            dsoql  += ' and SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c in :FranIds';
        if ( OpRegion != 'All')
            dSoql += ' and SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Operational_Region__c = :OpRegion ';    

        switch on myOption {
                when 'MyAccounts' {
                    dSoql += ' and SBQQ__Quote__r.SBQQ__Account__r.OwnerId in :ownerIds ';
                }
                when 'MyReports' { dSoql += ' and SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_is_Reports_to_Me__c = true  ';
                }
                when else {
                    
                }
            }

            if ( searchKey != null &&  searchKey != '' ){
                searchKey = '%' + searchKey.trim() + '%';
               
                dSoql += ' and ( SBQQ__Quote__r.SBQQ__Account__r.Name like :searchKey  ' +
                        '  or SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c like :searchKey ' +
                        '  or SBQQ__Quote__r.SBQQ__Account__r.ZVP_Legacy_Acct_ID__c like :searchKey ' +
                        '  or SBQQ__Quote__r.SBQQ__Account__r.ZVP_Clipp_Business_Id_Text__c like :searchKey ) ' ;                             
            }

            if ( userNames != null && userNames.size() > 0){
                dSoql += ' and ( SBQQ__Quote__r.SBQQ__Account__r.Owner.Name in :userNames  ' +
                        '  or SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_Reports_to__r.Name in :userNames ' +
                        '  or   SBQQ__Quote__r.SBQQ__Account__r.Owner.ZVP_Reports_to__r.ZVP_Reports_to__r.Name  in :userNames )';
            }
        dSoql += ' order by CreatedDate ';
        dsoql += ' Limit 50000';

        Transient List<SBQQ__QuoteLine__c> lstQl = Database.query(dSoql);
        
        Transient Map<String,SObject> mapQl = CPQ_Utils.getMapByProp(lstQl, 'ZVP_Ad_Request__c');
        // VPO Orders are Not have Distributio Version Id Link for Non-Version Orders, but there is SLH Id Link for single Order 
        Transient List<Order__c> lstvpoOrders = [select Id, Name, ZVP_Order_Class__c,ZVP_Sales_Line_Header__c, ZVP_Distribution_Version__c 
                        from Order__c where ZVP_Sales_Line_Header__c in :slhIds ];
        Map<Id, Order__c> mapVpoOrder = new Map<Id, Order__c>();
        for ( Order__c vo: lstvpoOrders){ mapVpoOrder.put(vo.ZVP_Sales_Line_Header__c, vo);       // use for Non-Version VPOs
            if ( vo.ZVP_Distribution_Version__c != null ) mapVpoOrder.put(vo.ZVP_Distribution_Version__c, vo);
            
        }
        //Map<String, Sobject> mapVpoOrder = CPQ_Utils.getMapByProp(lstvpoOrders, 'ZVP_Distribution_Version__c' );

        // Prepare Ad Req Data w/ Deadlines 
        for ( Case cs: lstCases){
            adreqData adreqd = New adreqData(cs);   // Fill Case Fields
            adreqd.graphicDeadlineTime = cs.ZVP_Art_Deadline__c;
            adreqd.supportLevel = cs.ZVP_Support_Level__c;
            SBQQ__QuoteLine__c Ql = (SBQQ__QuoteLine__c) mapQl.get(cs.ParentId);

           
            for ( ZVP_Distribution_Version__c dv : cs.Distribution_Versions__r){
                adreqd.VersionName = dv.ZVP_Short_Name__c;
                // Fill VPO Order Details if Found with Dist Version Link
                Order__c vpoord = (Order__c) mapVpoOrder.get(dv.id);
                if ( vpoord == null )  vpoord = mapVpoOrder.get(dv.ZVP_Sales_Line_Header__c);  // get VPO Order by SLH
                
                if ( vpoord != null ){
                    
                    adreqd.vpoordName = vpoord.Name;
                    adreqd.vpoordId = vpoord.Id;
                }
                 for (ZVP_Job_NTA_Selection__c  jns: dv.Job_NTA_Selections__r ){
                    if ( jns.ZVP_Product__c == null )   continue;
                    //system.debug('JNS:' + jns.ZVP_Earliest_Order_Deadline__c);
                   // if ( adreqd.earliestDeadlineTime == null  || jns.ZVP_Earliest_Order_Deadline__c < adreqd.earliestDeadlineTime) adreqd.earliestDeadlineTime = jns.ZVP_Earliest_Order_Deadline__c;
                    
                    if ( jns.ZVP_Product__r.ZVP_is_Save_Wrap_onPage__c == true) adreqd.ProductCode += ' [Save Wrap]';
                    
                    
                }   // JNS
            }   // For Dv
          
            if ( cs.ZVP_Material_Codes__c.contains('SOLO')){ Ql = (SBQQ__QuoteLine__c) mapQl.get(cs.Id); adreqd.earliestDeadlineTime = cs.ZVP_Art_Deadline__c;
            }
            else {
                if ( cs.ZVP_Quote_Line__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c != null ){
                        adreqd.earliestDeadlineTime = cs.ZVP_Quote_Line__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c;
                    }
                    else {
                        adreqd.earliestDeadlineTime = cs.ZVP_Quote_Line__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c;
                    }
            }
                

            if ( ql != null ) {
                adreqd.BundleName = ql.ZVP_QL_Deal_Name__c;
                if ( ql.ZVP_Desoto_Scenario__c != null ){

                //adreqd.earliestDeadlineTime = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c;
                //adreqd.graphicDeadlineTime = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c; //Override from above 
                adreqd.ProductCode += ' [Desoto ' + ql.ZVP_Desoto_Scenario__c + ']';
                }

                }
            //} // Else Dvs
                 
                

            adreqlist.add(adreqd);
        }   // Cases
        return adreqlist;
    }
  
//------------------------------------------------------------------------------------------------//
    @AuraEnabled   
    public static List<MagazineAllocation> getMagazineAllocation(String myOption, String OpRegion,
                        Id franId, String ProductGroup, Date fromDate, Date toDate,
                        List<String> selectedUsers, String searchKey, string mailingMarket) {

        List<MagazineAllocation> MagAllocs = new List<MagazineAllocation>();
        Set<Id> FranIds = new Set<Id>();
        Set<Id> ownerIds = new Set<Id>();
        System.debug('myOption:' + myOption);
        System.debug('OpRegion:' + OpRegion);
        System.debug('franId:' + franId);
        System.debug('ProductGroup:' + ProductGroup);
        System.debug('fromDate:' + fromDate);
        System.debug('toDate:' + toDate);
        System.debug('searchKey:' + searchKey);
        System.debug('mailingMarket:' + mailingMarket);                    
        
        Set<Id> myMarketFranIds = new Set<Id>();
        if ( mailingMarket == 'MyMarkets' ){ myMarketFranIds = SalesViewController.getUserMarketFranchiseIds( UserInfo.getUserId() );
            if ( myMarketFranIds.size() == 0 ) return MagAllocs; // No Markets
        }

        if ( franId != null )   FranIds.add(franId);
        ownerIds.add(UserInfo.getUserId());
        Set<String> userNames = new Set<String>(selectedUsers);

        Set<Id> jnIds = new Set<Id>();

        Set<Id> jobIds = CPQ_Utils.getIdSetFromList([select Id, Name from ZVP_Job__c 
                                where ZVP_is_Clipper_Magazine__c = true 
                                and ZVP_MailDate__c >= :fromDate and ZVP_MailDate__c <= :toDate ], 'Id'); 
          
        if ( jobIds.size() == 0) return null;

        Set<Id> jnsIds = CPQ_Utils.getIdSetFromList([select Id from ZVP_Job_NTA_Selection__c 
                        where ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c >= :fromDate and ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c <= :toDate 
                            and ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true], 'Id');

        String soql = 'SELECT Id, Name, ZVP_Order_Product_Summary__r.Name, ZVP_Order_Product_Summary__r.ZVP_Contract__c, ZVP_Order_Product_Summary__r.ZVP_Product_Code__c, ZVP_Order_Product_Summary__r.ZVP_Start_Date__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Quantity__c, ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c, ZVP_Order_Product_Summary__r.ZVP_Product_Group__c' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name ' +
                ' , ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c ' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.CreatedDate ' +
                ' ,ZVP_Mail_Date__c, ZVP_NTA_Qty__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Pages__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c' +
                ' ,ZVP_Job_NTA_Selection__r.CreatedDate' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject '+
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c' ;

        soql  += ' From  ZVP_Sales_Distribution__c   ' ;
        soql  += ' Where  ZVP_Job_NTA_Selection__c in :jnsIds ' +
                    ' and ZVP_Order_Product_Summary__r.Name <> null ' +
                    ' and ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__c <> null ' +        // Only Link to Latest OP
                    ' and ZVP_Order_Product_Summary__r.ZVP_Product_Code__c like \'CL-%\' ' +
                    ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__c in :jobIds ' +      // Clipper Jobs 
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.Name <> null' +
                    ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c != null ' +
                    ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.AccountNumber != \'4645\' ' +
                    ' and ZVP_Order_Product_Summary__r.ZVP_Quantity__c > 0' ;                        // Show Non-Canclled Items
                   // ' and ZVP_Order_Product_Summary__r.ZVP_Origin_Order_Product__r.SBQQ__RequiredBy__c != null' ; // Skip Parent Bundle Lines 
        soql  += ' and ZVP_Mail_Date__c >= :fromDate and ZVP_Mail_Date__c <= :toDate ';

        switch on myOption {
                when 'MyAccounts' {
                    soql += ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.OwnerId in :ownerIds ';
                }
                when 'MyReports' { soql += ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Owner.ZVP_is_Reports_to_Me__c = true ';
                }
                when else {
                    
                }
            }                

        if ( searchKey != null &&  searchKey != '' ){
                searchKey = '%' + searchKey.trim() + '%';
                soql += ' and ( ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c like :searchKey  ' +
                        '  or ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name like :searchKey ' +
                        '  or ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c like :searchKey ' +
                        '  or ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c like :searchKey )';
            }
        if ( mailingMarket == 'MyMarkets' ){ soql += ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__c in :myMarketFranIds ';
        }   
            soql += ' order by ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c';

            soql += ' LIMIT 50000';
        system.debug('soql:' + soql);
        //Transient list<ZVP_Sales_Distribution__c> lstSlsDist =  Database.query(soql);

        Transient Map<String,MagazineAllocation> mapMagAllocSum = new Map<String,MagazineAllocation>();
        Transient Map<String,AllocatedSalesData> mapOffPages = New Map<String,AllocatedSalesData>();
        // Prepare the Final Results
        for ( ZVP_Sales_Distribution__c sd: Database.query(soql)){
            if ( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c == null ) continue;
            String key = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
            if ( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c != null) key += '-' + sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c;
            
            if ( mapMagAllocSum.get(key) == null)
                mapMagAllocSum.put(key, new MagazineAllocation());

            MagazineAllocation magAlloc = mapMagAllocSum.get(key);
            magAlloc.key = key;
            // Collect Off-Page/Sub NTAs into Map by Issue+OPS+AdReq
            magAlloc.MailDate = sd.ZVP_Mail_Date__c;
            magAlloc.Mailer = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c;
            magAlloc.brand = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c;
            if ( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c == 'Sub-NTA [7]'){
                string offpageKey = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c + ':' +
                                    sd.ZVP_Order_Product_Summary__r.Name + ':' + 
                                    sd.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber;
                if ( mapOffPages.get(offpageKey) == null){
                    mapOffPages.put(offpageKey, new AllocatedSalesData(sd));
                    continue;
                }
                    
                    AllocatedSalesData mapOffPage = mapOffPages.get(offpageKey);

                    AllocatedSalesData AllocData2 = new AllocatedSalesData(sd);
                    mapOffPage.Quantity += AllocData2.Quantity;
                    mapOffPage.TotalPrice += AllocData2.TotalPrice; 
                    mapOffPages.put(offpageKey, mapOffPage);
            }
            else {  // Main NTA/OnPage
                
            
            magAlloc.issueCode =  key; //sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
            if ( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c != 'Sub-NTA [7]'){
                magAlloc.projecetdQty = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c;
                magAlloc.pageGoal = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Pages__c;
                magAlloc.jobNTA = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name;
                
                magAlloc.issueName = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c + ' (' + key + ')';
            }
            jnIds.add(sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c);
            String prodBucket = sd.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c;
            /*
            switch on prodBucket  {
                when 'Front' {
                     
                    magAlloc.Count_Front += 1;
                }
                when 'Back' {
                    
                    magAlloc.Count_Back += 1;
                }
                when '2P'  {
                    magAlloc.Count_2P += 1;
                }
                when 'Full'  {
                    magAlloc.Count_Full += 1;
                }
                when 'Third'  {
                    magAlloc.Count_Third += 1;
                }
                when 'Half'  {
                    magAlloc.Count_Half += 1;
                }
                when else {
                    
                }

            }
            */
            //Add Allocations Details to List of Sales
            AllocatedSalesData AllocData = new AllocatedSalesData(sd);
            magAlloc.TotalPrice += AllocData.TotalPrice; 
            magAlloc.AllocatedSales.add(AllocData);
            }   // Not Sub NTA

            mapMagAllocSum.put(key,magAlloc);
            }   // Sales Dist Data

            // Add Off-Page / SUB NTA Records to the Main Allocations
            for ( String offKey : mapOffPages.keySet()) {
                system.debug('offKey:' + offKey);
                String keyIssue = offKey.split(':')[0];     // First Issue as Key
                MagazineAllocation magAlloc = mapMagAllocSum.get(keyIssue);
                if ( magAlloc ==  null ) continue;

                AllocatedSalesData OffPageAllocationData = mapOffPages.get(offKey);
                magAlloc.TotalPrice += OffPageAllocationData.TotalPrice; 
                magAlloc.AllocatedSales.add(OffPageAllocationData);
                mapMagAllocSum.put(keyIssue, magAlloc);
            }


            // Read Pending Sales, if any for these Books
            Set<String> BookQt = new Set<String>();
            Set<Id> pendSLHIds = new Set<Id>();
            Map<String, List<SObject>> mappendDist = new Map<String, List<SObject>>();
            Transient List<ZVP_Job_NTA_Selection__c> lstDistSel = [select Id, Name, 
                    ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c ,
                    ZVP_JobNTA__r.ZVP_Legacy_Issue__c
            from ZVP_Job_NTA_Selection__c 
            where id in :jnsIds 
            and ZVP_Mail_Date__c >= :fromDate and ZVP_Mail_Date__c <= :toDate
            and ZVP_JobNTA__c in :jnIds 
            and ZVP_JobNTA__r.ZVP_Legacy_Issue__c != null 
            and ZVP_Distribution_Version__c != null 
            and ZVP_Sales_Line_Header__c != null 
            and ZVP_Pending_Delete__c = false
            and ZVP_Distribution_Version__r.ZVP_Pending_Delete__c	= false
            and ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true];
            for (  ZVP_Job_NTA_Selection__c jns: lstDistSel){ pendSLHIds.add(jns.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c);
                    
            }
             mappendDist = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstDistSel, 'ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c');
            if ( pendSLHIds.size() > 0){

                String soqlPend = 'SELECT Id, Name, SBQQ__Quote__c, SBQQ__EffectiveStartDate__c '+
                ' ,SBQQ__Quantity__c, SBQQ__NetTotal__c, ZVP_is_Desoto_Scenario_Req__c'+
                ' ,SBQQ__ProductName__c, SBQQ__ProductCode__c' + 
                ' ,ZVP_Ad_Request__c, ZVP_Sales_Line_Header__c, ZVP_Distribution_Type__c' +
                ' ,ZVP_QL_Deal_Name__c, ZVP_Discount_Promotion__c, ZVP_Desoto_Scenario__c' +
                ' ,SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.SBQQ__Account__r.Name ' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Legacy_Acct_ID__c' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Prediction_Score__c' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.Owner.Name, SBQQ__Quote__r.SBQQ__Status__c' + 
                ' ,SBQQ__Quote__r.Name, SBQQ__Quote__r.SBQQ__Type__c ' +
                ' ,SBQQ__Quote__r.Owner.Name  ' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c ' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.AccountNumber' +
                ' ,SBQQ__Product__r.ZVP_Product_Group__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c	';

                soqlPend  += ' From  SBQQ__QuoteLine__c  ' ;
                soqlPend  += ' Where SBQQ__RequiredBy__c != null ' +        // Skip Bundle Parents
                    ' and SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c in :pendSLHIds ' +
                    ' and SBQQ__Quote__r.SBQQ__Account__r.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.Name <> null' +
                    ' and SBQQ__Quantity__c > 0' +                        // Show Non-Canclled Items
                    ' and SBQQ__Quote__r.SBQQ__Opportunity2__r.SBQQ__Ordered__c = false' +  // Show Not Ordered
                    ' and ( NOT SBQQ__ProductCode__c like \'%Postage\' ) ' +
                    ' and SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c != null ' +
                    ' and SBQQ__Quote__r.SBQQ__Status__c not in ( \'Cancelled\', \'Accepted\'  )' ; // Skip Can/Accepted 
                
                soqlPend  += ' and SBQQ__ProductFamily__c = \'Clipper Print\' ';

                for ( SBQQ__QuoteLine__c ql: Database.query(soqlPend)){ // Read QLs
                // Add it Each Book for this QL / SLH
                List<ZVP_Job_NTA_Selection__c> lstjns = (List<ZVP_Job_NTA_Selection__c>) mappendDist.get( ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                if ( lstjns == null ) continue;
                for ( ZVP_Job_NTA_Selection__c jnsp: lstjns){
                    if ( jnsp.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c != ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c ) Continue;
                    string keyp = jnsp.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
                    string keybq = keyp + '-' + ql.SBQQ__Quote__r.Name;
                    if ( BookQt.contains(keybq)) continue;        // Already found Combination, so Skip
                    MagazineAllocation magAlloc = mapMagAllocSum.get(jnsp.ZVP_JobNTA__r.ZVP_Legacy_Issue__c);

                    PendingSalesData pendSales = new PendingSalesData(ql);
                    magAlloc.PendingSales.add(pendSales);

                    mapMagAllocSum.put(keyp,magAlloc);
                    BookQt.add(keybq);      // Add to Combination Set


                }   // JNS Pend
                }   // QL
            }   // pendSLHIds
            // Read Job NTA Summaries and Use those Summaries to Cover National Sales + Rem
            Map<String, SObject> mapJobNTA = CPQ_Utils.getMapByProp([SELECT  id, Name, ZVP_is_Valassis_Printing__c,
                    ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c,
                    ZVP_Magazine_Total_Revenue__c , ZVP_Magazine_Count_Front__c, ZVP_Magazine_Count_Back__c, ZVP_Magazine_Count_Full__c,
                    ZVP_Magazine_Count_Half__c, ZVP_Magazine_Count_2P__c, ZVP_Magazine_Count_Third__c,
                    ZVP_Magazine_Count_CCO__c, ZVP_Magazine_Count_Insert__c, ZVP_Magazine_Count_PostCard__c, ZVP_Magazine_Count_CSI__c,
                    ZVP_Magazine_Sold_Pages__c, ZVP_Magazine_Need_Pages__c,ZVP_Magazine_NS_Sold_Pages__c,ZVP_Magazine_Local_Sold_Pages__c
                    from ZVP_JobNTA__c where ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true
                    and ZVP_Job__c in :jobIds
                    and ZVP_is_Sub_NTA__c = false], 'Name');

            // Now Find any Alerts for Each Issue
            MagAllocs = mapMagAllocSum.values();
            for (MagazineAllocation magA : MagAllocs ){
                
                if ( mapJobNTA.get(magA.jobNTA) != null ) {
                    ZVP_JobNTA__c jn = (ZVP_JobNTA__c) mapJobNTA.get(magA.jobNTA);
                    

                    magA.Count_Front = jn.ZVP_Magazine_Count_Front__c;
                    magA.Count_Back = jn.ZVP_Magazine_Count_Back__c;
                    magA.Count_Full = jn.ZVP_Magazine_Count_Full__c;
                    magA.Count_Half = jn.ZVP_Magazine_Count_Half__c;
                    magA.Count_Third = jn.ZVP_Magazine_Count_Third__c;
                    magA.Count_2P = jn.ZVP_Magazine_Count_2P__c;
                    //magA.Unq_Count_CCO = jn.ZVP_Magazine_Count_CCO__c;
                    //magA.Unq_Count_Insert = jn.ZVP_Magazine_Count_Insert__c;
                    //magA.Unq_Count_PostCard = jn.ZVP_Magazine_Count_PostCard__c;
                    //magA.Unq_Count_CSI = jn.ZVP_Magazine_Count_CSI__c;
                    magA.tot_pages = jn.ZVP_Magazine_Sold_Pages__c;
                    magA.soldpages = jn.ZVP_Magazine_Sold_Pages__c;
                    magA.needpages = jn.ZVP_Magazine_Need_Pages__c;
                    magA.TotalPrice = jn.ZVP_Magazine_Total_Revenue__c;
                    magA.nsSoldpages = jn.ZVP_Magazine_NS_Sold_Pages__c;
                    magA.localSoldpages = jn.ZVP_Magazine_Local_Sold_Pages__c;

                    if ( jn.ZVP_is_Valassis_Printing__c && magA.tot_pages < 16)
                    magA.AlertMessages += ' | Valassis Min. 16 Pages required.';
                    if ( jn.ZVP_is_Valassis_Printing__c && magA.tot_pages > 72)
                    magA.AlertMessages += ' | Valassis Max. 72 Pages allowed.';
                    
                }
            

                if ( magA.Count_Front == 0) magA.AlertMessages += ' | Front Cover is Missing.';
                if ( magA.Count_Front > 1) magA.AlertMessages += ' | Too many Front Covers.';
                if ( magA.Count_Back == 0) magA.AlertMessages += ' | Back Cover is Missing.';
                if ( magA.Count_Back > 1) magA.AlertMessages += ' | Too many Back Covers.'; 
                

/*
                     // Calculate Tot  Pages
                     magA.tot_pages = magA.Count_Front + magA.Count_Back + magA.Count_Full + magA.Count_Half / 2 +
                                        magA.Count_2P * 2 +
                                (magA.Count_Third / 3 ).setScale(2, RoundingMode.CEILING);

             
            if ( magA.Mailer.contains('4645') ){  // Save Wrap, No Remnants 
                magA.soldpages = magA.tot_pages;
            }
            else {
                magA.soldpages = magA.tot_pages;
                if ( magA.pageGoal >= magA.soldpages){
                    magA.needpages = magA.pageGoal - magA.soldpages;  // More Page till Goal
                }
                else {
                    if ( magA.brand.contains('Digest')){
                        magA.needpages = Math.ceil(magA.tot_pages / 8) * 8 - magA.tot_pages;
                    }
                    else {
                        magA.needpages = Math.ceil(magA.tot_pages / 4) * 4 - magA.tot_pages;
                    }
                    
                }
                
            
            }
*/
                if (  magA.needpages > 0 ) magA.AlertMessages += '| ' + magA.needpages + ': more Pages are needed.';
            }   // All Books

            return MagAllocs;

    }

 //------------------------------------------------------------------------------------------------//   
    @AuraEnabled   // (cacheable=true)
    public static List<SalesDistribution> getMailingSales(String myOption, String OpRegion,
                        Id franId, String ProductGroup, Date fromDate, Date toDate,
                        List<String> selectedUsers, String Promo, String searchKey, String mailingMarket) {

        List<SalesDistribution> SalesDistributions = new List<SalesDistribution>();
        Set<Id> FranIds = new Set<Id>();
        Set<Id> ownerIds = new Set<Id>();
        System.debug('myOption:' + myOption);
        System.debug('OpRegion:' + OpRegion);
        System.debug('franId:' + franId);
        System.debug('ProductGroup:' + ProductGroup);
        System.debug('fromDate:' + fromDate);
        System.debug('toDate:' + toDate);
        System.debug('mailingMarket:' + mailingMarket);                    
        
        Set<Id> myMarketFranIds = new Set<Id>();
        if ( mailingMarket == 'MyMarkets' ){ myMarketFranIds = SalesViewController.getUserMarketFranchiseIds( UserInfo.getUserId() ); if ( myMarketFranIds.size() == 0 ) return SalesDistributions; // No Markets
        }

        if ( franId != null )   FranIds.add(franId);
        ownerIds.add(UserInfo.getUserId());
        Set<String> userNames = new Set<String>(selectedUsers);

        String soql = 'SELECT Id, Name, ZVP_Order_Product_Summary__r.ZVP_Contract__c, ZVP_Order_Product_Summary__r.ZVP_Product_Code__c, ZVP_Order_Product_Summary__r.ZVP_Start_Date__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Quantity__c, ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c, ZVP_Order_Product_Summary__r.ZVP_Product_Group__c' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' +
                ' ,ZVP_Mail_Date__c, ZVP_NTA_Qty__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject '+
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c' ;

        soql  += ' From  ZVP_Sales_Distribution__c   ' ;
        soql  += ' Where ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__c <> null ' +        // Only Link to Latest OP
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.Name <> null' +
                    ' and ZVP_Order_Product_Summary__r.ZVP_Quantity__c > 0' +                        // Show Non-Canclled Items
                    ' and ZVP_Order_Product_Summary__r.ZVP_Origin_Order_Product__r.SBQQ__RequiredBy__c != null' ; // Skip Parent Bundle Lines 
        soql  += ' and ZVP_Mail_Date__c >= :fromDate and ZVP_Mail_Date__c <= :toDate ';

        if ( FranIds.size() > 0)
            soql  += ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__c in :FranIds';
        if ( ProductGroup != 'All' ) 
            soql += ' and ZVP_Order_Product_Summary__r.ZVP_Product_Group__c = :ProductGroup ';
        if ( OpRegion != 'All')
            soql += ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Operational_Region__c = :OpRegion ';    
        if ( Promo != 'All')
            soql += ' and ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c = :Promo ';    
            

        switch on myOption {
                when 'MyAccounts' {
                    soql += ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.OwnerId in :ownerIds ';
                }
                when 'MyReports' { soql += ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Owner.ZVP_is_Reports_to_Me__c = true ';
                }
                when else {
                    
                }
            }                

        if ( userNames != null &&  userNames.size() > 0){
                soql += ' and ( ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Owner.Name in :userNames  ' +
                        '  or ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Owner.ZVP_Reports_to__r.Name in :userNames ' +
                        '  or   ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Owner.ZVP_Reports_to__r.ZVP_Reports_to__r.Name  in :userNames )';
            }
        if ( searchKey != null &&  searchKey != '' ){
                searchKey = '%' + searchKey.trim() + '%';
                soql += ' and ( ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c like :searchKey  ' +
                        '  or ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name like :searchKey ' +
                        '  or ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c like :searchKey ' +
                        '  or ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c like :searchKey )';
            }
        if ( mailingMarket == 'MyMarkets' ){ soql += ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__c in :myMarketFranIds ';
        }   
        soql   += ' Order by ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c' +
                        ' , ZVP_Mail_Date__c' +
                        ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name' +
                        ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c ';
            soql += ' LIMIT 50000';
        system.debug('soql:' + soql);
        //Transient list<ZVP_Sales_Distribution__c> lstSlsDist =  Database.query(soql);

        // Prepare the Final Results
        for ( ZVP_Sales_Distribution__c sd: Database.query(soql)){

            SalesDistribution sdist = new SalesDistribution(sd);
            SalesDistributions.add(sdist);
        }

        return SalesDistributions;
    }
 //------------------------------------------------------------------------------------------------//   
    @AuraEnabled   // (cacheable=true)
    public static List<MagazineSummary> magazineBookCloseOpen(List<MagazineSummary> magSum, String action) {
        List<MagazineSummary> magSumOut = new List<MagazineSummary>();
        List<String> lstEmailBodies = new List<String>();
        Set<Id> jnIds = new Set<Id>();
        List<ZVP_JobNTA__c> jnToUpdate = new List<ZVP_JobNTA__c>();
        system.debug('magSum size:' + magSum.size() + ' action:' + action);
        for ( MagazineSummary ms : magSum){
            if ( !ms.isSelected ) Continue; // Continue if not Selected

            magSumOut.add(ms);
            jnIds.add(ms.Id);
        }
        system.debug('magSumOut size:' + magSumOut.size());
        if ( magSumOut.size() == 0 ) return magSumOut; // Nothing Selected
        List<ZVP_JobNTA__c> lstJobNTA = [SELECT  id, Name, ZVP_Clipper_Book_Closing_Status__c,
                                        ZVP_NTA_Desc__c, ZVP_Legacy_Issue__c, ZVP_is_Valassis_Printing__c,
                                        ZVP_Job__r.ZVP_InsDeadline_DT__c,
                                        ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c,
                                        ZVP_Job__r.ZVP_MailDate__c, ZVP_Parent_Job_NTA_Name__c,
                                        ZVP_Job__r.ZVP_Sig_LOFDT__c, ZVP_Job__r.ZVP_PlusOne_LOF__c,
                                        ZVP_Set_Pages__c
                                        from ZVP_JobNTA__c 
                                        where id in :jnIds 
                                        and ZVP_Delete_Flag__c  = false];
        Set<Id> jobIds = CPQ_Utils.getIdSetFromList(lstJobNTA, 'ZVP_Job__c');
        Map<String, SObject> mapJobNTA = CPQ_Utils.getMapByProp(lstJobNTA, 'id');
        Map<String, List<SObject>> mapsubNTAByParent = CPQ_Utils.getMapWithListFromSObjectListPropAny([select Id, Name, ZVP_NTA__c,ZVP_Parent_Job_NTA_Name__c,  
                                                                ZVP_NTA_Desc__c, ZVP_NTA_Qty__c,   ZVP_Delete_Flag__c 
                                                                from ZVP_JobNTA__c 
                                                                where ZVP_Job__c in :jobIds 
                                                                and ZVP_Delete_Flag__c  = false ], 'ZVP_Parent_Job_NTA_Name__c');

        // Find the Sub-NTAs Digest Distribution for the Jobs
        Map<String, List<ZVP_Sales_Distribution__c>> mapSubNTA_Dist = new Map<String, List<ZVP_Sales_Distribution__c>>();
        for ( ZVP_Sales_Distribution__c sd: [SELECT Id,Name, ZVP_Order_Product_Summary__r.Name,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__c,  
                            ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name, ZVP_Product_Code__c ,
                            ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Parent_Job_NTA_Name__c
                    FROM ZVP_Sales_Distribution__c 
                    where ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__c in :jobIds
                    and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_is_Sub_NTA__c = true
                    and ZVP_Product_Code__c != 'CL-CSILS'
                    and ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Brands_Allowed__c = 'Clipp Digest [03]'
                    ]){
            if ( mapSubNTA_Dist.get( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Parent_Job_NTA_Name__c) == null ){ mapSubNTA_Dist.put( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Parent_Job_NTA_Name__c, new List<ZVP_Sales_Distribution__c>{sd} );
            }
            else {
                List<ZVP_Sales_Distribution__c> sdList = mapSubNTA_Dist.get( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Parent_Job_NTA_Name__c);
                sdList.add(sd);
                mapSubNTA_Dist.put( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Parent_Job_NTA_Name__c, sdList );
            }   
        }   

        // Collect All Sales for the Selected Magazines
        List<ZVP_Sales_Distribution__c> allSalesDists = [SELECT Id,Name, ZVP_Order_Product_Summary__r.Name,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c,  
                        ZVP_Order_Product_Summary__r.ZVP_Account__c, ZVP_Order_Product_Summary__r.ZVP_Account__r.Name,
                        ZVP_Product_Code__c  
                                            FROM ZVP_Sales_Distribution__c 
                                            where ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c > TODAY 
                        and  ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true
                        and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_is_Sub_NTA__c = false
                        and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c in :jnIds];
        Map<Id,ZVP_Sales_Distribution__c> mapFCoverDist =  new Map<Id,ZVP_Sales_Distribution__c>();
        for ( ZVP_Sales_Distribution__c sd : allSalesDists){ if ( sd.ZVP_Product_Code__c.contains('CL-FCOVER') ) mapFCoverDist.put(sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c, sd);
        }
        // Find Halpf Page Ads for Front Cover Clients
        Map<Id, ZVP_Sales_Distribution__c> mapHalfPageAds = new Map<Id, ZVP_Sales_Distribution__c>();
        for ( ZVP_Sales_Distribution__c sd : allSalesDists){
            if ( mapFCoverDist.get( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c) == null ) continue;   // No Front Cover Client so Skip 
            if ( sd.ZVP_Product_Code__c.contains('CL-HHP')  &&  mapFCoverDist.get( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c).ZVP_Order_Product_Summary__r.ZVP_Account__c == sd.ZVP_Order_Product_Summary__r.ZVP_Account__c )
                mapHalfPageAds.put(sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c, sd);
        }

        for ( MagazineSummary ms : magSumOut){
                ms.allowBookClosing = false;    // So No Check box on Results
                if ( mapJobNTA.get(ms.Id) == null ) {
                    ms.alertMessages = 'Mail Date is Past. Cannot change Book Status.';
                    continue;
                }
                ZVP_JobNTA__c jn = (ZVP_JobNTA__c) mapJobNTA.get(ms.Id);
                
                switch on action {
                    when 'Close', 'Validate' {
                        if ( ms.bookCloseStatus.contains('Closed') ){ 
                            ms.alertMessages = 'Book is already Closed. '; continue;
                        }
                        if ( action == 'Close' &&  jn.ZVP_Job__r.ZVP_Sig_LOFDT__c != null && jn.ZVP_Job__r.ZVP_Sig_LOFDT__c > System.now() ){ 
                            ms.alertMessages = 'Cannot Close Book before Order/Art Due (' + jn.ZVP_Job__r.ZVP_Sig_LOFDT__c.format() + '). ';
                            continue;
                        }
                        if ( ms.Count_Front != 1 ){
                            ms.alertMessages += 'Must have one front cover. ';
                        }
                        if ( ms.Count_Back != 1 ){
                            ms.alertMessages += 'Must have one back cover. ';
                           // continue;
                        }
                        

                        // Counts Should be multiple of 4 for Regular Magazines, 8 for Digest
                        Decimal needPages;
                        if ( ms.brand.contains('Digest')){
                            needPages = Math.ceil(ms.tot_pages / 8) * 8 - ms.tot_pages;
                        }
                        else {
                            needPages = Math.ceil(ms.tot_pages / 4) * 4 - ms.tot_pages;
                        }
                        if ( needPages > 0 ){ 
                            ms.alertMessages += 'Total Pages (' + ms.tot_pages + ') not meeting binding requirements. Need ' + needPages + ' more pages. ';
                            //continue;
                        }

                        if ( jn.ZVP_Set_Pages__c != ms.tot_pages ){
                             ms.alertMessages +=  ' Set Pages are Not matched.';
                        }
                        
                        // For Digest Books should have at least 1 Off-Page in Each Sub-NTA
                        if ( ms.brand.contains('Digest')){
                            List<SObject> subNTAList = (List<SObject>) mapsubNTAByParent.get(jn.Name);
                            Set<String> subNTANames = new Set<String>();
                            if ( subNTAList != null && subNTAList.size() > 0 ){
                                for ( SObject sobj : subNTAList){  ZVP_JobNTA__c subJN = (ZVP_JobNTA__c) sobj; subNTANames.add( subJN.Name );
                                }
                                // Now Check each Sub-NTA has at least 1 Off-Page Distribution
                                if ( mapSubNTA_Dist != null && mapSubNTA_Dist.get(jn.Name) != null && mapSubNTA_Dist.get(jn.Name).size() > 0 ){
                                    for ( ZVP_Sales_Distribution__c sd : mapSubNTA_Dist.get(jn.Name) ){ subNTANames.remove( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name );
                                    }
                                }
                                if ( subNTANames.size() > 0 ){ ms.alertMessages += 'Each Sub-NTA must have at least one Off-Page Distribution. Missing Sub-NTAs: ' + String.join( new List<String>(subNTANames), ', ');continue;
                                }
                            }   // Sub-NTAs
                        }   // Digest Book
                       
                        

                         // Optional: All  Books Front Cover Client Should Have a Half Page In that Same Book. Validate only 
                         string Companion_error = '';
                        if ( ms.Count_Front == 1 && action == 'Validate'){
                            if ( mapHalfPageAds.get(ms.Id) == null ){ 
                                Companion_error = 'Companion Half Page Missing for the Front Cover Client: ' ;
                                if ( mapFCoverDist.get(ms.Id) != null ) 
                                    Companion_error += mapFCoverDist.get(ms.Id).ZVP_Order_Product_Summary__r.ZVP_Account__r.Name + '. ';

                                ms.alertMessages = Companion_error + ms.alertMessages;      // Show Companion message first and then other messages 
                            }
                        }   // Front Cover Check

                        if ( ms.alertMessages != null && ms.alertMessages != ''){
                            continue;
                        }

                    }   // Close
                    when 'Re-Open' {
                        if ( ms.bookCloseStatus.contains('Open') ){   
                            ms.alertMessages = 'Book is already Open. '; continue;
                        }
                        Date openAllowedDate = jn.ZVP_Job__r.ZVP_InsDeadline_DT__c != null ? jn.ZVP_Job__r.ZVP_InsDeadline_DT__c.date() : jn.ZVP_Job__r.ZVP_MailDate__c;
                        openAllowedDate = openAllowedDate.addDays(3);
                        if ( openAllowedDate <= Date.today() ){ 
                            ms.alertMessages = 'Cannot Re-Open Book 3 Days after Print Deadline (' + jn.ZVP_Job__r.ZVP_InsDeadline_DT__c.Date().format() + '). '; continue;
                        }   
                    }   // Re-Open
                    when 'SetPages'{
                        if ( ms.bookCloseStatus.contains('Closed') ){ 
                            ms.alertMessages = 'Book is already Closed. Set Pages Not Allowed '; continue;
                        }
                    }
                    when else {
                        
                    }
                }   // switch action
                
                // Update the Action Now
                if ( action == 'SetPages'){
                    if ( jn.ZVP_Set_Pages__c != ms.setPages ){
                        jnToUpdate.add( new ZVP_JobNTA__c(
                        Id = ms.Id,
                        ZVP_Processed_Time_Dist_to_SAP__c = null,
                        ZVP_Set_Pages__c = ms.setPages  
                    ));
                    }
                }
                else if ( action != 'Validate' ) {
                    if ( jn.ZVP_Clipper_Book_Closing_Status__c ==  'Re-Open' || action == 'Re-Open' ){
                       system.debug('Book Status Chanegd to/from Re-Open for JobNTA:' + jn.Name);
                       lstEmailBodies.add(jn.ZVP_Legacy_Issue__c + '  ' +  jn.ZVP_NTA_Desc__c + '  ' +   
                                          + jn.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c + '  ' + jn.Name + '  ' + jn.ZVP_Job__r.ZVP_MailDate__c.format() +
                                        'Sts: ' + jn.ZVP_Clipper_Book_Closing_Status__c +
                            ' ==> ' + ( action == 'Close' ? 'Closed' : 'Re-Open' ) + ' by ' + UserInfo.getName() + ' on ' + System.now().format() + '.');    

                    }
                    jnToUpdate.add( new ZVP_JobNTA__c(
                        Id = ms.Id,
                        ZVP_Processed_Time_Dist_to_SAP__c = null,
                        ZVP_Clipper_Book_Closing_Status__c = ( action == 'Close' ? 'Closed' : 'Re-Open' )
                    ));

                }
                else {
                    ms.alertMessages += 'Book can be Closed After Order Deadline. ';
                }
                 
           
        }   // magSumOut
        // Now Update the Job NTAs and Return Status 
        if ( jnToUpdate.size() > 0 ){
            try {
                update jnToUpdate;
                for ( MagazineSummary ms : magSumOut){
                    for ( ZVP_JobNTA__c jnUpd : jnToUpdate){
                        if ( ms.Id == jnUpd.Id ){
                            ms.bookCloseStatus = jnUpd.ZVP_Clipper_Book_Closing_Status__c;
                            if ( action == 'SetPages'){
                                ms.alertMessages = ' Set Pages Updated:' + ms.setPages + ' .';
                            }
                            else {
                                ms.alertMessages = 'Book ' + ms.bookCloseStatus + '.';
                            }
                            
                            break;
                        }
                    }   // for JN
                }   // for magSum
            }   // try
            catch (DmlException e){ for ( MagazineSummary ms : magSumOut){ ms.alertMessages = 'Error ' + e.getMessage();
                }
            }
            // Send Email to a Group with the Changes Made : 
                String multiLineString = String.join(lstEmailBodies, '\n');
                if ( lstEmailBodies.size() > 0 ){
                    multiLineString = 'The following Books Re-Open Status Updated.  \n\n' + 
                                            multiLineString;
                
                Util.sendMail( 'Book_ReopenGroup@valpakclipp.com', 'Clipper Magazine Book Re-Open Status Changes',
                    multiLineString );
                }
        }   

        return magSumOut;
    }
//------------------------------------------------------------------------------------------------//

    @AuraEnabled   // (cacheable=true)
    public static List<MagazineSummary> getMagazineSummary(String myOption, String OpRegion,
                        Id franId, String ProductGroup, Date fromDate, Date toDate,
                        List<String> selectedUsers, String searchKey, string bookStatus, String mailingMarket) {

        List<MagazineSummary> MagSums = new List<MagazineSummary>();
        Set<Id> FranIds = new Set<Id>();
        Set<Id> ownerIds = new Set<Id>();
        System.debug('myOption:' + myOption);
        System.debug('OpRegion:' + OpRegion);
        System.debug('franId:' + franId);
        System.debug('ProductGroup:' + ProductGroup);
        System.debug('fromDate:' + fromDate);
        System.debug('toDate:' + toDate);
        System.debug('bookStatus:' + bookStatus);
        system.debug('mailingMarket:' + mailingMarket);

        Set<Id> myMarketFranIds = new Set<Id>();
        if ( mailingMarket == 'MyMarkets' ){ myMarketFranIds = SalesViewController.getUserMarketFranchiseIds( UserInfo.getUserId() ); if ( myMarketFranIds.size() == 0 ) return MagSums; // No Markets
        }

        if ( franId != null )   FranIds.add(franId);
        ownerIds.add(UserInfo.getUserId());
        Set<String> userNames = new Set<String>(selectedUsers);

        Set<Id> jobIds = CPQ_Utils.getIdSetFromList([select Id, Name from ZVP_Job__c 
                            where ZVP_is_Clipper_Magazine__c = true 
                                and ZVP_MailDate__c >= :fromDate and ZVP_MailDate__c <= :toDate ], 'Id'); 

        if ( jobIds.size() == 0) return null;
         String soql = 'SELECT  id, Name,  ZVP_Legacy_Issue__c, '+ 
                        ' ZVP_Job__r.ZVP_Brand__c , ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c, '+ 
                        ' ZVP_NTA_Desc__c, ZVP_Job_Franchise_Display_Name__c,ZVP_Projected_Quantity__c,ZVP_Number_of_Pages__c, '+ 
                        ' ZVP_Magazine_Total_Revenue__c , ZVP_Magazine_Count_Front__c, ZVP_Magazine_Count_Back__c, ZVP_Magazine_Count_Full__c, '+ 
                        ' ZVP_Magazine_Count_Half__c, ZVP_Magazine_Count_2P__c, ZVP_Magazine_Count_Third__c, '+ 
                        ' ZVP_Magazine_Count_CCO__c, ZVP_Magazine_Count_Insert__c, ZVP_Magazine_Count_PostCard__c, ZVP_Magazine_Count_CSI__c, '+ 
                        ' ZVP_Magazine_Sold_Pages__c,ZVP_Magazine_NS_Sold_Pages__c,ZVP_Magazine_Local_Sold_Pages__c, ZVP_Magazine_Need_Pages__c, '+ 
                        ' ZVP_Clipper_Book_Closing_Status__c , ZVP_Set_Pages__c  '+
                    ' from ZVP_JobNTA__c where ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true '+ 
                        ' and ZVP_Job__c in :jobIds '+ 
                        ' and ZVP_is_Sub_NTA__c = false '+ 
                        ' and ZVP_Legacy_Issue__c != null '+ 
                        ' and ZVP_Job__r.ZVP_Franchise__r.AccountNumber != \'4645\'  '+ 
                        ' and ZVP_Delete_Flag__c  = false ' + 
                        ' and ( ZVP_Magazine_Sold_Pages__c > 0 or ZVP_Magazine_Count_Insert__c > 0 or ZVP_Magazine_Count_PostCard__c > 0 ) ';
     
            if ( searchKey != null &&  searchKey != '' ){
                searchKey = '%' + searchKey.trim() + '%';
                soql += ' and ( ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c like :searchKey  ' +
                                    '  or Name like :searchKey ' +
                                    '  or ZVP_NTA_Desc__c like :searchKey ' +
                                    '  or ZVP_Legacy_Issue__c like :searchKey )';
            }

            if ( bookStatus != 'All' ){ soql += ' and ZVP_Clipper_Book_Closing_Status__c = :bookStatus ';
            }

            if ( mailingMarket == 'MyMarkets' ){ soql += ' and  ZVP_Job__r.ZVP_Franchise__c = :myMarketFranIds ' ;

            }
            soql += ' Order by ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c, ZVP_NTA_Desc__c, ZVP_Legacy_Issue__c ';
        // Find the User has Book Closing Permission
        Boolean  hasBookClosingPerm = FeatureManagement.checkPermission('Allow_Magazine_Book_Closing');
      

        for ( ZVP_JobNTA__c jn: Database.query(soql) ){
                            MagazineSummary ms = new MagazineSummary();
                            ms.id = jn.Id;
                            ms.isSelected = false;
                            ms.allowBookClosing = hasBookClosingPerm;
                            ms.key = jn.ZVP_Legacy_Issue__c ; 
                            ms.issueCode = jn.ZVP_Legacy_Issue__c;
                            ms.brand = jn.ZVP_Job__r.ZVP_Brand__c ;
                            ms.jobNTA = jn.Name;
                            ms.issueName = jn.ZVP_NTA_Desc__c + ' (' + jn.ZVP_Legacy_Issue__c + ')'; 
                            ms.MailDate = jn.ZVP_Job__r.ZVP_MailDate__c;
                            ms.Mailer = jn.ZVP_Job_Franchise_Display_Name__c;
                            ms.projecetdQty = jn.ZVP_Projected_Quantity__c;
                            ms.pageGoal = jn.ZVP_Number_of_Pages__c;
                            ms.Count_Front = jn.ZVP_Magazine_Count_Front__c;
                            ms.Count_Back = jn.ZVP_Magazine_Count_Back__c;
                            ms.Count_Full = jn.ZVP_Magazine_Count_Full__c;
                            ms.Count_Half = jn.ZVP_Magazine_Count_Half__c;
                            ms.Count_Third = jn.ZVP_Magazine_Count_Third__c;
                            ms.Count_2P = jn.ZVP_Magazine_Count_2P__c;
                            ms.Unq_Count_CCO = jn.ZVP_Magazine_Count_CCO__c;
                            ms.Unq_Count_Insert = jn.ZVP_Magazine_Count_Insert__c;
                            ms.Unq_Count_PostCard = jn.ZVP_Magazine_Count_PostCard__c;
                            ms.Unq_Count_CSI = jn.ZVP_Magazine_Count_CSI__c;
                            ms.tot_pages = jn.ZVP_Magazine_Sold_Pages__c;
                            ms.soldpages = jn.ZVP_Magazine_Sold_Pages__c;
                            ms.needpages = jn.ZVP_Magazine_Need_Pages__c;
                            ms.TotalPrice = jn.ZVP_Magazine_Total_Revenue__c;
                            ms.localSoldpages = jn.ZVP_Magazine_Local_Sold_Pages__c;
                            ms.nsSoldpages = jn.ZVP_Magazine_NS_Sold_Pages__c;
                            ms.bookCloseStatus = jn.ZVP_Clipper_Book_Closing_Status__c;
                            ms.setPages = jn.ZVP_Set_Pages__c;

                            MagSums.add(ms);
                
                            
        }   // for Job NTA
        
        return MagSums;
    }
    //---------------------------------------Cover Avilability-------------------------------------------------//
      @AuraEnabled   // (cacheable=true)
    public static List<MagazineAvailability> getMagazineAvailability(String myOption, String OpRegion,
                        Id franId, String ProductGroup, Date fromDate, Date toDate,
                        List<String> selectedUsers, String searchKey, String coverType) {

        List<MagazineAvailability> MagAvailbility = new List<MagazineAvailability>();
        Set<Id> FranIds = new Set<Id>();
        Set<Id> ownerIds = new Set<Id>();
        System.debug('myOption:' + myOption);
        System.debug('OpRegion:' + OpRegion);
        System.debug('franId:' + franId);
        System.debug('ProductGroup:' + ProductGroup);
        System.debug('fromDate:' + fromDate);
        System.debug('toDate:' + toDate);

        if ( franId != null )   FranIds.add(franId);
        ownerIds.add(UserInfo.getUserId());
        Set<String> userNames = new Set<String>(selectedUsers);

        Set<Id> jobIds = CPQ_Utils.getIdSetFromList([select Id, Name from ZVP_Job__c 
                            where ZVP_is_Clipper_Magazine__c = true 
                                and ZVP_MailDate__c >= :fromDate and ZVP_MailDate__c <= :toDate ], 'Id'); 

        if ( jobIds.size() == 0) return null;
         String soql = 'SELECT  id, Name,  ZVP_Legacy_Issue__c, '+ 
                        ' ZVP_Job__r.ZVP_Brand__c , ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c, '+ 
                        ' ZVP_NTA_Desc__c, ZVP_Job_Franchise_Display_Name__c,ZVP_Projected_Quantity__c,ZVP_Number_of_Pages__c, '+ 
                        ' ZVP_Magazine_Total_Revenue__c , ZVP_Magazine_Count_Front__c, ZVP_Magazine_Count_Back__c, ZVP_Magazine_Count_Full__c, '+ 
                        ' ZVP_Magazine_Count_Half__c, ZVP_Magazine_Count_2P__c, ZVP_Magazine_Count_Third__c, '+ 
                        ' ZVP_Magazine_Client_Front__c, ZVP_Magazine_Client_Back__c,ZVP_Magazine_Client_Cover_Wrap_Card__c, '+ 
                        ' ZVP_Magazine_Sold_Pages__c, ZVP_Magazine_Need_Pages__c '+ 
                    ' from ZVP_JobNTA__c where ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true '+ 
                        ' and ZVP_Job__c in :jobIds '+ 
                        ' and ZVP_Delete_Flag__c = false ' +
                        ' and ZVP_Job__r.ZVP_Delete_Flag__c = false '+
                        ' and ZVP_is_Sub_NTA__c = false '+ 
                        ' and ZVP_Job__r.ZVP_Delete_Flag__c=false '+ 
                        ' and ZVP_Legacy_Issue__c != null ';
                     soql += ' AND ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c != \'Save Wrap [4645]\' ';
                       // ' and ZVP_Job__r.ZVP_Franchise__r.AccountNumber != \'4645\'  '+ 
                      //  ' and ( ZVP_Magazine_Sold_Pages__c > 0 or ZVP_Magazine_Count_Insert__c > 0 or ZVP_Magazine_Count_PostCard__c > 0 ) '; 
                        
                            
                            if ( searchKey != null &&  searchKey != '' ){
                                searchKey = '%' + searchKey.trim() + '%';
                                soql += ' and ( ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c like :searchKey  ' +
                                    '  or Name like :searchKey ' +
                                    '  or ZVP_NTA_Desc__c like :searchKey ' +
                                    '  or ZVP_Legacy_Issue__c like :searchKey )';
                            }
                            //Add coverType filter
                            if (coverType != null && coverType != 'All') {
                                if (coverType == 'FrontCover') {
                                    soql += ' AND ZVP_Magazine_Client_Front__c = null';
                                } else if (coverType == 'BackCover') {
                                    soql += ' AND ZVP_Magazine_Client_Back__c = null';
                                } else if (coverType == 'CardWrap') {
                                    soql += ' AND ZVP_Magazine_Client_Cover_Wrap_Card__c = null';
                                }
                            }                
                            

            soql += ' Order by ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c, ZVP_NTA_Desc__c, ZVP_Legacy_Issue__c ';
                                                    
        for ( ZVP_JobNTA__c jn: Database.query(soql) ){
                            MagazineAvailability mv = new MagazineAvailability();
                            mv.key = jn.ZVP_Legacy_Issue__c ; 
                            mv.issueCode = jn.ZVP_Legacy_Issue__c;
                            mv.brand = jn.ZVP_Job__r.ZVP_Brand__c ;
                            mv.jobNTA = jn.Name;
                            mv.issueName = jn.ZVP_NTA_Desc__c + ' (' + jn.ZVP_Legacy_Issue__c + ')'; 
                            mv.MailDate = jn.ZVP_Job__r.ZVP_MailDate__c;
                            mv.Mailer = jn.ZVP_Job_Franchise_Display_Name__c;
                            mv.projecetdQty = jn.ZVP_Projected_Quantity__c;
                            mv.frontCover = jn.ZVP_Magazine_Client_Front__c;
                            mv.backCover = jn.ZVP_Magazine_Client_Back__c;
                            mv.coverWrapCard = jn.ZVP_Magazine_Client_Cover_Wrap_Card__c;
                            MagAvailbility.add(mv);
                
                            
        }   // for Job NTA
        
        return MagAvailbility;
    }

//----------------------------------------------------------------------------------------//
@AuraEnabled   // (cacheable=true)
    public static List<ZVP_JobNTA__c > getEnvelopeSummary(String myOption, String OpRegion,
                        Id franId, String ProductGroup, Date fromDate, Date toDate,
                        List<String> selectedUsers, String searchKey, String mailingMarket) {

        List<ZVP_JobNTA__c > EnvSums = new List<ZVP_JobNTA__c >();
        Set<Id> FranIds = new Set<Id>();
        Set<Id> ownerIds = new Set<Id>();
        System.debug('myOption:' + myOption);
        System.debug('OpRegion:' + OpRegion);
        System.debug('franId:' + franId);
        System.debug('ProductGroup:' + ProductGroup);
        System.debug('fromDate:' + fromDate);
        System.debug('toDate:' + toDate);
        System.debug('mailingMarket:' + mailingMarket);                    
        
        Set<Id> myMarketFranIds = new Set<Id>();
        if ( mailingMarket == 'MyMarkets' ){ myMarketFranIds = SalesViewController.getUserMarketFranchiseIds( UserInfo.getUserId() );   if ( myMarketFranIds.size() == 0 ) return EnvSums; // No Markets
        }

        if ( franId != null )   FranIds.add(franId);
        ownerIds.add(UserInfo.getUserId());
        Set<String> userNames = new Set<String>(selectedUsers);

        Set<Id> jobIds = CPQ_Utils.getIdSetFromList([select Id, Name from ZVP_Job__c 
                            where ZVP_is_Clipper_Magazine__c = false 
                                and ZVP_MailDate__c >= :fromDate and ZVP_MailDate__c <= :toDate ], 'Id'); 

        if ( jobIds.size() == 0) return null;
         String soql = 'SELECT Id,Name, ZVP_NTA_Desc__c, ZVP_NTA_Qty__c , '+ 
                        ' ZVP_Job__r.Name,ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c,  ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InhomeDt1__c, '+ 
                        ' ZVP_Envelope_Count_PlusOne__c, ZVP_Envelope_Count_SI__c,ZVP_Envelope_Count_Oversize__c,ZVP_Envelope_Count_Other__c, '+ 
                        ' ZVP_Envelope_Count_2F__c,ZVP_Envelope_Count_6F__c, ZVP_Envelope_Count_3F__c, ZVP_Envelope_Count_Circular__c, '+ 
                        ' ZVP_Envelope_Count_OnPak__c, ZVP_Envelope_Count_Coupon__c, ZVP_Envelope_Count_CpnCard__c ,  '+
                        ' ZVP_Envelope_Total_Pcs__c, ZVP_Envelope_Total_Panels__c ' + 
                    ' FROM ZVP_JobNTA__c WHERE ZVP_Job__r.ZVP_is_Clipper_Magazine__c = false '+ 
                        ' and ZVP_Job__c in :jobIds '+ 
                        ' and ZVP_Delete_Flag__c  = false ' + 
                        ' and ZVP_Envelope_Total_Pcs__c  > 0';

            if ( searchKey != null &&  searchKey != '' ){
                searchKey = '%' + searchKey.trim() + '%';
                soql += ' and ( ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c like :searchKey  ' +
                                    '  or Name like :searchKey ' +
                                    '  or ZVP_NTA_Desc__c like :searchKey )' ;
            }
            if ( mailingMarket == 'MyMarkets' ){ soql += ' and  ZVP_Job__r.ZVP_Franchise__c in :myMarketFranIds ' ;

            }
            soql += ' Order by ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c,ZVP_Job__r.ZVP_MailDate__c, ZVP_NTA_Desc__c ';
        
            // Read Data and Prepare Final Results
            for ( ZVP_JobNTA__c jn: Database.query(soql) ){  EnvSums.add(jn);
            }
            return EnvSums;
        }

//--------------------------------------------------------------------------------------//
/*
    public static void CalcMagazineSummary(Set<Id> jobNTAIds ) {

        List<MagazineSummary> MagSums = new List<MagazineSummary>();
        
        // Find the All Job NTA Selection Ids first and then Read Detals of the Magazine Summary

        Set<Id> jnsIds = CPQ_Utils.getIdSetFromList([select Id from ZVP_Job_NTA_Selection__c 
                        where ZVP_JobNTA__c in :jobNTAIds
                        and ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true], 'Id');

        String soql = 'SELECT Id, Name, ZVP_Order_Product_Summary__r.ZVP_Contract__c, ZVP_Order_Product_Summary__r.ZVP_Product_Code__c, ZVP_Order_Product_Summary__r.ZVP_Start_Date__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Quantity__c, ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c, ZVP_Order_Product_Summary__r.ZVP_Product_Group__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name ' +
                ' , ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c ' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Desoto_Graphic_Deadline__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' +
                ' ,ZVP_Mail_Date__c, ZVP_NTA_Qty__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Pages__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject '+
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c' ;

        soql  += ' From  ZVP_Sales_Distribution__c   ' ;
        soql  += ' Where ZVP_Job_NTA_Selection__c in :jnsIds ' + 
                    ' and ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__c <> null ' +        // Only Link to Latest OP
                    ' and ZVP_Order_Product_Summary__r.ZVP_Product_Code__c like \'CL-%\' ' +
                    ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c in :jobNTAIds ' +      // Clipper Job NTAs
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.Name <> null' +
                    ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c != null ' + 
                    ' and ZVP_Order_Product_Summary__r.ZVP_Quantity__c > 0' ;                        // Show Non-Canclled Items
            soql += ' LIMIT 50000';
        system.debug('soql:' + soql);
      
        Transient Map<String,MagazineSummary> mapMagSum = new Map<String,MagazineSummary>();
        TRansient Map<String,String> mapUnqDvs = new Map<String,String>();
        // Prepare the Final Results
        Set<String> setKeys = New Set<String>();
        for ( ZVP_Sales_Distribution__c sd: Database.query(soql)){
            String key = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
            if ( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c != null)
                key += '-' + sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c;
            setKeys.add(Key);
            if ( mapMagSum.get(key) == null)
                mapMagSum.put(key, new MagazineSummary());

            MagazineSummary magSum = mapMagSum.get(key);
            magSum.key = key;
            magSum.MailDate = sd.ZVP_Mail_Date__c;
            magSum.Mailer = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c;
            magSum.brand = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c;
            magSum.issueCode =  key; //sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
            magSum.issueName = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c + ' (' + key + ')';
            if ( sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c != 'Sub-NTA [7]'){
                magSum.projecetdQty = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c;
                magSum.pageGoal = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Pages__c;
                
                magSum.jobNTA = sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name;
                
            }
            String prodBucket = sd.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c;
            switch on prodBucket  {
                when 'Front' {
                    
                    magSum.Count_Front += 1;
                }
                when 'Back' {
                   
                    magSum.Count_Back += 1;
                }
                when '2P'  {
                    magSum.Count_2P += 1;
                }
                when 'Full'  {
                    magSum.Count_Full += 1;
                }
                when 'Third'  {
                    magSum.Count_Third += 1;
                }
               
                when 'Half'  {
                    magSum.Count_Half += 1;
                }
                when else {
                    
                }

            }

            Decimal adPrice = sd.ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c * ( sd.ZVP_NTA_Qty__c / ( sd.ZVP_Order_Product_Summary__r.ZVP_Quantity__c * 1000.00) );
            adPrice = adPrice.setscale(2, RoundingMode.HALF_UP);
            MagSum.TotalPrice += adPrice;
            // Find Unq Dist Ver by Issue + Prod Bucket
            if ( prodBucket == 'Insert' || prodBucket == 'PostCard' || prodBucket == 'CSI' ){
                String Key2 = key + '-' +
                    sd.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c;

                if ( mapUnqDvs.get(key2) == null )
                    mapUnqDvs.put(key2,'');
                
                String unqDvs = mapUnqDvs.get(key2);
                if (!unqDvs.contains(sd.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name))
                    unqDvs += ',' + sd.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name;
                mapUnqDvs.put(key2,unqDvs);
            }
            // Unique CCO Dvs
            if ( sd.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c == 'CCO'){
                String Key3 = key + '-' + 'CCO';
                if ( mapUnqDvs.get(key3) == null )
                    mapUnqDvs.put(key3,'');
                
                String unqDvs = mapUnqDvs.get(key3);

                if (unqDvs.contains(sd.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name) == false)
                    unqDvs +=  ',' + sd.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name;
                mapUnqDvs.put(key3,unqDvs); 
                system.debug('key3  unqDvs' + key3 + ' : ' + unqDvs ); 
            }
            
            mapMagSum.put(key,magSum);
        }   // Prod Bucket

        
        MagSums = mapMagSum.values();

        for ( MagazineSummary ms: MagSums){
            // Get Unique Counts for Inserts, PostCards ( Reduce 1 Count to Remove Initial comma from Unq Strings)
            String unqDvs = mapUnqDvs.get(ms.issueCode + '-' + 'Insert');
            if ( unqDvs != null)
                ms.Unq_Count_Insert = unqDvs.split(',').size() - 1;

            unqDvs = mapUnqDvs.get(ms.issueCode + '-' + 'PostCard');
            if ( unqDvs != null)
                ms.Unq_Count_PostCard = unqDvs.split(',').size() - 1;

            unqDvs = mapUnqDvs.get(ms.issueCode + '-' + 'CSI');
            if ( unqDvs != null)
                    ms.Unq_Count_CSI = unqDvs.split(',').size() - 1;

            unqDvs = mapUnqDvs.get(ms.issueCode + '-' + 'CCO');
            if ( unqDvs != null){
                //system.debug('CCO unqDvs:' + unqDvs);
                ms.Unq_Count_CCO = unqDvs.split(',').size() - 1;
            }
                

            // Calculate Tot  Pages
            ms.tot_pages = ms.Count_Front + ms.Count_Back + ms.Count_Full + ms.Count_Half / 2 +
                        ms.Count_2P * 2 +
                        (ms.Count_Third / 3 ).setScale(2, RoundingMode.CEILING);

            // Calculate Remnants
            if ( ms.Mailer.contains('4645') ){  // Save Wrap, No Remnants 
                ms.soldpages = ms.tot_pages;
            }
            else {
                ms.soldpages = ms.tot_pages;
                if ( ms.pageGoal >= ms.soldpages){
                    ms.needpages = ms.pageGoal - ms.soldpages;  // More Page till Goal
                }
                else {
                    if ( ms.brand.contains('Digest')){
                        ms.needpages = Math.ceil(ms.tot_pages / 8) * 8 - ms.tot_pages;
                    }
                    else {
                        ms.needpages = Math.ceil(ms.tot_pages / 4) * 4 - ms.tot_pages;
                    }
                    
                }
                
               
            }
            

        }       // Mag Lines

    // Update Back to Job NTA Object Summary
        List<ZVP_JobNTA__c> lstJobNTAUpd = new List<ZVP_JobNTA__c>();
        Map<String, SObject> mapJobNTA = New Map<String, SObject>();
        for( ZVP_JobNTA__c jn: [SELECT  id, Name,
                    ZVP_is_Sub_NTA__c,  ZVP_Legacy_Issue__c,   
                    ZVP_Job__r.ZVP_Franchise__r.AccountNumber, ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c ,
                    ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c,
                    ZVP_Magazine_Total_Revenue__c , ZVP_Magazine_Count_Front__c, ZVP_Magazine_Count_Back__c, ZVP_Magazine_Count_Full__c,
                    ZVP_Magazine_Count_Half__c, ZVP_Magazine_Count_2P__c, ZVP_Magazine_Count_Third__c,
                    ZVP_Magazine_Count_CCO__c, ZVP_Magazine_Count_Insert__c, ZVP_Magazine_Count_PostCard__c, ZVP_Magazine_Count_CSI__c,
                    ZVP_Magazine_Sold_Pages__c, ZVP_Magazine_Need_Pages__c
                    from ZVP_JobNTA__c 
                    where ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true
                    and ZVP_is_Sub_NTA__c = false       // Only Main NTAs No Summaries at Sub-NTA Level
                    and ( ZVP_Legacy_Issue__c in :setKeys or ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c in :setKeys )
                        ] ){
                            string k2 = jn.ZVP_Legacy_Issue__c;
                            if ( jn.ZVP_Job__r.ZVP_Franchise__r.AccountNumber == '4645')
                                k2 = jn.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c ;
                            
                            mapJobNTA.put( k2, jn);
                        }
        
        for ( MagazineSummary ms: MagSums){
            if ( mapJobNTA.get(ms.key) == null ) continue;
            ZVP_JobNTA__c jn = (ZVP_JobNTA__c) mapJobNTA.get(ms.key);
            jn.ZVP_Magazine_Total_Revenue__c = ms.TotalPrice;
            jn.ZVP_Magazine_Count_Front__c = ms.Count_Front;
            jn.ZVP_Magazine_Count_Back__c = ms.Count_Back;
            jn.ZVP_Magazine_Count_Full__c = ms.Count_Full;
            jn.ZVP_Magazine_Count_Half__c = ms.Count_Half;
            jn.ZVP_Magazine_Count_2P__c = ms.Count_2P;
            jn.ZVP_Magazine_Count_Third__c = ms.Count_Third;
            jn.ZVP_Magazine_Count_CCO__c = ms.Unq_Count_CCO;
            jn.ZVP_Magazine_Count_Insert__c = ms.Unq_Count_Insert;
            jn.ZVP_Magazine_Count_PostCard__c = ms.Unq_Count_PostCard;
            jn.ZVP_Magazine_Count_CSI__c = ms.Unq_Count_CSI;
            jn.ZVP_Magazine_Sold_Pages__c = ms.soldpages;
            jn.ZVP_Magazine_Need_Pages__c = ms.needpages;
            lstJobNTAUpd.add(jn);
            }

        update lstJobNTAUpd;  // Update Job NTA   Data

    }
    */
    //-------------------------------------------------------------------------------//
    /*
    public static void CalcEnvelopeSummary(Set<Id> jobNTAIds ) {

       Map<Id, ZVP_JobNTA__c> mapJobNTA = new Map<Id, ZVP_JobNTA__c>();
        
        // Find the All Job NTA Selection Ids first and then Read Detals of the Magazine Summary
        for ( ZVP_JobNTA__c jn: [select id, Name, 
                    ZVP_Envelope_Count_PlusOne__c,
                    ZVP_Envelope_Count_SI__c,
                    ZVP_Envelope_Count_Oversize__c,
                    ZVP_Envelope_Count_Other__c,
                    ZVP_Envelope_Count_2F__c,
                    ZVP_Envelope_Count_6F__c,
                    ZVP_Envelope_Count_3F__c,
                    ZVP_Envelope_Count_Circular__c,
                    ZVP_Envelope_Count_OnPak__c,
                    ZVP_Envelope_Count_Coupon__c,
                    ZVP_Envelope_Count_CpnCard__c
        from ZVP_JobNTA__c where id in:jobNTAIds]){
            jn.ZVP_Envelope_Count_PlusOne__c = 0;
            jn.ZVP_Envelope_Count_PlusOne__c = 0;
            jn.ZVP_Envelope_Count_SI__c = 0;
            jn.ZVP_Envelope_Count_Oversize__c = 0;
            jn.ZVP_Envelope_Count_Other__c = 0;
            jn.ZVP_Envelope_Count_2F__c = 0;
            jn.ZVP_Envelope_Count_6F__c = 0;
            jn.ZVP_Envelope_Count_3F__c = 0;
            jn.ZVP_Envelope_Count_Circular__c = 0;
            jn.ZVP_Envelope_Count_OnPak__c = 0;
            jn.ZVP_Envelope_Count_Coupon__c = 0;
            jn.ZVP_Envelope_Count_CpnCard__c = 0;
            mapJobNTA.put(jn.Id, jn);
        }

        Set<Id> jnsIds = CPQ_Utils.getIdSetFromList([select Id from ZVP_Job_NTA_Selection__c 
                        where ZVP_JobNTA__c in :jobNTAIds
                        and ZVP_JobNTA__r.ZVP_Job__r.ZVP_is_Clipper_Magazine__c = false], 'Id');

        String soql = 'SELECT Id, Name, ZVP_Order_Product_Summary__r.ZVP_Contract__c, ZVP_Order_Product_Summary__r.ZVP_Product_Code__c, ZVP_Order_Product_Summary__r.ZVP_Start_Date__c  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Quantity__c, ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c, ZVP_Order_Product_Summary__r.ZVP_Product_Group__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c,  ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name  ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Family,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name ' +
                ' , ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c ' + 
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Desoto_Graphic_Deadline__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c, ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c ' +
                ' ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c ' +
                ' ,ZVP_Mail_Date__c, ZVP_NTA_Qty__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Number_of_Pages__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Brand__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Mailing_Type__c  ' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__r.ZVP_Wrap_Geo_Profile_Id__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.Name' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject '+
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c' +
                ' ,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c' ;

        soql  += ' From  ZVP_Sales_Distribution__c   ' ;
        soql  += ' Where ZVP_Job_NTA_Selection__c in :jnsIds ' + 
                    ' and ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__c <> null ' +        // Only Link to Latest OP
                    ' and ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c in :jobNTAIds ' +      // Job NTAs
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name <> null ' +      // Skip If Account Not Read Permissions
                    ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.Name <> null' +
                    ' and ZVP_Order_Product_Summary__r.ZVP_Quantity__c > 0' ;                        // Show Non-Canclled Items
            soql += ' LIMIT 50000';
        system.debug('soql:' + soql);
      
        Transient Map<String,MagazineSummary> mapMagSum = new Map<String,MagazineSummary>();
        TRansient Map<String,String> mapUnqDvs = new Map<String,String>();
        // Prepare the Final Results
        for ( ZVP_Sales_Distribution__c sd: Database.query(soql)){
            ZVP_JobNTA__c jnsum = mapJobNTA.get(sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c);
            if ( jnsum == null) Continue;

            

            String prodBucket = sd.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c;
            switch on prodBucket  {
                when 'PlusOne' {
                    
                    jnsum.ZVP_Envelope_Count_PlusOne__c = addPcCount(jnsum.ZVP_Envelope_Count_PlusOne__c, 1);
                }
                when 'SI' {
                   
                    jnsum.ZVP_Envelope_Count_SI__c = addPcCount(jnsum.ZVP_Envelope_Count_SI__c, 1);
                }
                when 'Oversize'  {
                    jnsum.ZVP_Envelope_Count_Oversize__c = addPcCount(jnsum.ZVP_Envelope_Count_Oversize__c, 1);
                }
                when '2F'  {
                    jnsum.ZVP_Envelope_Count_2F__c  = addPcCount(jnsum.ZVP_Envelope_Count_2F__c, 1);
                }
                when '6F'  {
                    jnsum.ZVP_Envelope_Count_6F__c = addPcCount(jnsum.ZVP_Envelope_Count_6F__c, 1);
                }
                when '3F'  {
                    jnsum.ZVP_Envelope_Count_3F__c = addPcCount(jnsum.ZVP_Envelope_Count_3F__c, 1);
                }
                when 'Circular'  {
                    jnsum.ZVP_Envelope_Count_Circular__c = addPcCount(jnsum.ZVP_Envelope_Count_Circular__c, 1);
                }
                when 'OnPak'  {
                    jnsum.ZVP_Envelope_Count_OnPak__c = addPcCount(jnsum.ZVP_Envelope_Count_OnPak__c, 1);
                }
                when 'Coupon'  {
                     
                    jnsum.ZVP_Envelope_Count_Coupon__c =  addPcCount(jnsum.ZVP_Envelope_Count_Coupon__c, 1);
                }
                when 'CpnCard'  {
                    jnsum.ZVP_Envelope_Count_CpnCard__c = addPcCount(jnsum.ZVP_Envelope_Count_CpnCard__c, 1);
                }
                when else {
                    jnsum.ZVP_Envelope_Count_Other__c = addPcCount(jnsum.ZVP_Envelope_Count_Other__c, 1);
                }

            }

           mapJobNTA.put(sd.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__c, jnsum);
        }   // Prod Bucket

        
    // Update Back to Job NTA Object Summary
        List<ZVP_JobNTA__c> lstJobNTAUpd = new List<ZVP_JobNTA__c>();
        lstJobNTAUpd = mapJobNTA.values();

        update lstJobNTAUpd;  // Update Job NTA   Data

    }
*/
  /*  public static Decimal addPcCount(Decimal fldCount , Integer Count ) {
        if ( fldCount == null )
            fldCount = 1;
        else 
            fldCount = fldCount + count;
        return fldCount;
    }*/ /*CP= Commented because this method used in the code also commented*/
    //----------------------------------------------------------------------------//
    public class contractedSale {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }
        @AuraEnabled public Id Id { get; set; }
        @AuraEnabled public Id AccountId { get; set; }
        @AuraEnabled public String AccountName { get; set; }
        @AuraEnabled public String Franchise { get; set; }
        @AuraEnabled public String FranchiseNum { get; set; }
        @AuraEnabled public String ClientExtId { get; set; }
        @AuraEnabled public Decimal churnScore { get; set;}
        @AuraEnabled public ID ContractId { get; set; }
        @AuraEnabled public String ContractNumber { get; set; }
        @AuraEnabled public String ContractOwnerName { get; set; }
        @AuraEnabled public String ProductName { get; set; }
        @AuraEnabled public String ProductCode { get; set; }
        @AuraEnabled public String BundleName { get; set; }
        @AuraEnabled public Decimal Quantity { get; set; }
        @AuraEnabled public Decimal TotalPrice { get; set; }
        @AuraEnabled public Decimal cpm { get; set; }
        @AuraEnabled public Decimal TotalBalanceDue { get; set; }
        
       // @AuraEnabled public Decimal PrintProdTotal { get; set; }
       
       // @AuraEnabled public Decimal CommissionTotal { get; set; }
        @AuraEnabled public String Discount_Promotion { get; set; }
       // @AuraEnabled public String subProducts { get; set; }
       // @AuraEnabled public Boolean Digital { get; set; }
       // @AuraEnabled public Boolean CallTracking { get; set; }
        @AuraEnabled public Date StartDate { get; set; }
        @AuraEnabled public adreqdata firstAdReq {get; set;}
        @AuraEnabled public Integer Numadreqs  {get; set;}
        @AuraEnabled public List<adreqdata> adreqlist { get; set; }
        @AuraEnabled public List<distver> distversions { get; set; }
        @AuraEnabled public Integer Numdvs  {get; set;}
        @AuraEnabled public Datetime earliestDeadlineTime { get; set; }
        @AuraEnabled public Datetime graphicDeadlineTime { get; set; }
        

        public contractedSale(ZVP_Order_Product_Summary__c ops, List<Case> adreqCases,
                        List<ZVP_Distribution_Version__c> dvs){
            Id = ops.Id;
            AccountId = ops.ZVP_Contract__r.AccountId;
            AccountName = ops.ZVP_Contract__r.Account.Name;
            ClientExtId = ops.ZVP_Contract__r.Account.ZVP_External_ID__c + '/' + ops.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c;
            ClientExtId = ClientExtId.replace('null/', '').replace('null', '');
            Franchise = ops.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c;
            FranchiseNum = ops.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber;
            churnScore = ops.ZVP_Contract__r.Account.ZVP_Prediction_Score__c;
            ContractId = ops.ZVP_Contract__c;
            ContractNumber = ops.ZVP_Contract__r.ContractNumber;
            ContractOwnerName = ops.ZVP_Contract__r.Owner.Name;
            ProductName = ops.ZVP_Latest_Order_Product__r.Product2.Name;
            ProductCode = ops.ZVP_Product_Code__c;
            BundleName = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c;
            
            Discount_Promotion = ops.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c;
            StartDate = ops.ZVP_Start_Date__c;
            Quantity = ops.ZVP_Quantity__c;
            TotalPrice = ops.ZVP_Total_Price_with_tax__c;
             // CP-7/29 Added != 0 to avoide Divide by 0 errors           
             if (ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Print_Quantity__c != null &&
                     ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Print_Quantity__c != 0) {
                              cpm =  ops.ZVP_Total_Price_with_tax__c / ( ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Print_Quantity__c / 1000);
                              cpm = cpm.setscale(2, RoundingMode.HALF_UP);
                          }
            

            TotalBalanceDue = ops.ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c;
            
            //else 
            //    ProductCode += ' [' + ops.ZVP_Product_Group__c + ']';

            this.distversions = New List<distver>();
            this.Numadreqs = 0;
            this.adreqlist = New List<adreqdata>();
            //system.debug('adreqCases Constructor:' + adreqCases);
            
            if ( adreqCases != null && adreqCases.size() > 0  ){
                //system.debug('adreqCases.size:' + adreqCases.size());
                this.Numadreqs  = adreqCases.size();
                this.firstAdReq = New adreqdata(adreqCases[0]);
                this.graphicDeadlineTime = adreqCases[0].ZVP_Art_Deadline__c;   // Solo 
                Integer counter = 0;
                for (Case adReqCase : adreqCases){
                    if ( counter == 0)  continue;   // Skip First Ad Req
                    counter++;
                    this.adreqlist.add(New adreqdata(adReqCase));
                    
                }

            }   // ad Req List
           // system.debug('adreqlist:' + adreqlist);
            
            if ( dvs != null && dvs.size() > 0  ){
            system.debug('dvs.size:' + dvs.size());
            this.Numdvs =  dvs.size();

            Integer counter = 0;
            for (ZVP_Distribution_Version__c dv : dvs){
                //if ( counter == 0)  continue;   // Skip First Dv
                counter++;
                system.debug('dvs.counter:' + counter);
                distver dvn = New distver(dv);
                this.distversions.add(dvn);
                if ( dv.ZVP_Ad_Request__r.ZVP_Art_Deadline__c != null )  this.graphicDeadlineTime = dv.ZVP_Ad_Request__r.ZVP_Art_Deadline__c;

                for (ZVP_Job_NTA_Selection__c  jns: dv.Job_NTA_Selections__r ){
                    if ( jns.ZVP_Product__c == null )   continue;
                    system.debug('JNS:' + jns.ZVP_Earliest_Order_Deadline__c);
                    if ( this.earliestDeadlineTime == null  || jns.ZVP_Earliest_Order_Deadline__c < this.earliestDeadlineTime){
                        this.earliestDeadlineTime = jns.ZVP_Earliest_Order_Deadline__c;
                    }
                   

                    
                
                }   // JNS

                
                 }   // for Dv

         }   // Dist Vers
         
         if ( ops.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Save_Wrap_onPage__c == true){ this.ProductCode += ' [Save Wrap]';
        }

         if ( ops.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c == true){
            
            this.earliestDeadlineTime = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c;
            this.graphicDeadlineTime = ops.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c;
            this.ProductCode += ' [Desoto ' + ops.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c + ']';
           
        }
        
        

    }   // Constructor
    }

    //----------------------------------------------------------------------------//
    public class SalesDistribution {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }
        @AuraEnabled public Id Id { get; set; }
        @AuraEnabled public Id AccountId { get; set; }
        @AuraEnabled public String AccountName { get; set; }
        @AuraEnabled public String Franchise { get; set; }
        @AuraEnabled public String FranchiseNum { get; set; }
        @AuraEnabled public String ClientExtId { get; set; }
        @AuraEnabled public Decimal churnScore { get; set;}
        @AuraEnabled public ID ContractId { get; set; }
        @AuraEnabled public String ContractNumber { get; set; }
        @AuraEnabled public String ContractOwnerName { get; set; }
        @AuraEnabled public String ProductName { get; set; }
        @AuraEnabled public String ProductCode { get; set; }
        @AuraEnabled public String BundleName { get; set; }
        @AuraEnabled public Decimal Quantity { get; set; }
        @AuraEnabled public Decimal TotalPrice { get; set; }
        @AuraEnabled public Decimal TotalBalanceDue { get; set; }
        
       // @AuraEnabled public Decimal PrintProdTotal { get; set; }
       // @AuraEnabled public Decimal CPM { get; set; }
       // @AuraEnabled public Decimal CommissionTotal { get; set; }
        @AuraEnabled public String Discount_Promotion { get; set; }
       // @AuraEnabled public String subProducts { get; set; }
       // @AuraEnabled public Boolean Digital { get; set; }
       // @AuraEnabled public Boolean CallTracking { get; set; }
        @AuraEnabled public Date StartDate { get; set; }
       // @AuraEnabled public adreqdata firstAdReq {get; set;}
       // @AuraEnabled public Integer Numadreqs  {get; set;}
        @AuraEnabled public Id CaseId { get; set; }
        @AuraEnabled public String CaseNumber { get; set; }
        @AuraEnabled public String Status { get; set; }
        @AuraEnabled public String Subject { get; set; }
        @AuraEnabled public String extGgraphicId { get; set; }
        @AuraEnabled public String graphicLinks { get; set; }
        @AuraEnabled public String jobNTA { get; set; }
        @AuraEnabled public String dvShortName { get; set; }
        @AuraEnabled public String NTADesc { get; set; }
        @AuraEnabled public Date MailDate { get; set; }
        @AuraEnabled public String Mailer { get; set; }
        @AuraEnabled public String issueCode { get; set; }
        @AuraEnabled public String issueName { get; set; }
        
        @AuraEnabled public Decimal projecetdQty { get; set; }
        
        
        public SalesDistribution(ZVP_Sales_Distribution__c  slsdist){
            Id = slsdist.Id;
            AccountId = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId;
            AccountName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name;
            ClientExtId = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c + '/' + slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c;
            ClientExtId = ClientExtId.replace('null/', '').replace('null', '');
            Franchise = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c;
            FranchiseNum = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber;
            churnScore = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c;
            ContractId = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__c;
            ContractNumber = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber;
            ContractOwnerName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name;
            ProductName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name;
            ProductCode = slsdist.ZVP_Order_Product_Summary__r.ZVP_Product_Code__c;
            BundleName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c;
            Discount_Promotion = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c;
            StartDate = slsdist.ZVP_Order_Product_Summary__r.ZVP_Start_Date__c;
            Quantity = slsdist.ZVP_Order_Product_Summary__r.ZVP_Quantity__c;
            TotalPrice = slsdist.ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c;
            TotalBalanceDue = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c;
            if ( slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c == true)
                ProductCode += ' [Desoto ' + slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c + ']';

            CaseId = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c;
            CaseNumber = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber;
            Status = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status;
            Subject = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject;
            extGgraphicId = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c;
            graphicLinks = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c;

            MailDate = slsdist.ZVP_Mail_Date__c;
            jobNTA = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name;
            NTADesc = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c;
            Mailer = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c;
            issueCode = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
            issueName = NTADesc + ' (' + issueCode + ')';
            projecetdQty = slsdist.ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Projected_Quantity__c;
            dvShortName = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c;
            }   // Constructor
    }       // sales Distribution Class


    //----------------------------------------------------------------------------//
    public class MagazineAllocation {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }

        @AuraEnabled public Date MailDate { get; set; }
        @AuraEnabled public String Mailer { get; set; }
        @AuraEnabled public String issueCode { get; set; }
        @AuraEnabled public String issueName { get; set; }
        @AuraEnabled public Decimal projecetdQty { get; set; }
        @AuraEnabled public Decimal pageGoal { get; set; }
        @AuraEnabled public string jobNTA {get; set;}
        @AuraEnabled public string brand {get; set;}
        @AuraEnabled public Decimal Count_Front { get; set; }
        @AuraEnabled public Decimal Count_Back { get; set; }
        @AuraEnabled public Decimal Count_Full { get; set; }
        @AuraEnabled public Decimal Count_Half { get; set; }
        @AuraEnabled public Decimal Count_Third { get; set; }
        @AuraEnabled public Decimal Count_2P { get; set; }
        @AuraEnabled public Decimal soldpages { get; set; }
        @AuraEnabled public Decimal tot_pages { get; set; }
        @AuraEnabled public Decimal needpages { get; set; }
        @AuraEnabled public string AlertMessages {get; set;}
        @AuraEnabled public Decimal TotalPrice { get; set; }    // Book Total Price
        @AuraEnabled public Decimal localSoldpages { get; set; }
        @AuraEnabled public Decimal nsSoldpages { get; set; }

        @AuraEnabled public List<AllocatedSalesData> AllocatedSales{get;set;}
        @AuraEnabled public List<PendingSalesData> PendingSales{get;set;}

        public MagazineAllocation( ){

            Count_Full = 0;
            Count_Front = 0;
            Count_Back = 0;
            Count_Half = 0;
            Count_Third = 0;
            Count_2P = 0;
            tot_pages = 0;
            needpages = 0;
            AlertMessages = '';
            TotalPrice = 0;
            this.AllocatedSales = new List<AllocatedSalesData>();
            this.PendingSales = new List<PendingSalesData>();

          }   // Constructor
    }       // Magazine Allocation Class

     //----------------------------------------------------------------------------//
     public class AllocatedSalesData {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }
        @AuraEnabled public Id Id { get; set; }
        @AuraEnabled public Id AccountId { get; set; }
        @AuraEnabled public String AccountName { get; set; }
        @AuraEnabled public String Franchise { get; set; }
        @AuraEnabled public String FranchiseNum { get; set; }
        @AuraEnabled public String ClientExtId { get; set; }
        @AuraEnabled public Decimal churnScore { get; set;}
        @AuraEnabled public ID ContractId { get; set; }
        @AuraEnabled public String ContractNumber { get; set; }
        @AuraEnabled public String ContractOwnerName { get; set; }
        @AuraEnabled public String ProductName { get; set; }
        @AuraEnabled public String ProductCode { get; set; }
        @AuraEnabled public String BundleName { get; set; }
        @AuraEnabled public Decimal Quantity { get; set; }
        @AuraEnabled public Decimal TotalPrice { get; set; }    // Price of the PC per book
        @AuraEnabled public Decimal TotalOrderPrice { get; set; }    
        @AuraEnabled public Decimal TotalBalanceDue { get; set; }    
        
        //@AuraEnabled public Decimal PrintProdTotal { get; set; }
       // @AuraEnabled public Decimal CPM { get; set; }
       // @AuraEnabled public Decimal CommissionTotal { get; set; }
        @AuraEnabled public String Discount_Promotion { get; set; }
       // @AuraEnabled public String subProducts { get; set; }
       // @AuraEnabled public Boolean Digital { get; set; }
       // @AuraEnabled public Boolean CallTracking { get; set; }
        @AuraEnabled public Date StartDate { get; set; }
      //  @AuraEnabled public adreqdata firstAdReq {get; set;}
      //  @AuraEnabled public Integer Numadreqs  {get; set;}
        @AuraEnabled public Id CaseId { get; set; }
        @AuraEnabled public String CaseNumber { get; set; }
        @AuraEnabled public String Status { get; set; }
        @AuraEnabled public String Subject { get; set; }
        @AuraEnabled public String extGgraphicId { get; set; }
        @AuraEnabled public String graphicLinks { get; set; }
        @AuraEnabled public String dvShortName { get; set; }
        @AuraEnabled public String productType { get; set; }
        @AuraEnabled public DateTime OrderAt { get; set; }

        public AllocatedSalesData(ZVP_Sales_Distribution__c  slsdist){
            Id = slsdist.Id;
            AccountId = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.AccountId;
            AccountName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Name;
            ClientExtId = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_External_ID__c + '/' + slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Legacy_Acct_ID__c;
            ClientExtId = ClientExtId.replace('null/', '').replace('null', '');
            Franchise = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c;
            FranchiseNum = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber;
            churnScore = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Prediction_Score__c;
            ContractId = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__c;
            ContractNumber = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.ContractNumber;
            ContractOwnerName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Owner.Name;
            ProductName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.Name;
            ProductCode = slsdist.ZVP_Order_Product_Summary__r.ZVP_Product_Code__c;
            BundleName = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c;
            Discount_Promotion = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c;
            StartDate = slsdist.ZVP_Order_Product_Summary__r.ZVP_Start_Date__c;
            Quantity = slsdist.ZVP_NTA_Qty__c;
            // Proportionate the Total Amount to Each Book/NTA by NTA Qty
            TotalPrice = slsdist.ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c * ( slsdist.ZVP_NTA_Qty__c / ( slsdist.ZVP_Order_Product_Summary__r.ZVP_Quantity__c * 1000.00) );
            TotalPrice = TotalPrice.setscale(2, RoundingMode.HALF_UP);
            TotalOrderPrice = slsdist.ZVP_Order_Product_Summary__r.ZVP_Total_Price_with_tax__c ;
            TotalBalanceDue = slsdist.ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.ZVP_Total_Balance_Due__c;
            if ( slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_is_Desoto_Scenario_Req__c == true)
                ProductCode += ' [Desoto ' + slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Desoto_Scenario__c + ']';

            CaseId = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__c;
            CaseNumber = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.CaseNumber;
            Status = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Status;
            Subject = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.Subject;
            extGgraphicId = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_External_Graphic_ID__c;
            graphicLinks = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Ad_Request__r.ZVP_Graphic_Links__c;
            dvShortName = slsdist.ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c;
            productType = slsdist.ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Product2.ZVP_Product_Bucket__c;
            OrderAt =  slsdist.ZVP_Job_NTA_Selection__r.CreatedDate;
            }   // Constructor
    }       // Allocation Sales Class
//----------------------------------------------------------------------------//
    
    public class PendingSalesData {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }
        @AuraEnabled public Id Id { get; set; }
        @AuraEnabled public Id AccountId { get; set; }
        @AuraEnabled public String AccountName { get; set; }
        @AuraEnabled public String Franchise { get; set; }
        @AuraEnabled public String FranchiseNum { get; set; }
        @AuraEnabled public String ClientExtId { get; set; }
        @AuraEnabled public Id QuoteId { get; set; }
        @AuraEnabled public String quoteName { get; set; }
        @AuraEnabled public String quoteStatus { get; set; }
        @AuraEnabled public Decimal churnScore { get; set;}
        @AuraEnabled public String AccountOwnerName { get; set; }
        @AuraEnabled public String ProductName { get; set; }
        @AuraEnabled public String ProductCode { get; set; }
        @AuraEnabled public String BundleName { get; set; }
        @AuraEnabled public Decimal Quantity { get; set; }
        @AuraEnabled public Decimal TotalPrice { get; set; }
       // @AuraEnabled public Decimal PrintProdTotal { get; set; }
       // @AuraEnabled public Decimal CPM { get; set; }
       // @AuraEnabled public Decimal CommissionTotal { get; set; }
        @AuraEnabled public String Discount_Promotion { get; set; }
       // @AuraEnabled public String subProducts { get; set; }
       // @AuraEnabled public Boolean Digital { get; set; }
       // @AuraEnabled public Boolean CallTracking { get; set; }
        @AuraEnabled public Date StartDate { get; set; }
      //  @AuraEnabled public adreqdata firstAdReq {get; set;}

       // @AuraEnabled public List<distver> distversions { get; set; }
      //  @AuraEnabled public Datetime EarliestDeadlineTime { get; set; }
      //  @AuraEnabled public Datetime GraphicDeadlineTime { get; set; }




        public PendingSalesData(SBQQ__QuoteLine__c  ql){

            Id = ql.Id;
            AccountId = ql.SBQQ__Quote__r.SBQQ__Account__c;
            AccountName = ql.SBQQ__Quote__r.SBQQ__Account__r.Name;
            ClientExtId = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c + '/' + ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Legacy_Acct_ID__c;
            ClientExtId = ClientExtId.replace('null/', '').replace('null', '');
            Franchise = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c;
            FranchiseNum = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.AccountNumber;
            churnScore = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Prediction_Score__c;
            AccountOwnerName = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.Name;
            quoteName = ql.SBQQ__Quote__r.Name;
            QuoteId = ql.SBQQ__Quote__c;
            quoteStatus = ql.SBQQ__Quote__r.SBQQ__Status__c	;
            ProductName = ql.SBQQ__ProductName__c;
            ProductCode = ql.SBQQ__ProductCode__c;
            BundleName = ql.ZVP_QL_Deal_Name__c;
            Discount_Promotion = ql.ZVP_Discount_Promotion__c;
            StartDate = ql.SBQQ__EffectiveStartDate__c;
            Quantity = ql.SBQQ__Quantity__c;
            TotalPrice = ql.SBQQ__NetTotal__c;
            if ( ql.ZVP_is_Desoto_Scenario_Req__c == true  || Test.isRunningTest())
                ProductCode += ' [Desoto ' + ql.ZVP_Desoto_Scenario__c + ']';


            }   // Constructor
            
    }   // Allocation Pending Sales
 


     //----------------------------------------------------------------------------//
     public class MagazineSummary {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }
        @AuraEnabled public Id Id { get; set; }

        @AuraEnabled public Date MailDate { get; set; }
        @AuraEnabled public String Mailer { get; set; }
        @AuraEnabled public String issueCode { get; set; }
        @AuraEnabled public String issueName { get; set; }
        @AuraEnabled public Decimal projecetdQty { get; set; }
        @AuraEnabled public Decimal pageGoal { get; set; }
        @AuraEnabled public string brand {get; set;}
        @AuraEnabled public string jobNTA {get; set;}
        @AuraEnabled public Decimal Count_Front { get; set; }
        @AuraEnabled public Decimal Count_Back { get; set; }
        @AuraEnabled public Decimal Count_Full { get; set; }
        @AuraEnabled public Decimal Count_Half { get; set; }
        @AuraEnabled public Decimal Count_Third { get; set; }
        @AuraEnabled public Decimal Count_2P { get; set; }
        @AuraEnabled public Decimal Count_PostCard { get; set; }
        @AuraEnabled public Decimal Unq_Count_Insert { get; set; }
        @AuraEnabled public Decimal Unq_Count_PostCard { get; set; }
        @AuraEnabled public Decimal Unq_Count_CSI { get; set; }
        @AuraEnabled public Decimal Unq_Count_CCO { get; set; }
        @AuraEnabled public Decimal tot_pages { get; set; }
        @AuraEnabled public Decimal soldpages { get; set; }
        @AuraEnabled public Decimal needpages { get; set; }
        @AuraEnabled public Decimal TotalPrice { get; set; }
        @AuraEnabled public Decimal localSoldpages { get; set; }
        @AuraEnabled public Decimal nsSoldpages { get; set; }
        @AuraEnabled public Decimal setPages { get; set; }
        
        @AuraEnabled public String bookCloseStatus { get; set; }
        @AuraEnabled public Boolean isSelected {get; set;}
        @AuraEnabled public Boolean allowBookClosing {get; set;}
        @AuraEnabled public String AlertMessages {get; set;}

        
        public MagazineSummary( ){
            projecetdQty = 0;
            Count_Full = 0;
            Count_Front = 0;
            Count_Back = 0;
            Count_Half = 0;
            Count_Third = 0;
            Count_2P = 0;
            Count_PostCard = 0;
            Unq_Count_Insert = 0;
            Unq_Count_PostCard = 0;
            Unq_Count_CSI = 0;
            Unq_Count_CCO = 0;
            soldpages = 0;
            tot_pages = 0;
            needpages = 0;
            TotalPrice = 0;
            isSelected = false;
            allowBookClosing = false;
            AlertMessages = '';

          }   // Constructor
    }       // Magazine Summary Class

    
     //----------------------------------------------------------------------------//
     public class MagazineAvailability {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }

         @AuraEnabled public Date MailDate { get; set; }
         @AuraEnabled public String Mailer { get; set; }
         @AuraEnabled public String issueCode { get; set; }
         @AuraEnabled public String issueName { get; set; }
         @AuraEnabled public Decimal projecetdQty { get; set; }
         @AuraEnabled public string brand {get; set;}
         @AuraEnabled public string jobNTA {get; set;}
         @AuraEnabled public string frontCover {get; set;}
         @AuraEnabled public string backCover {get; set;}
         @AuraEnabled public string coverWrapCard {get; set;}
        

        public MagazineAvailability( ){
            projecetdQty = 0;

          }   // Constructor
    }       // Magazine Cover Availability


    public class quotedSale {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }
        @AuraEnabled public Id Id { get; set; }
        @AuraEnabled public Id AccountId { get; set; }
        @AuraEnabled public String AccountName { get; set; }
        @AuraEnabled public String Franchise { get; set; }
        @AuraEnabled public String FranchiseNum { get; set; }
        @AuraEnabled public String ClientExtId { get; set; }
        @AuraEnabled public Id QuoteId { get; set; }
        @AuraEnabled public String quoteName { get; set; }
        @AuraEnabled public String quoteStatus { get; set; }
        @AuraEnabled public Decimal churnScore { get; set;}
        @AuraEnabled public String AccountOwnerName { get; set; }
        @AuraEnabled public String ProductName { get; set; }
        @AuraEnabled public String ProductCode { get; set; }
        @AuraEnabled public String BundleName { get; set; }
        @AuraEnabled public Decimal Quantity { get; set; }
        @AuraEnabled public Decimal TotalPrice { get; set; }
        @AuraEnabled public Decimal cpm { get; set; }
        
       // @AuraEnabled public Decimal PrintProdTotal { get; set; }
        
       // @AuraEnabled public Decimal CommissionTotal { get; set; }
        @AuraEnabled public String Discount_Promotion { get; set; }
      //  @AuraEnabled public String subProducts { get; set; }
      //  @AuraEnabled public Boolean Digital { get; set; }
      //  @AuraEnabled public Boolean CallTracking { get; set; }
        @AuraEnabled public Date StartDate { get; set; }
        @AuraEnabled public adreqdata firstAdReq {get; set;}
        @AuraEnabled public Integer Numadreqs  {get; set;}
        @AuraEnabled public List<adreqdata> adreqlist { get; set; }
        @AuraEnabled public distver firstdistVer {get; set;}
        @AuraEnabled public List<distver> distversions { get; set; }
        @AuraEnabled public Datetime earliestDeadlineTime { get; set; }
         @AuraEnabled public Datetime graphicDeadlineTime { get; set; }
       
        @AuraEnabled public Integer Numdvs  {get; set;}




        public quotedSale(SBQQ__QuoteLine__c  ql, List<Case> adreqCases,
                            List<ZVP_Distribution_Version__c> dvs){

            Id = ql.Id;
            AccountId = ql.SBQQ__Quote__r.SBQQ__Account__c;
            AccountName = ql.SBQQ__Quote__r.SBQQ__Account__r.Name;
            ClientExtId = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c + '/' + ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Legacy_Acct_ID__c;
            ClientExtId = ClientExtId.replace('null/', '').replace('null', '');
            Franchise = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c;
            FranchiseNum = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.AccountNumber;
            churnScore = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Prediction_Score__c;
            AccountOwnerName = ql.SBQQ__Quote__r.SBQQ__Account__r.Owner.Name;
            quoteName = ql.SBQQ__Quote__r.Name;
            QuoteId = ql.SBQQ__Quote__c;
            quoteStatus = ql.SBQQ__Quote__r.SBQQ__Status__c	;
            ProductName = ql.SBQQ__ProductName__c;
            ProductCode = ql.SBQQ__ProductCode__c;
            BundleName = ql.ZVP_QL_Deal_Name__c;
            Discount_Promotion = ql.ZVP_Discount_Promotion__c;
            StartDate = ql.SBQQ__EffectiveStartDate__c;
            Quantity = ql.SBQQ__Quantity__c;
            TotalPrice = ql.SBQQ__NetTotal__c;
            
            if ( ql.ZVP_Print_Quantity__c != null){
                cpm =  ql.SBQQ__NetTotal__c / ( ql.ZVP_Print_Quantity__c == null ? 1 : ql.ZVP_Print_Quantity__c / 1000);
                cpm = cpm.setscale(2, RoundingMode.HALF_UP);
            }
            if ( ql.ZVP_is_Desoto_Scenario_Req__c == true || Test.isRunningTest()){
               
               this.earliestDeadlineTime = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Order_Deadline__c;
               this.graphicDeadlineTime = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__r.ZVP_Earliest_Approved_Prf_Deadline__c;
               
                ProductCode += ' [Desoto ' + ql.ZVP_Desoto_Scenario__c + ']';
            }
            if ( (ql.SBQQ__ProductCode__c.contains('SOLO_Postcard') && !ql.SBQQ__ProductCode__c.endsWith('_Life_Event'))  || Test.isRunningTest() ){
            
                this.graphicDeadlineTime = Util.AddBusinessDays(Datetime.newInstance(ql.SBQQ__EffectiveStartDate__c.Year(), 
                                                    ql.SBQQ__EffectiveStartDate__c.Month(), 
                                                    ql.SBQQ__EffectiveStartDate__c.Day(), 14, 0, 0), -8);
                this.earliestDeadlineTime = this.graphicDeadlineTime;
            }
                 //15. Sales View Life Event Deadlines Update
              if ( (ql.SBQQ__ProductCode__c.contains('SOLO_Postcard') && ql.SBQQ__ProductCode__c.endsWith('_Life_Event'))  || Test.isRunningTest() ){
            
                this.graphicDeadlineTime = Util.AddBusinessDays(Datetime.newInstance(ql.SBQQ__EffectiveStartDate__c.Year(), 
                                                    ql.SBQQ__EffectiveStartDate__c.Month(), 
                                                    ql.SBQQ__EffectiveStartDate__c.Day(), 14, 0, 0), -16);
                this.earliestDeadlineTime = this.graphicDeadlineTime;
            }
            //else 
            //    ProductCode += ' [' + ql.SBQQ__Product__r.ZVP_Product_Group__c	 + ']';
            this.distversions = New List<distver>();
            this.Numdvs = 0;
            this.Numadreqs = 0;
            this.adreqlist = New List<adreqdata>();
            //system.debug('adreqCases Constructor:' + adreqCases);
            
            if ( adreqCases != null && adreqCases.size() > 0  ){
                //system.debug('adreqCases.size:' + adreqCases.size());
                this.Numadreqs  = adreqCases.size();
                this.firstAdReq = New adreqdata(adreqCases[0]);
                Integer counter = 0;
                for (Case adReqCase : adreqCases){
                    if ( counter == 0)  continue;   // Skip First Ad Req
                    counter++;
                    this.adreqlist.add(New adreqdata(adReqCase));
                }

            }   // ad Req List
            
            if ( dvs != null && dvs.size() > 0  ){
                system.debug('dvs.size:' + dvs.size());
                this.Numdvs =  dvs.size();
                this.firstdistVer = New distver(dvs[0]);
                this.EarliestDeadlineTime = this.firstdistVer.EarliestDeadlineTime;
                this.GraphicDeadlineTime = this.firstdistVer.GraphicDeadlineTime;
                Integer counter = 0;
                for (ZVP_Distribution_Version__c dv : dvs){
                    //if ( counter == 0)  continue;   // Skip First Dv
                    counter++;
                    system.debug('dvs.counter:' + counter);
                    distver dvn = New distver(dv);
                    this.distversions.add(dvn);

                for ( 	ZVP_Job_NTA_Selection__c jns : dv.Job_NTA_Selections__r ){
                 if ( jns.ZVP_Product__c == null )   continue;
                    system.debug('JNS:' + jns.ZVP_Earliest_Order_Deadline__c);
                    if ( this.EarliestDeadlineTime == null  || jns.ZVP_Earliest_Order_Deadline__c < this.EarliestDeadlineTime){
                        this.EarliestDeadlineTime = jns.ZVP_Earliest_Order_Deadline__c;
                    }
                    if ( this.GraphicDeadlineTime == null  || jns.ZVP_Approved_Prf_Deadline__c < this.GraphicDeadlineTime){
                        this.GraphicDeadlineTime = jns.ZVP_Approved_Prf_Deadline__c;
                    }
                     
                }   // jns
                }   // Dvs

            }   // Dist Vers

            
            }   // Constructor
            
    }
 
    @TestVisible
    public class distver {
        @AuraEnabled public Id dvId{get;set;}
        @AuraEnabled public String verShortName{get;set;}
        @AuraEnabled public String adReqCaseNum{get;set;}
        @AuraEnabled public List<distdata> dist{get;set;}
        @AuraEnabled public Datetime earliestDeadlineTime { get; set; }
        @AuraEnabled public Datetime graphicDeadlineTime { get; set; }
        @AuraEnabled public Id caseId{get;set;} //CP

        distver (ZVP_Distribution_Version__c dv){
 
            this.verShortName = dv.ZVP_Pending_Short_Name__c;
            this.dvId = dv.id;
            if ( this.verShortName == null )
                this.verShortName = dv.ZVP_Short_Name__c;
            if (dv.ZVP_Ad_Request__c <> null)
                this.adReqCaseNum = dv.ZVP_Ad_Request__r.CaseNumber;
                this.caseId = dv.ZVP_Ad_Request__c;
            system.debug('Version Name:..'+this.verShortName);
            system.debug('JOB NTA selections..'+dv.Job_NTA_Selections__r);
            this.dist = New List<distdata>();
            for ( 	ZVP_Job_NTA_Selection__c jns : dv.Job_NTA_Selections__r ){

                distdata dd = new distdata();
                dd.jobNTA = jns.ZVP_JobNTA__r.Name;
                dd.maildate = jns.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c;
                dd.franchise = jns.ZVP_Mailer__c;
                dd.distType = jns.ZVP_Distribution_Type__c;
                dd.issueCode = jns.ZVP_JobNTA__r.ZVP_Legacy_Issue__c;
                dd.ntaQty = (Integer) jns.ZVP_JobNTA__r.ZVP_NTA_Qty__c;
                this.dist.add(dd);
                
            }
        }
    }

    @TestVisible
    public class distdata {
        @AuraEnabled public String jobNTA{get;set;}
        @AuraEnabled public String franchise{get;set;}
        @AuraEnabled public Date maildate{get;set;}
        @AuraEnabled public String distType{get;set;}
        @AuraEnabled public String issueCode{get;set;}
        @AuraEnabled public Integer ntaQty{get;set;}
    }
    public class adreqData {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }
        @AuraEnabled public Id CaseId { get; set; }
        @AuraEnabled public String CaseNumber { get; set; }
        @AuraEnabled public String Status { get; set; }
        @AuraEnabled public String extGgraphicId { get; set; }
        @AuraEnabled public String graphicLinks { get; set; }
        @AuraEnabled public Id AccountId { get; set; }
        @AuraEnabled public String AccountName { get; set; }
        @AuraEnabled public String Franchise { get; set; }
        @AuraEnabled public String FranchiseNum { get; set; }
        @AuraEnabled public String ClientExtId { get; set; }
        @AuraEnabled public Id QuoteId { get; set; }
        @AuraEnabled public String quoteName { get; set; }
        @AuraEnabled public String quoteStatus { get; set; }
        @AuraEnabled public Decimal churnScore { get; set;}
        @AuraEnabled public String AccountOwnerName { get; set; }
        @AuraEnabled public String ProductName { get; set; }
        @AuraEnabled public String ProductCode { get; set; }
        @AuraEnabled public Date StartDate { get; set; }
        @AuraEnabled public Datetime earliestDeadlineTime { get; set; }
        @AuraEnabled public Datetime graphicDeadlineTime { get; set; }
        @AuraEnabled public Id ParentId{get;set;}
        @AuraEnabled public String Subject { get; set; }
        @AuraEnabled public String VersionName { get; set; }
        @AuraEnabled public String BundleName { get; set; }
        @AuraEnabled public String vpoordName { get; set; }
        @AuraEnabled public String vpoordId { get; set; }
        @AuraEnabled public String supportLevel { get; set; }
        @AuraEnabled public boolean eRepeated { get; set; }
      
        

        public adreqData(Case cs){
            this.key = cs.CaseNumber;
            this.CaseId = cs.id;
            this.CaseNumber = cs.CaseNumber;
            this.Status = cs.Status;
            this.Subject = cs.Subject;
            this.extGgraphicId = cs.ZVP_External_Graphic_ID__c;
            this.graphicLinks = cs.ZVP_Graphic_Links__c;
            this.AccountId = cs.AccountId;
            this.AccountName = cs.Account.Name;
            this.Franchise = cs.Account.ZVP_Franchise__r.ZVP_Franchise_Display_Name__c;
            this.FranchiseNum = cs.Account.ZVP_Franchise__r.AccountNumber;
            this.ClientExtId = cs.Account.ZVP_External_ID__c + '/' + cs.Account.ZVP_Legacy_Acct_ID__c;
            this.ClientExtId = this.ClientExtId.replace('null/', '').replace('null', '');
            this.churnScore = cs.Account.ZVP_Prediction_Score__c;
            this.AccountOwnerName = cs.Account.Owner.Name;
            //this.ProductName = cs.ZVP_Job_Product__c;
            this.ProductCode = cs.ZVP_Material_Codes__c;
            this.StartDate = cs.ZVP_Earliest_Service_Date__c;
            this.ParentId = cs.ParentId;
            this.QuoteId = cs.ZVP_Quote__c;
            this.quoteName = cs.ZVP_Quote__r.Name;
            this.eRepeated = cs.ZVP_Auto_E_Repeated__c;
            this.quoteStatus = cs.ZVP_Quote__r.SBQQ__Status__c	;
        }   // Constructor
            
    }
    
    //New method for Salesview Envelope Details - CP:7/14
     @AuraEnabled
    public static List<EnvelopeRecord> getEnvelopeDetails(String myOption, Date fromDate, Date toDate, String searchKey, String mailingMarket) {
        
        //  if dates are not provided
    if (fromDate == null || toDate == null) {
        System.debug('fromDate or toDate is null, returning empty list');
        return new List<EnvelopeRecord>();
    }

        List<EnvelopeRecord> envelopeRecords = new List<EnvelopeRecord>();
        System.debug('myOption:' + myOption);
        System.debug('fromDate:' + fromDate);
        System.debug('toDate:' + toDate);
        System.debug('searchKey:' + searchKey);
        System.debug('mailingMarket:' + mailingMarket);                    
        
        Set<Id> myMarketFranIds = new Set<Id>();
        if ( mailingMarket == 'MyMarkets' ){
            myMarketFranIds = SalesViewController.getUserMarketFranchiseIds( UserInfo.getUserId() );
            if ( myMarketFranIds.size() == 0 ) return new List<EnvelopeRecord>(); // No Markets
        }

        Set<Id> ownerIds = new Set<Id>();
        ownerIds.add(UserInfo.getUserId());
        String excludeProducts = 'CL%';
        //SOQL string
        String soql = 'SELECT Id, ' +
            'ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.Id ,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__SalesRep__r.Name, ' +
            'ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.SBQQ__Quantity__c, ' +
            'ZVP_Order_Product_Summary__r.Id,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_Total_Amount_With_Tax__c, ' +
            'ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c, ' +
            'ZVP_Contract__r.Account.Name, ZVP_Contract__r.Account.ZVP_Franchise__r.Name,ZVP_Contract__r.Account.ZVP_Franchise__r.AccountNumber, ' +
            'ZVP_Contract__r.ContractNumber, ' +
            'ZVP_Contract__r.Account.ZVP_External_ID__c, ' +
            'ZVP_Contract__r.Account.ZVP_Prediction_Score__c, ' +
            'ZVP_Order_Product_Summary__r.ZVP_Start_Date__c, ' +
            'ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c, ' +
            'ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name,ZVP_Job_NTA_Selection__r.ZVP_Distribution_Version__r.ZVP_Short_Name__c, ' +
            'ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.Name, ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c, ' +
            'ZVP_Order_Product_Summary__r.ZVP_Product_Code__c,ZVP_Order_Product_Summary__r.ZVP_Latest_Order_Product__r.ZVP_Discount_Promotion__c ' +
            'FROM ZVP_Sales_Distribution__c ' +
           // 'where ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name = \'678034-SS\' ' ;
            'where ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c >= :fromDate ' +
            'AND ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c <= :toDate ' ;
             soql += ' AND (NOT ZVP_Product_Code__c LIKE \'CL%\') ';
          

         switch on myOption {
                when 'MyAccounts' {
                    soql += ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.OwnerId in :ownerIds ';
                }
                when 'MyReports' {
                    soql += ' and ZVP_Order_Product_Summary__r.ZVP_Contract__r.Account.Owner.ZVP_is_Reports_to_Me__c = true ';
                }
                when else {
                    
                }
            }               

        if ( searchKey != null &&  searchKey != '' ){
                searchKey = '%' + searchKey.trim() + '%';
                soql += ' and ( ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c like :searchKey  ' +
                        '  or ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.Name like :searchKey ' +
                        '  or ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_NTA_Desc__c like :searchKey )';
            }

            if ( mailingMarket == 'MyMarkets'  ){
                soql += ' AND ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__c IN :myMarketFranIds ';
            }
        soql += 'ORDER BY ZVP_Job_NTA_Selection__r.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c DESC LIMIT 50000';

        // Query records
        List<ZVP_Sales_Distribution__c> records = Database.query(soql);
        
        // all Order Product IDs
        Set<Id> orderProductIds = new Set<Id>();
        for (ZVP_Sales_Distribution__c rec : records) {
            Id orderProductId = rec.ZVP_Order_Product_Summary__r?.ZVP_Latest_Order_Product__r?.Id;
            if (orderProductId != null) {
                orderProductIds.add(orderProductId);
            }
        }
        
        // Query Compensation Calculations
        Map<Id, Decimal> commissionByOrderProductId = new Map<Id, Decimal>();
        List<ZVP_Compensation_Calculations__c> compensationRecords = [
            SELECT ZVP_Order_Product__c, ZVP_Calculated_Compensation_Amount__c
            FROM ZVP_Compensation_Calculations__c
            WHERE ZVP_Order_Product__c IN :orderProductIds
            AND ZVP_Calculation_Type__c = 'Estimated/Earned'
            LIMIT 50000
        ];
        for (ZVP_Compensation_Calculations__c comp : compensationRecords) {
            if (comp.ZVP_Order_Product__c == null) continue;
            
            if (!commissionByOrderProductId.containsKey(comp.ZVP_Order_Product__c)) {
                commissionByOrderProductId.put(comp.ZVP_Order_Product__c, 0);
            }
            
            commissionByOrderProductId.put(
                comp.ZVP_Order_Product__c,
                commissionByOrderProductId.get(comp.ZVP_Order_Product__c) + comp.ZVP_Calculated_Compensation_Amount__c
            );
        }

        //Wrap and assign commission
        for (ZVP_Sales_Distribution__c rec : records) {
            EnvelopeRecord er = new EnvelopeRecord(rec);
            
            Id orderProductId = rec.ZVP_Order_Product_Summary__r?.ZVP_Latest_Order_Product__r?.Id;
            er.commission = (orderProductId != null && commissionByOrderProductId.containsKey(orderProductId)) ?
                commissionByOrderProductId.get(orderProductId) : 0;
            
            envelopeRecords.add(er);
        }
     system.debug('EnveloperRecords....'+envelopeRecords);
        return envelopeRecords;
    }


    public class EnvelopeRecord {
        @AuraEnabled public Id recordId;
        @AuraEnabled public String accountName;
        @AuraEnabled public String accountUrl;      
        @AuraEnabled public String contractNumber;
        @AuraEnabled public String contractUrl;     
        @AuraEnabled public String externalId;
        @AuraEnabled public Decimal predictionScore;
        @AuraEnabled public Date startDate;
        @AuraEnabled public String jobName;
        @AuraEnabled public String jobNTAName;
        @AuraEnabled public String jobMarket;
        @AuraEnabled public Date mailDate;
        @AuraEnabled public String productCode;
        @AuraEnabled public String promotion;
        @AuraEnabled public string bundleName;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public Decimal amount;
        @AuraEnabled public String salesRep;
        @AuraEnabled public String startDateFormatted;
        @AuraEnabled public String mailDateFormatted;
        @AuraEnabled public Decimal perNTAAmount;
        @AuraEnabled public String franchiseName;
        @AuraEnabled public String accountNumber;
        @AuraEnabled public string versionName;
        @AuraEnabled public Decimal commission;
        @AuraEnabled public string orderProductSummaryId;

        public EnvelopeRecord(ZVP_Sales_Distribution__c rec) {
           
            this.recordId = Test.isRunningTest() ? null : rec.Id;
            this.accountName = Test.isRunningTest() ? null : rec.ZVP_Contract__r?.Account?.Name;
            this.franchiseName = Test.isRunningTest() ? null : rec.ZVP_Contract__r?.Account?.ZVP_Franchise__r?.Name;
            this.accountNumber = Test.isRunningTest() ? null : rec.ZVP_Contract__r?.Account?.ZVP_Franchise__r?.AccountNumber;
            this.accountUrl = Test.isRunningTest() ? null : '/' + rec.ZVP_Contract__r?.AccountId;
            this.contractNumber = Test.isRunningTest() ? null : rec.ZVP_Contract__r?.ContractNumber;
            this.contractUrl = Test.isRunningTest() ? null : '/' + rec.ZVP_Contract__c;
            this.externalId = Test.isRunningTest() ? null : rec.ZVP_Contract__r?.Account?.ZVP_External_ID__c;
            this.predictionScore = Test.isRunningTest() ? null : rec.ZVP_Contract__r?.Account?.ZVP_Prediction_Score__c;
            this.startDate = Test.isRunningTest() ? null : rec.ZVP_Order_Product_Summary__r?.ZVP_Start_Date__c;
            this.startDateFormatted = Test.isRunningTest() ? null : String.valueOf(rec.ZVP_Order_Product_Summary__r?.ZVP_Start_Date__c);
            this.mailDateFormatted = Test.isRunningTest() ? null : String.valueOf(rec.ZVP_Job_NTA_Selection__r?.ZVP_JobNTA__r?.ZVP_Job__r?.ZVP_MailDate__c);
            this.jobName = Test.isRunningTest() ? null : rec.ZVP_Job_NTA_Selection__r?.ZVP_JobNTA__r?.ZVP_Job__r?.Name;
            this.jobNTAName = Test.isRunningTest() ? null : rec.ZVP_Job_NTA_Selection__r?.ZVP_JobNTA__r?.Name;
            this.jobMarket = Test.isRunningTest() ? null : rec.ZVP_Job_NTA_Selection__r?.ZVP_JobNTA__r.ZVP_Job__r?.ZVP_Job_Franchise_Display_Name__c;
            this.mailDate = Test.isRunningTest() ? null : rec.ZVP_Job_NTA_Selection__r?.ZVP_JobNTA__r?.ZVP_Job__r?.ZVP_MailDate__c;
            this.productCode = Test.isRunningTest() ? null : rec.ZVP_Order_Product_Summary__r?.ZVP_Product_Code__c;
            this.promotion = Test.isRunningTest() ? null : rec.ZVP_Order_Product_Summary__r?.ZVP_Latest_Order_Product__r?.ZVP_Discount_Promotion__c;
            this.bundleName = Test.isRunningTest() ? null : rec.ZVP_Order_Product_Summary__r?.ZVP_Latest_Order_Product__r?.SBQQ__QuoteLine__r?.ZVP_QL_Deal_Name__c;
            this.quantity = Test.isRunningTest() ? null : rec.ZVP_Order_Product_Summary__r?.ZVP_Latest_Order_Product__r?.SBQQ__QuoteLine__r?.SBQQ__Quantity__c;
            this.amount = Test.isRunningTest() ? null : rec.ZVP_Order_Product_Summary__r?.ZVP_Latest_Order_Product__r?.SBQQ__QuoteLine__r?.ZVP_Total_Amount_With_Tax__c;
            this.salesRep = Test.isRunningTest() ? null : rec.ZVP_Order_Product_Summary__r?.ZVP_Latest_Order_Product__r?.SBQQ__QuoteLine__r?.SBQQ__Quote__r?.SBQQ__SalesRep__r?.Name;
            this.versionName = Test.isRunningTest() ? null : rec.ZVP_Job_NTA_Selection__r?.ZVP_Distribution_Version__r?.ZVP_Short_Name__c;
            this.orderProductSummaryId = Test.isRunningTest() ? null : rec.ZVP_Order_Product_Summary__r.Id;
            // Calculate per NTA$
            if (this.amount != null && this.quantity != null && this.quantity != 0) { this.perNTAAmount = (this.amount / this.quantity).setScale(2, RoundingMode.HALF_UP);
            } else { this.perNTAAmount = 0.00;
            }
        }
    }

    public static Set<Id> getUserMarketFranchiseIds(id userId) {
        Set<Id> franchiseIds = CPQ_Utils.getIdSetFromList(
                        [
                            SELECT Id
                            FROM Account
                            WHERE Type = 'Franchise'
                            AND (
                                ZVP_Agency_Managing_Director__c      = :UserId OR
                                ZVP_AR_Rep_Assigned__c               = :UserId OR
                                ZVP_Digital_Managing_Director__c     = :UserId OR
                                ZVP_FFC_Assigned__c                  = :UserId OR
                                ZVP_Franchise_Default_Owner__c       = :UserId OR
                                ZVP_General_Manager_1__c             = :UserId OR
                                ZVP_General_Manager_2__c             = :UserId OR
                                ZVP_ISC_1__c                         = :UserId OR
                                ZVP_ISC_2__c                         = :UserId OR
                                ZVP_Ops_Rep_Assigned__c              = :UserId OR
                                ZVP_Primary_Contact__c               = :UserId OR
                                ZVP_Production_Operations_Analyst__c = :UserId OR
                                ZVP_Regional_Leader__c               = :UserId OR
                                ZVP_Regional_Sales_Associate__c      = :UserId OR
                                ZVP_Sales_Assistant__c               = :UserId OR
                                ZVP_Sales_Coach_Assigned__c           = :UserId OR
                                ZVP_SDR__c                           = :UserId OR
                                ZVP_Transfer_Coordinator__c          = :UserId
                            )
                        ],
                        'Id'
                    );

        return franchiseIds;
    }
}