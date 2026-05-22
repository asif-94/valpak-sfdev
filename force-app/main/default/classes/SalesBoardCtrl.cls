/* *
 * Created by akantipu on 6/29/2020.
 * 03/25/2021 Elle Baird Added contracts up for renewal
 * 3/23/222 - Enhance code to Consider Cancel Subscriptions
 */

public with sharing class SalesBoardCtrl {
    public static Id system_comp_recordTypeId = Util.getRecordType('ZVP_System_Comp_Calculation');
//----------------------------------------------------------------------------//
    @AuraEnabled(cacheable=true)
    public static List<jobsList> getjobs(ID franId, String jobParam) {
        List<jobsList> jobs = new List<jobsList>();
        Id CurrId ;
        Set<Id> prevJobIds = new Set<Id>();

        System.debug('franId:' + franId);
        System.debug('jobParam:' + jobParam);
        Date currposDate = system.today();
        if ( jobParam <> null){
            currposDate = [select ZVP_MailDate__c from ZVP_Job__c where id = :jobParam ]?.ZVP_MailDate__c; 
        }
        System.debug('currposDate:' + currposDate);

        List<ZVP_Job__c> j1  = [Select Id, Name from ZVP_Job__c WHERE ZVP_Franchise__c = :franId
                    and ZVP_MailDate__c <= :currposDate ORDER BY ZVP_MailDate__c Desc limit 12];

        //jobs.allJobs.addall(j1);
        for(ZVP_Job__c j: j1){
            prevJobIds.add(j.id);
        }

        // Read Past 12 Jobs and Future 24 Jobs if any
        String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('ZVP_Job__c') +
                            ' FROM ZVP_Job__c ' +
                            'WHERE ZVP_Franchise__c = \'' + franId + '\' ' +
                            ' and ( id in :prevJobIds or ZVP_MailDate__c > :currposDate  ) ' +
                            ' ORDER BY ZVP_MailDate__c  limit 36';
        List<ZVP_Job__c> j2 = Database.query(soql );



        for(ZVP_Job__c j: j2){


            jobsList job = new jobsList();
            job.job = j;
            job.futureJobFlag = false;
            job.currentJobFlag = false;
            if ( j.ZVP_MailDate__c > date.today())
                job.futureJobFlag = true;


            if (CurrId == null ) {
                if ( j.ZVP_InsDeadline_DT__c > date.today() ) {
                    CurrId = j.id;
                    job.currentJobFlag = true;
                }


            }

            jobwrapper cJobwrapper = getDateRange(j.id);
            job.st_date = cJobwrapper.st_date;
            job.end_date = cJobwrapper.end_date;
            job.tabTitle = 'Job:' + j.Name + ' Sales  Start Date: [ ' 
                                    + cJobwrapper.st_date.format() + ' - ' +
                                    cJobwrapper.end_date.format() + ' ] ';
            jobs.add(job);
        }
        //jobs.sort();
        system.debug('jobs:' + jobs);
        return  jobs;
    }       // get Jobs
//----------------------------------------------------------------------------//
    @AuraEnabled(cacheable=true)
    public static List<acceptedSale> getacceptedSales(ID jobId, ID StaffId, String ProductGroup ) {
        system.debug('jobID: ' + jobId);
        system.debug('StaffId: ' + StaffId);
        system.debug('ProductGroup: ' + ProductGroup);
        return getacceptedSales_now(jobId, StaffId, null, false, ProductGroup);
    }
//----------------------------------------------------------------------------//
    public static List<acceptedSale> getacceptedSales_now(ID jobId,ID StaffId, Set<Id> exclacctsIds, Boolean isprevSales, String ProductGroup ) {
        
        List<acceptedSale> sales = new List<acceptedSale>();

        
    // Id StaffUserId = [select Id, ZVP_User__c   from ZVP_UserStaff__c where ID = :StaffId ]?.ZVP_User__c; 
    Id StaffUserId ;
    if ( StaffId <> null){
        StaffUserId =  lwcWithoutSecurityGeneralMethods.readUserStaffrecord(StaffId)?.ZVP_User__c;
    }
        

        Id  franId;
        Date st_date;
        Date end_date;
        jobwrapper cJobwrapper = getDateRange(jobId);
        franId = cJobwrapper.job.ZVP_Franchise__c;
        st_date = cJobwrapper.st_date;
        end_date = cJobwrapper.end_date;
        system.debug('st_date:' + st_date) ;
        system.debug('end_Date:' + end_Date) ;
        //Set<Id> subIds = new Set<Id>();
        // Find All Subscriptions that Start with in Date Range or Top Level Items St/End Fall within Date Range to cover multi-month Sale
        String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('SBQQ__Subscription__c') +
                ' ,SBQQ__Contract__r.AccountId, SBQQ__Contract__r.Account.Name ' +
                ' ,SBQQ__Contract__r.Account.ZVP_External_ID__c,  SBQQ__Contract__r.ContractNumber' +
                ' ,SBQQ__Contract__r.Account.ZVP_Prediction_Score__c' +
                ' ,SBQQ__Contract__r.Owner.Name, SBQQ__Product__r.Family, SBQQ__Product__r.ZVP_Product_Group__c ' +
                ' ,SBQQ__Product__r.Name,SBQQ__Product__r.ProductCode, SBQQ__QuoteLine__r.SBQQ__PackageTotal__c' +
                ' ,SBQQ__QuoteLine__r.ZVP_Aggregated_Quantity__c,SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c ' +
                ' ,( Select  Id, ProductCode,ProductFamily, Quantity, Price,SBQQ__ListPrice__c, ' +
                    ' SBQQ__QuoteLine__c, ZVP_Staff_Sales_Header__c, SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c  from SBQQ__ChildAssets__r) ' +
                ' FROM  SBQQ__Subscription__c ';
        String soql1 = ' WHERE SBQQ__Contract__r.Account.Name <> null and SBQQ__Contract__r.Account.ZVP_Franchise__c = :franId  ' +
                ' and  ( NOT SBQQ__Product__r.ProductCode like \'Wrapper_Bundle%\' ) ' +
                ' and SBQQ__Product__r.ProductCode <> \'Go_Live_Balance_Forward\' '  +
                ' and ( ( SBQQ__SubscriptionStartDate__c >= :st_date and  SBQQ__SubscriptionStartDate__c <= :end_date ) ' +
                ' or  ( SBQQ__SubscriptionStartDate__c <= :end_Date and  SBQQ__SubscriptionEndDate__c >= :st_date and SBQQ__Product__r.Family = \'Valpak Digital\' ) ) ';
        if ( StaffUserId <> null)
            soql1 += ' and SBQQ__Contract__r.Account.OwnerId = :StaffUserId ';

        if ( exclacctsIds <> null ){
            soql1 += ' and ( NOT SBQQ__Contract__r.AccountId in :exclacctsIds ) ';
        }
        // Exlcude Out of business and blocked Accounts for Potential Sales
        if ( isprevSales == true){
            soql1 += ' and SBQQ__Contract__r.Account.ZVP_Block_Reason__c = null ' +
                    ' and ( NOT SBQQ__Contract__r.Account.ZVP_Account_Status__c like \'%Out of Business%\' ) ' +
                    ' and ( NOT SBQQ__Contract__r.Account.ZVP_Status__c like \'%Out of Business%\' )';
        }

        String soqlo = ' Order by SBQQ__Contract__r.Account.Name, Name';
        //soql1 += ' and SBQQ__Contract__r.ContractNumber >= \'00041249\' ';       // ONLY TEST
        String soql2 = ' WHERE Id in :revsubIds  ';
        list<SBQQ__Subscription__c> subs =  Database.query(soql + soql1 + soqlo);
        Map<Id, SBQQ__Subscription__c> mapSub = new Map<Id, SBQQ__Subscription__c> ();
        // Find Revised Subscriptions
        Set<Id> allsubIds  = CPQ_Utils.getIdSetFromList(subs, 'Id');
        Set<Id> reqBysubIds  = CPQ_Utils.getIdSetFromList(subs, 'SBQQ__RequiredById__c');
        Set<Id> revsubIds  = CPQ_Utils.getIdSetFromList(subs, 'SBQQ__RevisedSubscription__c');
        system.debug('Revised Subc:' + revsubIds);
        if ( revsubIds.size() > 0) {
            list<SBQQ__Subscription__c> subsRev =  Database.query(soql + soql2);
            for (SBQQ__Subscription__c sr: subsRev ){
                if ( allsubIds.contains(sr.id) == false ){
                    subs.add(sr);
                    allsubIds.add(sr.id);
                }

            }
        }

        // Consider Revised Subscriptions and Net Qty
        for (SBQQ__Subscription__c sub: subs ){
            if ( sub.SBQQ__RevisedSubscription__c == null ){
                sub.SBQQ__NetPrice__c = sub.ZVP_Package_Total__c;
                mapSub.put(sub.id, sub);
                continue;
            }
            else {
                // Get Original Subsc and Update Qty
                SBQQ__Subscription__c sorginal = mapSub.get(sub.SBQQ__RevisedSubscription__c) ;
                if (sorginal == null) continue;
                sorginal.SBQQ__Quantity__c += sub.SBQQ__Quantity__c;
                sorginal.SBQQ__NetPrice__c +=  sub.ZVP_Package_Total__c;
                mapSub.put(sorginal.id, sorginal);      
            }
        } // Net Subs
        LIst<SBQQ__Subscription__c> lstSubAll = new List<SBQQ__Subscription__c>();
        for ( SBQQ__Subscription__c s: mapSub.values() ) {
            if ( s.SBQQ__Quantity__c > 0)
                lstSubAll.add ( s);
        }

       // system.debug('subs:' + JSON.serialize(subs));
       // system.debug('reqBysubIds:' + JSON.serialize(reqBysubIds));


        // Summarize Sales by Account, Contract, Product
        Map<String, acceptedSale> mapSales = New Map<String, acceptedSale>();
        Map<String, acceptedSale> mapchildSales = New Map<String, acceptedSale>();
        Map<String, Set<Id>> mapsshs = New Map<String, Set<Id>>();
        Set<Id> allsshIds = new Set<Id>();
        Set<Id> allqlIds = new Set<Id>();

        //elle new info start
        Set<Id> headerIds = CPQ_Utils.getIdSetFromList(subs,'ZVP_Sales_Line_Header__c');

        List<ZVP_Distribution_Version__c> versions = [  SELECT Id, ZVP_Pending_Short_Name__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Sales_Line_Header__c,
        ( select id, Name, ZVP_JOBNTA__c, ZVP_Distribution_Version__c, ZVP_Double_Insert__c,ZVP_Distribution_Type__c,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
                ZVP_JOBNTA__r.ZVP_Job__r.Name,
                        ZVP_JOBNTA__r.ZVP_NTA__c from Job_NTA_Selections__r
                WHERE   ZVP_Is_Deleted__c = false
                AND ZVP_Pending_Delete__c = FALSE
                ORDER BY ZVP_Distribution_Version__c, ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c, ZVP_Distribution_Type__c, ZVP_JOBNTA__r.ZVP_Job__r.Name, ZVP_JOBNTA__r.Name
        )
        FROM ZVP_Distribution_Version__c
                                            WHERE ZVP_Sales_Line_Header__c in :headerIds
                                            AND ZVP_Pending_Delete__c = FALSE
                                            ORDER BY ZVP_Sales_Line_Header__c, ZVP_Pending_Short_Name__c];
       // System.debug('Versions: ' + JSON.serialize(versions));

        Map<String, List<SObject>> slhVersions = CPQ_Utils.getMapWithListFromSObjectListPropAny(versions, 'ZVP_Sales_Line_Header__c');
    //elle new info end

    Set<Id> usedslhIds = new Set<Id>();

        for (SBQQ__Subscription__c s: lstSubAll ){

            String reqby = '';
            if (  s.SBQQ__RequiredById__c ==  null)
                //reqby = s.SBQQ__Contract__r.ContractNumber;
                reqby = s.SBQQ__Product__r.ProductCode;
            else 
                reqby = s.SBQQ__RequiredById__c;

            String key = s.SBQQ__Contract__r.ContractNumber + '-' +
                        reqby + '-' +  
                        s.SBQQ__SubscriptionStartDate__c;
            

            if ( ( s.SBQQ__RequiredById__c ==  null ||
                s.SBQQ__Product__r.Family == 'Valpak Print' ||
                s.SBQQ__Product__r.Family == 'Solo') ){
            acceptedSale sale = mapSales.get(key);
            if ( sale == null)
                sale = new acceptedSale();
            sale.key = key;
            sale.AccountId = s.SBQQ__Contract__r.AccountId;
            sale.AccountName = s.SBQQ__Contract__r.Account.Name;
            sale.ClientExtId = s.SBQQ__Contract__r.Account.ZVP_External_ID__c;
            sale.churnScore = s.SBQQ__Contract__r.Account.ZVP_Prediction_Score__c;
            sale.ContractId = s.SBQQ__Contract__c;
            sale.ContractNumber = s.SBQQ__Contract__r.ContractNumber;
            sale.ContractOwnerName = s.SBQQ__Contract__r.Owner.Name;
            sale.ProductName = s.SBQQ__Product__r.Name;
            sale.ProductCode = s.SBQQ__Product__r.ProductCode;
            sale.DealName = s.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c;
            sale.Discount_Promotion = s.ZVP_Discount_Promotion__c;
            if (s.SBQQ__Product__r.Family != 'Solo' ){
                sale.quantity += s.SBQQ__Quantity__c;
            }
            // Show Amount in only Sub Start Month
            if ( s.SBQQ__SubscriptionStartDate__c >= st_date && 
                s.SBQQ__SubscriptionStartDate__c <= end_date) {
                   // sale.PackageTotal += s.SBQQ__QuoteLine__r.SBQQ__PackageTotal__c == null ? 0 : s.SBQQ__QuoteLine__r.SBQQ__PackageTotal__c   ;
                    sale.PackageTotal += s.SBQQ__NetPrice__c == null ? 0 : s.SBQQ__NetPrice__c   ;
                }
            sale.StartDate = s.SBQQ__SubscriptionStartDate__c;

            // Product Group Filter
            if ( ProductGroup <> 'All' && s.SBQQ__Product__r.ZVP_Product_Group__c != ProductGroup )
                    continue;

            

            // Add SSH Ids Set
            Set<Id> sshids = mapsshs.get(key);
            if ( sshids == null)
                sshids = new Set<Id>();
            for ( Asset asset: s.SBQQ__ChildAssets__r){
                sshids.add(asset.ZVP_Staff_Sales_Header__c);
                allsshIds.add(asset.ZVP_Staff_Sales_Header__c);
                allqlIds.add(asset.SBQQ__QuoteLine__c);     // Add Asset QL

                String keyA = key + '-' + asset.ProductCode;
                acceptedSale chldSale = mapchildSales.get(keyA);
                if ( chldSale == null)
                    chldSale = new acceptedSale();
                chldSale.key = key;         // Keep Main Key
                chldSale.ProductCode = asset.ProductCode;
                chldSale.quantity += asset.Quantity;

                if (s.SBQQ__Product__r.Family == 'Solo' && asset.ProductCode.contains('SOLO_Postcard') ){
                    sale.quantity += asset.Quantity;    
                }

                chldSale.PackageTotal += asset.Price == null ? 0 :  asset.Quantity * asset.Price   ;
                mapchildSales.put(keyA, chldSale);

                // Add Print Prod Assets Total to Calculate CPM Exclude Suppliments/Postage
                if ( asset.ProductFamily == 'Valpak Print' && 
                    ! asset.ProductCode.contains('_EXT') &&
                    ! asset.ProductCode.contains('_Postage') ){
                    sale.PrintProdTotal += asset.Price == null ? 0 : asset.Quantity * asset.Price   ;
                }
                sale.DealName = asset.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c;
            }


            

            // Find Degital flags based on Req by Sub
            /*
            if ( s.SBQQ__RequiredById__c != null) {
                List<SBQQ__Subscription__c> lstDigSub =  mapDigSubs.get(s.SBQQ__RequiredById__c);
                system.debug('lstDigSub:' + lstDigSub);
                if ( lstDigSub != null)  {
                for ( SBQQ__Subscription__c ds: lstDigSub) {
                  allqlIds.add(ds.SBQQ__QuoteLine__c);     // Add Dig QL
                    allsshIds.add(ds.ZVP_Staff_Sales_Header__c);
                    if ( ds.SBQQ__Product__r.Name == 'Digital Package'){
                        sale.PackageTotal += ds.SBQQ__QuoteLine__r.SBQQ__PackageTotal__c == null ? 0 : ds.SBQQ__QuoteLine__r.SBQQ__PackageTotal__c   ;
                        sale.digital = true;
                    }

                    if ( ds.SBQQ__Product__r.Name == 'Call Tracking'){
                        sale.PackageTotal += ds.SBQQ__QuoteLine__r.SBQQ__PackageTotal__c == null ? 0 : ds.SBQQ__QuoteLine__r.SBQQ__PackageTotal__c   ;
                        sale.CallTracking = true;
                    }

                }
            }
            }   // Req By
            */
            mapsshs.put(key,sshids);

            allqlIds.add(s.SBQQ__QuoteLine__c);     // Add Sub QL
            
            // Add Distribution Version for Each SLH
            if (s.ZVP_Sales_Line_Header__c <> null && slhVersions.get(s.ZVP_Sales_Line_Header__c) <> null &&
                usedslhIds.contains(s.ZVP_Sales_Line_Header__c) == false ) {
                    
                usedslhIds.add(s.ZVP_Sales_Line_Header__c);     // Used Once
                List<ZVP_Distribution_Version__c> lstVer = slhVersions.get(s.ZVP_Sales_Line_Header__c);
                if ( sale.distversions == null)
                    sale.distversions = new List<distver>();        
                for(ZVP_Distribution_Version__c dv: lstVer){
                    distver distv = new distver( ) ;
                    distv.verName = dv.ZVP_Pending_Short_Name__c;
                    distdata dd = new distdata();
                    for(ZVP_Job_NTA_Selection__c jn: dv.Job_NTA_Selections__r){
                        if ( dd.job  <> jn.ZVP_JobNTA__r.ZVP_Job__r.Name) {
                            if ( dd.job != null) {
                            distv.dist.add(dd);
                                dd = new distdata();
                            }
                            dd.job =  jn.ZVP_JobNTA__r.ZVP_Job__r.Name;
                            dd.maildate =  jn.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c;
                            dd.NTAs = '';
                            dd.ntaCount = 0;
                            dd.distType = jn.ZVP_Distribution_Type__c;
                            dd.franchise =  jn.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c;
                        }
                        dd.NTAs = dd.NTAs + ' ' + jn.ZVP_JobNTA__r.ZVP_NTA__c;
                        dd.ntaCount++;
                    }
                    if ( dd.job != null) distv.dist.add(dd);
                    sale.distversions.add(distv);
                }
            } //end if


            mapSales.put(key, sale);        // Now Add Line to Main Sales 
            } // Main Prod 
            else {
                // for Each Child Product Add a Summary to get Net Qty/Amt
                String keyC = key + '-' + s.SBQQ__Product__r.ProductCode;
                acceptedSale chldSale = mapchildSales.get(keyC);
                if ( chldSale == null)
                    chldSale = new acceptedSale();
                chldSale.key = key;         // Keep Main Key
                chldSale.ProductCode = s.SBQQ__Product__r.ProductCode;
                chldSale.quantity += s.SBQQ__Quantity__c;
                chldSale.PackageTotal += s.SBQQ__QuoteLine__r.SBQQ__PackageTotal__c == null ? 0 : s.SBQQ__QuoteLine__r.SBQQ__PackageTotal__c   ;
                mapchildSales.put(keyC, chldSale);
                acceptedSale sale = mapSales.get(key);
                if ( sale != null) {         // Add $ to Bundle Line
                    sale.PackageTotal += s.SBQQ__NetPrice__c == null ? 0 : s.SBQQ__NetPrice__c;
                    mapSales.put(key, sale);       
                }
            }

            

        }   //end for loop

        //system.debug('mapchildSales:' + mapchildSales);

        // Read Earned Commission Records
        List<ZVP_Compensation_Calculations__c> lstcompCalc = [select Id, ZVP_Quote_Line__c,ZVP_Staff_Sales_Header__c,
                            ZVP_Calculated_Compensation_Amount__c
            from ZVP_Compensation_Calculations__c
            where ZVP_Staff_Sales_Header__c in :allsshIds
            and ZVP_Calculation_Type__c = 'Estimated/Earned'
            and ZVP_Compensation_Status__c = 'Earned'
            and ( ZVP_Quote_Line__c in :allqlIds or
                    ZVP_Quote_Line__r.SBQQ__RequiredBy__c in :allqlIds )
            and recordtypeid = :system_comp_recordTypeId];
        Map<String, List<Sobject>> mapcompcalc = CPQ_Utils.getMapWithListFromSObjectListPropAny(lstcompCalc,'ZVP_Staff_Sales_Header__c');

        Map<String, List<acceptedSale>> mapChildByKey =  New Map<String, List<acceptedSale>>();
        for (acceptedSale child: mapchildSales.values() ){

        if(!mapChildByKey.containsKey(child.key) ){
            mapChildByKey.put(child.key, new List<acceptedSale>());
        }
        mapChildByKey.get(child.key).add(child);
        }

        //system.debug('mapChildByKey:' + mapChildByKey);

        // Prepare Final Results and Send
        Integer index = 0;
        for (acceptedSale s: mapSales.values() ){
            s.index = index++;
            String subProdCodes = '';

            // Exclude Net Quantity is Zero
            if ( s.Quantity <= 0)   Continue;

            
           // Fill All Sub Products Short Letters
            if ( mapChildByKey.get(s.key) <> null){
                for( acceptedSale ch: mapChildByKey.get(s.key)){
                    if (ch.Quantity <= 0) continue;     // Net Qty is 0 for Child Prod
                    if ( ch.ProductCode.contains('Local'))
                        s.subProducts = s.subProducts.replace('1', 'L');

                    if ( ch.ProductCode.contains('Facebook'))
                        s.subProducts = s.subProducts.replace('1', 'F');
                    if ( ch.ProductCode.contains('Website'))
                        s.subProducts = s.subProducts.replace('1', 'W');
                    if ( ch.ProductCode.contains('Overlay'))
                        s.subProducts = s.subProducts.replace('1', 'O');
                    if ( ch.ProductCode.contains('Mobile'))
                        s.subProducts = s.subProducts.replace('1', 'M');
                    if ( ch.ProductCode.contains('SEM'))
                        s.subProducts = s.subProducts.replace('1', 'S');
                        
                    if ( ch.ProductCode.contains('Outbound'))
                        s.subProducts = s.subProducts.replace('2', 'O');
                    if ( ch.ProductCode.contains('_BLK'))
                        s.subProducts = s.subProducts.replace('3', 'B');
                    if ( ch.ProductCode.contains('_EXT'))
                        s.subProducts = s.subProducts.replace('4', 'S');
                    if ( ch.ProductCode.contains('Digital_Package'))
                        s.subProducts = s.subProducts.replace('5', 'D'); 
                    if ( ch.ProductCode.contains('Call_Tracking'))
                        s.subProducts = s.subProducts.replace('6', 'C');

                    if ( ch.ProductCode.contains('Postage'))
                        s.subProducts = s.subProducts.replace('7', 'P');  
                    if ( ch.ProductCode.contains('Creative'))
                        s.subProducts = s.subProducts.replace('7', 'C');  
                    if ( ch.ProductCode.contains('Setup'))
                        s.subProducts = s.subProducts.replace('7', 'S');  

                }
            }
            s.subProducts = s.subProducts.replace('1', '_');
            s.subProducts = s.subProducts.replace('2', '_');
            s.subProducts = s.subProducts.replace('3', '_');
            s.subProducts = s.subProducts.replace('4', '_');
            s.subProducts = s.subProducts.replace('5', '_');
            s.subProducts = s.subProducts.replace('6', '_');
            s.subProducts = s.subProducts.replace('7', '_');
            system.debug('subProducts:' + s.subProducts);
          // Find Commission for all SSHs
            Set<Id> sshids = mapsshs.get(s.key);
            if ( sshids <> null) {
                for(Id sshid: sshids){
                    List<ZVP_Compensation_Calculations__c>  lstcc =  (List<ZVP_Compensation_Calculations__c> ) mapcompcalc.get(String.valueOf(sshid));
                    if ( lstcc == null ) Continue;
                    for ( ZVP_Compensation_Calculations__c cc: lstcc)
                        s.CommissionTotal += cc.ZVP_Calculated_Compensation_Amount__c;
           }        // All SSH

          } // SSH Ids found

            if ( s.Quantity <> 0 && s.PrintProdTotal > 0 ){
                s.CPM = s.PrintProdTotal / s.Quantity ;
            }
            sales.add(s);
        }
        system.debug('Accepted sales count: ' + sales.size());
        return sales;
    }

//----------------------------------------------------------------------------//
@AuraEnabled(cacheable=true)
public static List<vpoOrder> getSLHvpoOrders(ID jobId,ID StaffId, String ProductGroup ) {
        
    List<acceptedSale> sales = new List<acceptedSale>();
    Set<Id> allslhIds = new Set<Id>();
    List<vpoOrder> vpoOrders = new List<vpoOrder>();
    
// Id StaffUserId = [select Id, ZVP_User__c   from ZVP_UserStaff__c where ID = :StaffId ]?.ZVP_User__c; 
        Id StaffUserId ;
        if ( StaffId <> null){
            StaffUserId =  lwcWithoutSecurityGeneralMethods.readUserStaffrecord(StaffId)?.ZVP_User__c;
        }
    

    Id  franId;
    Date st_date;
    Date end_date;
    jobwrapper cJobwrapper = getDateRange(jobId);
    franId = cJobwrapper.job.ZVP_Franchise__c;
    st_date = cJobwrapper.st_date;
    end_date = cJobwrapper.end_date;
    system.debug('st_date:' + st_date) ;
    system.debug('end_Date:' + end_Date) ;

    // Find All Subscriptions that Start with in Date Range w/ SLH ID has Value
    String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('SBQQ__Subscription__c') +
            ' ,SBQQ__Contract__r.AccountId, SBQQ__Contract__r.Account.Name ' +
            ' ,SBQQ__Contract__r.Account.ZVP_External_ID__c,  SBQQ__Contract__r.ContractNumber' +
            ' ,SBQQ__Contract__r.Account.ZVP_Prediction_Score__c' +
            ' ,SBQQ__Contract__r.Owner.Name, SBQQ__Product__r.Family, SBQQ__Product__r.ZVP_Product_Group__c ' +
            ' ,SBQQ__Product__r.Name,SBQQ__Product__r.ProductCode, SBQQ__QuoteLine__r.SBQQ__PackageTotal__c' +
            ' ,SBQQ__QuoteLine__r.ZVP_Aggregated_Quantity__c,SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c ' +
            ' ,( Select  Id, ProductCode,ProductFamily, Quantity, Price,SBQQ__ListPrice__c, ' +
                ' SBQQ__QuoteLine__c, ZVP_Staff_Sales_Header__c, SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c  from SBQQ__ChildAssets__r) ' +
            ' FROM  SBQQ__Subscription__c ';
    String soql1 = ' WHERE SBQQ__Contract__r.Account.Name <> null ' +
            ' and SBQQ__Contract__r.Account.ZVP_Franchise__c = :franId  ' +
            ' and ZVP_Sales_Line_Header__c <> null ' + 
            ' and  ( NOT SBQQ__Product__r.ProductCode like \'Wrapper_Bundle%\' ) ' +
            ' and SBQQ__Product__r.ProductCode <> \'Go_Live_Balance_Forward\' '  +
            ' and ( ( SBQQ__SubscriptionStartDate__c >= :st_date and  SBQQ__SubscriptionStartDate__c <= :end_date ) ' +
            ' or  ( SBQQ__SubscriptionStartDate__c <= :end_Date and  SBQQ__SubscriptionEndDate__c >= :st_date and SBQQ__Product__r.Family = \'Valpak Digital\' ) ) ';
    if ( StaffUserId <> null)
        soql1 += ' and SBQQ__Contract__r.Account.OwnerId = :StaffUserId ';


    // Read Subscriptions and Collect SLH Ids
    list<SBQQ__Subscription__c> subs =  Database.query(soql + soql1 );
    for (SBQQ__Subscription__c s: subs ){
            // Product Group Filter
        if ( ProductGroup <> 'All' && s.SBQQ__Product__r.ZVP_Product_Group__c != ProductGroup )
            continue;
        allslhIds.add(s.id);
    }


    // Read all VPO Orders for those SLH and Have Dist Version 
    Integer index = 0;
    for ( Order__c o: [select Id, Name,ZVP_Account__r.OwnerId,
        ZVP_Account__r.Owner.Name, ZVP_Account__r.Owner.ZVP_Manager_Name__c,
        ZVP_Account__r.ZVP_Prediction_Score__c,
        ZVP_Account__r.Name, 
        ZVP_Account__r.ZVP_External_ID__c,  ZVP_Product__c,ZVP_Sales_Line_Header__r.ZVP_Short_Name__c,   
        ZVP_Distribution_Version__r.Name, ZVP_Order_Status__c, ZVP_Graphic_Status__c, 
        ZVP_Order_Qty__c, ZVP_Distribution_Qty__c, ZVP_Earliest_Delivery_Date__c, 
        ZVP_Distribution_Version__r.ZVP_Short_Name__c,ZVP_Proof_URL__c,
        ZVP_Graphic_Order__c 
    from Order__c 
    where ZVP_Account__r.ZVP_Franchise__c = :franId
    and ( ( ZVP_Sales_Line_Header__c in :allslhIds
        and ZVP_Sales_Line_Header__c <> null ) or 
        ( ZVP_Earliest_Delivery_Date__c >= :st_date and  ZVP_Earliest_Delivery_Date__c <= :end_date  ) ) ]){

            switch on ProductGroup {
                when 'Coupon' {
                    if ( !o.ZVP_Product__c.contains('CP')) Continue;
                }
                when 'Flyer' {
                    if ( !o.ZVP_Product__c.contains('F')) Continue;
                }
                when 'Circular' {
                    if ( !o.ZVP_Product__c.contains('CIR')) Continue;
                }
                when 'PlusOne' {
                    if ( !o.ZVP_Product__c.contains('DAP')) Continue;
                }
                when 'OnPak' {
                    if ( !o.ZVP_Product__c.contains('G')) Continue;
                }
                when else {
                    
                }
            }
            if ( StaffUserId <> null ) {
                if ( o.ZVP_Account__r.OwnerId <> StaffUserId ) Continue;
            }
            vpoOrder ord = new vpoOrder();
            ord.index = index++;
            ord.key = o.id;
            ord.vpoOrderId = o.id;
            ord.vpoOrderNum = o.ZVP_Graphic_Order__c;
            ord.AccountId = o.ZVP_Account__c;
            ord.AccountName = o.ZVP_Account__r.Name;
            ord.AccountOwnerName = o.ZVP_Account__r.Owner.Name;
            ord.ClientExtId = o.ZVP_Account__r.ZVP_External_ID__c;
            ord.churnScore = o.ZVP_Account__r.ZVP_Prediction_Score__c;
            ord.ProductCode = o.ZVP_Product__c;
            ord.VersionName = o.ZVP_Distribution_Version__r.ZVP_Short_Name__c;
            //if ( ord.VersionName == null )  ord.VersionName = '';
            ord.Quantity = o.ZVP_Order_Qty__c;
            ord.EarliestDeliveryDate = o.ZVP_Earliest_Delivery_Date__c;
            ord.OrderStatus = o.ZVP_Order_Status__c;
            if ( o.ZVP_Graphic_Status__c == null )
                ord.GraphicStatus = '';
            else 
                ord.GraphicStatus = o.ZVP_Graphic_Status__c;
            if ( o.ZVP_Proof_URL__c == null)
                ord.ProofUrl = '';
            else
                ord.ProofUrl = o.ZVP_Proof_URL__c; 

            vpoOrders.add(ord);
        }

        return vpoOrders;

}    
//----------------------------------------------------------------------------//
    @AuraEnabled(cacheable=true)
    public static List<acceptedSale> getPotentialSales(ID jobId, ID StaffId , String ProductGroup) {
        List<acceptedSale> potsales = new List<acceptedSale>();
        List<acceptedSale> prevMsales = new List<acceptedSale>();
        List<acceptedSale> prevYsales = new List<acceptedSale>();

        system.debug('jobID: ' + jobId);
        system.debug('StaffId: ' + StaffId);

        Id  franId;
        Date st_date;
        Date end_date;
        jobwrapper cJobwrapper = getDateRange(jobId);
        franId = cJobwrapper.job.ZVP_Franchise__c;
        st_date = cJobwrapper.st_date;
        end_date = cJobwrapper.end_date;
        system.debug('st_date:' + st_date) ;
        system.debug('end_Date:' + end_Date) ;

        // Find list of Accounts has Sales in the Current Period to Exclude
        List<SBQQ__QuoteLine__c> currql = [ select Id, Name,
                    SBQQ__Quote__r.SBQQ__Account__c
        from SBQQ__QuoteLine__c
        where SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c = :franId
            and SBQQ__StartDate__c > :cJobwrapper.st_date and  SBQQ__StartDate__c <= :cJobwrapper.end_date ];
        Set<Id> exclIds = CPQ_Utils.getIdSetFromList(currql,'SBQQ__Quote__r.SBQQ__Account__c');
        // First Find the Previous Job and Find actual Sales
        Id PrevMJobId ;
        List<ZVP_Job__c> lstjs = [select id, Name, ZVP_MailDate__c, ZVP_Franchise__c
                    from ZVP_Job__c
                    where ZVP_Franchise__c = :franId
                    and  ZVP_MailDate__c < :st_date
                    order by ZVP_MailDate__c desc LIMIT  1];
        if ( lstjs.size() > 0){
            PrevMJobId = lstjs[0].id;
            system.debug('PrevMJobId:' + PrevMJobId);
            prevMsales = getacceptedSales_now(PrevMJobId,StaffId, exclIds, true, ProductGroup);
            system.debug('prevMsales:' + prevMsales);
        }

        // First Find the Previous Year Job and Find actual Sales
        Id PrevYJobId ;
        date prev_ydate = end_Date.addDays(-365);
        lstjs = [select id, Name, ZVP_MailDate__c, ZVP_Franchise__c
        from ZVP_Job__c
        where ZVP_Franchise__c = :franId
        and  ZVP_MailDate__c <= :prev_ydate
        order by ZVP_MailDate__c desc LIMIT  1];
        if ( lstjs.size() > 0){
            PrevYJobId = lstjs[0].id;
            prevYsales = getacceptedSales_now(PrevYJobId,StaffId, exclIds, true, ProductGroup);
            system.debug('prevYsales:' + prevYsales);
        }

        for (acceptedSale pm :prevMsales){
            potsales.add(pm);
            exclIds.add(pm.AccountId);
        }
        for (acceptedSale py :prevYsales){
            if ( ! exclIds.contains( py.AccountId ) )
                    potsales.add(py);
        }
        return potsales;
    }
//----------------------------------------------------------------------------//
    @AuraEnabled(cacheable=true)
    public static List<cpqSale> getSales(ID jobId, ID StaffId, String sts, String ProductGroup) {
        List<cpqSale> sales = new List<cpqSale>();

        system.debug('jobID: ' + jobId);
        system.debug('StaffId: ' + StaffId);
        system.debug('ProductGroup: ' + ProductGroup);

       // Id StaffUserId = [select Id, ZVP_User__c   from ZVP_UserStaff__c where ID = :StaffId ]?.ZVP_User__c; 
       Id StaffUserId ;
       if ( StaffId <> null){
           StaffUserId =  lwcWithoutSecurityGeneralMethods.readUserStaffrecord(StaffId)?.ZVP_User__c;
       }
        Id  franId;
        Date st_date;
        Date end_date;
        jobwrapper cJobwrapper = getDateRange(jobId);
        franId = cJobwrapper.job.ZVP_Franchise__c;
        st_date = cJobwrapper.st_date;
        end_date = cJobwrapper.end_date;
        system.debug('st_date:' + st_date) ;
        system.debug('end_Date:' + end_Date) ;

     // Find List of SLH Ids for the Given Date Range based on Dist
        List<ZVP_Job_NTA_Selection__c> jnSel = [select Id, Name,
                    ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c
                    from ZVP_Job_NTA_Selection__c
                    where ZVP_JobNTA__r.ZVP_Job__c = :jobId
                    ];
        Set<Id> slhIds =  CPQ_Utils.getIdSetFromList(jnSel,'ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c');
        system.debug('slhIds:' + slhIds);

        // Find All QLs with SLH/St between Given Dates/Top Lines with Time Frame to Cover Multi-month Sale
        String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('SBQQ__QuoteLine__c') +
                ' ,SBQQ__Quote__r.Name,SBQQ__Quote__r.SBQQ__Type__c, SBQQ__Quote__r.SBQQ__Status__c' +
                ' ,SBQQ__RequiredBy__r.SBQQ__RequiredBy__c' +
                ' ,SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.SBQQ__Account__r.Name' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c,SBQQ__Quote__r.SBQQ__Account__r.Owner.Name' +
                ' ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Prediction_Score__c' +
                ' ,SBQQ__Quote__r.SBQQ__SalesRep__r.Name, SBQQ__Quote__r.SBQQ__SalesRep__r.ZVP_Manager_Name__c' +
                ' ,SBQQ__Product__r.Name, SBQQ__Product__r.Family,SBQQ__Product__r.ZVP_Product_Group__c, SBQQ__Product__r.SBQQ__SubscriptionPricing__c ' +
                ' FROM  SBQQ__QuoteLine__c ' +
                ' WHERE SBQQ__Quote__r.SBQQ__Account__r.Name <> null ' +
                ' and ( SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__c = :franId  ' +
                ' or  ZVP_Rate_Card_Franchise_Num__c = \'CLIPPER\') ' +
                ' and SBQQ__Quote__r.SBQQ__Status__c <> \'Cancelled\'  ' +
                ' and  ( NOT SBQQ__Product__r.ProductCode like \'Wrapper_Bundle%\' ) ' +
                ' and SBQQ__Product__r.ProductCode <> \'Go_Live_Balance_Forward\' '  +
                '  and ( ZVP_Sales_Line_Header__c in :slhIds' +
                ' or ( SBQQ__StartDate__c >= :st_date and  SBQQ__StartDate__c <= :end_date )   ' + 
                ' or ( SBQQ__RequiredBy__r.SBQQ__StartDate__c >= :st_date and  SBQQ__RequiredBy__r.SBQQ__StartDate__c <= :end_date )   ' + 
                ' or ( SBQQ__EffectiveStartDate__c <= :end_Date and  SBQQ__EffectiveEndDate__c >= :st_date and SBQQ__RequiredBy__c = null )  ) ';
        if ( sts == 'Accepted')
            soql  += ' and SBQQ__Quote__r.SBQQ__Status__c = \'Accepted\' ';
        else
            soql  += ' and SBQQ__Quote__r.SBQQ__Status__c <> \'Accepted\' ';
        if ( StaffUserId <> null)
            soql  += ' and SBQQ__Quote__r.SBQQ__Account__r.OwnerId  = :StaffUserId ';
            
        soql  += ' order by SBQQ__Quote__r.SBQQ__Account__r.Name,  SBQQ__Quote__c, SBQQ__Number__c ';
        system.debug('In Progress SOQL:' + soql);

        list<SBQQ__QuoteLine__c> qls =  Database.query(soql);

        // Collect Digital and Call Tracing by Parent Id
        Map<Id, SBQQ__QuoteLine__c> mapDigpack = new Map<Id, SBQQ__QuoteLine__c>();
        Map<Id, SBQQ__QuoteLine__c> mapCallTrack = new Map<Id, SBQQ__QuoteLine__c>();
        Map<Id, List<SBQQ__QuoteLine__c>> mapChilds = new Map<Id, List<SBQQ__QuoteLine__c>>();

        for(SBQQ__QuoteLine__c ql: qls){
            Id tempId = ql.id;      // if 0 Option Level
            if ( ql.SBQQ__OptionLevel__c == 1)
                tempId = ql.SBQQ__RequiredBy__c;
            if ( ql.SBQQ__OptionLevel__c == 2)
                tempId = ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c;    
            if ( mapChilds.get(tempId)== null)
                mapChilds.put(tempId, new List<SBQQ__QuoteLine__c>() );
            mapChilds.get(tempId).add(ql);

            if ( ql.SBQQ__Product__r.Name == 'Digital Package' &&
                    ql.SBQQ__RequiredBy__c <>  null )
                mapDigpack.put(ql.SBQQ__RequiredBy__c, ql);
            if ( ql.SBQQ__Product__r.Name == 'Call Tracking' &&
                    ql.SBQQ__RequiredBy__c <>  null )
                mapCallTrack.put(ql.SBQQ__RequiredBy__c, ql);
        }


        // Collect all Account, Quote, Contract Info
        Set<Id> allqlIds = CPQ_Utils.getIdSetFromList(qls,'Id');
       // Set<Id> QIds = CPQ_Utils.getIdSetFromList(qls,'SBQQ__Quote__c');
       // Set<Id> AIds = CPQ_Utils.getIdSetFromList(qls,'SBQQ__Quote__r.SBQQ__Account__c');
        //Set<Id> CIds = CPQ_Utils.getIdSetFromList(qls,'SBQQ__Quote__r.SBQQ__MasterContract__c');
        // Read List of Quotes and Accounts Data
    /*
        map<Id, Account> mapClient = new map<Id, Account> (
                (LIst<Account>)  Database.query( 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('Account') +
                ' , Owner.Name, Owner.Title' +
                        ' FROM  Account ' +
                ' WHERE Id in :AIds ')  ) ;
        
        map<Id, SBQQ__Quote__c> mapQote = new map<Id, SBQQ__Quote__c> (
                (LIst<SBQQ__Quote__c>)  Database.query( 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('SBQQ__Quote__c') +
                        ' FROM  SBQQ__Quote__c ' +
                        ' WHERE Id in :QIds ')  ) ;

        // Read List of Contracts by Quote or Quote's Master Contract
        map<Id, Contract> mapContract = new map<Id, Contract>();
        LIst<Contract> lstContracts =  Database.query( 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('Contract') +
                        ' FROM  Contract ' +
                        ' WHERE SBQQ__Quote__c in :QIds  or id in :CIds')  ;
        for ( Contract c: lstContracts) {
            mapContract.put(c.id, c);
            mapContract.put(c.SBQQ__Quote__c,c);
        }
        */
        // Read Earned Commission Records
        List<ZVP_Compensation_Calculations__c> lstcompCalc = [select Id, ZVP_Quote_Line__c,ZVP_Staff_Sales_Header__c,
                ZVP_Quote_Line__r.SBQQ__RequiredBy__c,
                ZVP_Calculated_Compensation_Amount__c
        from ZVP_Compensation_Calculations__c
        where ( ZVP_Quote_Line__c in :allqlIds or
                ZVP_Quote_Line__r.SBQQ__RequiredBy__c in :allqlIds )
        and ZVP_Calculation_Type__c = 'Estimated/Earned'
        and ZVP_Compensation_Status__c = 'Draft'
        and recordtypeid = :system_comp_recordTypeId];
        Map<String, List<ZVP_Compensation_Calculations__c>> mapcompcalcbyParent = (Map<String, List<ZVP_Compensation_Calculations__c>>)
                CPQ_Utils.getMapWithListFromSObjectListPropAny(lstcompCalc,'ZVP_Quote_Line__r.SBQQ__RequiredBy__c');
        Map<String, List<ZVP_Compensation_Calculations__c>> mapcompcalcbyQl = (Map<String, List<ZVP_Compensation_Calculations__c>>)
                CPQ_Utils.getMapWithListFromSObjectListPropAny(lstcompCalc,'ZVP_Quote_Line__c');

        Map<String, List<Sobject>> mapqlbyParent = CPQ_Utils.getMapWithListFromSObjectListPropAny(qls,'SBQQ__RequiredBy__c');

        Set<Id> headerIds = CPQ_Utils.getIdSetFromList(qls,'ZVP_Sales_Line_Header__c');

        List<ZVP_Distribution_Version__c> versions = [  SELECT Id, ZVP_Pending_Short_Name__c, ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_Sales_Line_Header__c,
        ( select id, Name, ZVP_JOBNTA__c, ZVP_Distribution_Version__c, ZVP_Double_Insert__c,ZVP_Distribution_Type__c,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c,
                ZVP_JOBNTA__r.ZVP_Job__r.ZVP_InhomeDt1__c,
                ZVP_JOBNTA__r.ZVP_Job__r.Name,
                        ZVP_JOBNTA__r.ZVP_NTA__c from Job_NTA_Selections__r
                WHERE   ZVP_Is_Deleted__c = false
                AND ZVP_Pending_Delete__c = FALSE
                ORDER BY ZVP_Distribution_Version__c, ZVP_JOBNTA__r.ZVP_Job__r.ZVP_Maildate__c, ZVP_Distribution_Type__c, ZVP_JOBNTA__r.ZVP_Job__r.Name, ZVP_JOBNTA__r.Name
        )
        FROM ZVP_Distribution_Version__c
                        WHERE ZVP_Sales_Line_Header__c in :headerIds
                        AND ZVP_Pending_Delete__c = FALSE
                    ORDER BY ZVP_Sales_Line_Header__c, ZVP_Pending_Short_Name__c];
       // System.debug('Versions: ' + JSON.serialize(versions));

        Map<String, List<SObject>> slhVersions = CPQ_Utils.getMapWithListFromSObjectListPropAny(versions, 'ZVP_Sales_Line_Header__c');
        Integer index = 0;
        // Summarize Quote Data
        for(SBQQ__QuoteLine__c ql: qls){
            if ( ( ql.SBQQ__RequiredBy__c ==  null ||
                    ql.SBQQ__Product__r.Family == 'Valpak Print' ||
                    ql.SBQQ__Product__r.Family == 'Solo' )  &&
                    ql.SBQQ__Product__r.SBQQ__SubscriptionPricing__c <> null ) {
                // Product Group Filter - Do Filter here, not in SOQL so it will show Bundles Sub Products
                if ( ProductGroup <> 'All' && 
                    ql.SBQQ__Product__r.ZVP_Product_Group__c != ProductGroup )
                    continue;

                cpqSale sale = new cpqSale(ql);
                sale.index = index++;
                if ( ql.SBQQ__Product__r.Family == 'Solo'){
                    sale.quoteline.SBQQ__Quantity__c = sale.quoteline.ZVP_Aggregated_Quantity__c;
                }
                //sale.quote = mapQote.get(ql.SBQQ__Quote__c);
               // sale.client = mapClient.get(ql.SBQQ__Quote__r.SBQQ__Account__c);
               // sale.contract = mapContract.get(ql.SBQQ__Quote__c);
               // if (sale.contract == null)
               //     sale.contract = mapContract.get(ql.SBQQ__Quote__r.SBQQ__MasterContract__c);


                // Add All Comm for Current Line
                if (mapcompcalcbyParent.get(ql.Id) <> null) {
                    for (ZVP_Compensation_Calculations__c cc : mapcompcalcbyParent.get(ql.id))
                        sale.CommissionTotal += cc.ZVP_Calculated_Compensation_Amount__c;
                }

                if ( ql.SBQQ__RequiredBy__c <>  null &&
                        mapDigpack.get(ql.SBQQ__RequiredBy__c ) <> null ){
                    //sale.digital = true;
                    sale.PackageTotal += mapDigpack.get(ql.SBQQ__RequiredBy__c ).SBQQ__PackageTotal__c;
                    if (mapcompcalcbyQl.get(mapDigpack.get(ql.SBQQ__RequiredBy__c ).id) <> null) {
                        for (ZVP_Compensation_Calculations__c cc : mapcompcalcbyQl.get(mapDigpack.get(ql.SBQQ__RequiredBy__c ).id))
                            sale.CommissionTotal += cc.ZVP_Calculated_Compensation_Amount__c;
                    }
                }

                if ( ql.SBQQ__RequiredBy__c <>  null &&
                        mapCallTrack.get(ql.SBQQ__RequiredBy__c ) <> null ){
                    //sale.calltracking = true;
                    sale.PackageTotal += mapCallTrack.get(ql.SBQQ__RequiredBy__c ).SBQQ__PackageTotal__c;
                    if (mapcompcalcbyQl.get(mapCallTrack.get(ql.SBQQ__RequiredBy__c ).id) <> null) {
                        for (ZVP_Compensation_Calculations__c cc : mapcompcalcbyQl.get(mapCallTrack.get(ql.SBQQ__RequiredBy__c ).id))
                            sale.CommissionTotal += cc.ZVP_Calculated_Compensation_Amount__c;
                    }
                }
                // if QL Start Date in Month Range Set to 0 so multiple months Sales will show 0 after 1st month 
                if (  ql.SBQQ__StartDate__c >= st_date && 
                    ql.SBQQ__StartDate__c <= end_date  ) {
                        // within month Keep the Calc Amount
                    }
                    else {
                        sale.PackageTotal = 0;
                    }
                // Find Sub Products
                Id tempId = ql.id;      // if 0 Option Level
                if ( ql.SBQQ__OptionLevel__c == 1)
                    tempId = ql.SBQQ__RequiredBy__c;
                if ( ql.SBQQ__OptionLevel__c == 2)
                    tempId = ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c; 
                for( SBQQ__QuoteLine__c ch: mapChilds.get(tempId) ){
                    
                    if (ch.SBQQ__ProductFamily__c == 'Valpak Print' &
                        ch.SBQQ__SubscriptionPricing__c == null &&      // Only Asset Products
                        ! ch.SBQQ__ProductCode__c.contains('_EXT') &&
                        ! ch.SBQQ__ProductCode__c.contains('_Postage') ){
                            system.debug('Print Child:' + ch);
                            sale.PrintProdTotal += ch.SBQQ__NetTotal__c;
                            sale.PrintProdQty += ch.SBQQ__EffectiveQuantity__c;
                        }

                    if (ch.SBQQ__Quantity__c <= 0) continue;     // Net Qty is 0 for Child Prod
                    if ( ch.SBQQ__ProductCode__c.contains('Local'))
                        sale.subProducts = sale.subProducts.replace('1', 'L');
                    if ( ch.SBQQ__ProductCode__c.contains('Outbound'))
                        sale.subProducts = sale.subProducts.replace('2', 'O');
                    if ( ch.SBQQ__ProductCode__c.contains('_BLK'))
                        sale.subProducts = sale.subProducts.replace('3', 'B');
                    if ( ch.SBQQ__ProductCode__c.contains('_EXT'))
                        sale.subProducts = sale.subProducts.replace('4', 'S');
                    if ( ch.SBQQ__ProductCode__c.contains('Digital_Package'))
                        sale.subProducts = sale.subProducts.replace('5', 'D'); 
                    if ( ch.SBQQ__ProductCode__c.contains('Call_Tracking'))
                        sale.subProducts = sale.subProducts.replace('6', 'C');
                    if ( ch.SBQQ__ProductCode__c.contains('Postage'))
                        sale.subProducts = sale.subProducts.replace('7', 'P');  

                
                    }   // for all Child QL
                    if ( sale.PrintProdQty <> 0 ) {
                        sale.CPM = sale.PrintProdTotal / sale.PrintProdQty;
                    }
                    
                    sale.subProducts = sale.subProducts.replace('1', '_');
                    sale.subProducts = sale.subProducts.replace('2', '_');
                    sale.subProducts = sale.subProducts.replace('3', '_');
                    sale.subProducts = sale.subProducts.replace('4', '_');
                    sale.subProducts = sale.subProducts.replace('5', '_');
                    sale.subProducts = sale.subProducts.replace('6', '_');
                    sale.subProducts = sale.subProducts.replace('7', '_');
                    system.debug('subProducts:' + sale.subProducts);

                
                // Add Dist Versions
                if (ql.ZVP_Sales_Line_Header__c <> null && slhVersions.get(ql.ZVP_Sales_Line_Header__c) <> null) {
                    List<ZVP_Distribution_Version__c> lstVer = slhVersions.get(ql.ZVP_Sales_Line_Header__c);
                    sale.distversions = new List<distver>();
                    for(ZVP_Distribution_Version__c dv: lstVer){
                        distver distv = new distver( ) ;
                        distv.verName = dv.ZVP_Pending_Short_Name__c;
                        distdata dd = new distdata();
                        for(ZVP_Job_NTA_Selection__c jn: dv.Job_NTA_Selections__r){
                            if ( dd.job  <> jn.ZVP_JobNTA__r.ZVP_Job__r.Name) {
                                if ( dd.job != null) {
                                    distv.dist.add(dd);
                                    dd = new distdata();
                                }
                            dd.job =  jn.ZVP_JobNTA__r.ZVP_Job__r.Name;
                            dd.maildate =  jn.ZVP_JobNTA__r.ZVP_Job__r.ZVP_MailDate__c;
                            dd.NTAs = '';
                            dd.ntaCount = 0;
                            dd.distType = jn.ZVP_Distribution_Type__c;
                            dd.franchise =  jn.ZVP_JobNTA__r.ZVP_Job__r.ZVP_Franchise__r.ZVP_Franchise_Short_Name__c;
                            }
                            dd.NTAs = dd.NTAs + ' ' + jn.ZVP_JobNTA__r.ZVP_NTA__c;
                            dd.ntaCount++;
                        }
                        if ( dd.job != null) distv.dist.add(dd);
                        sale.distversions.add(distv);
                    }
                } //end if


                sales.add(sale);
            }   // End of Main Products


        }   // for all QL
       // system.debug('sales:' + JSON.serialize(sales));
        return sales;
    }   // get Active Sales
//----------------------------------------------------------------------------//

    public  static jobwrapper getDateRange(ID jobId){
        // Find Current Job and Previous Job
        jobwrapper cJobwrapper = new jobwrapper();
        List<ZVP_Job__c> lstje = [select id, Name, ZVP_MailDate__c, ZVP_Franchise__c
        from ZVP_Job__c
        where id = :jobId];
        if ( lstje.size() > 0) {
            cJobwrapper.Job =lstje[0];
            cJobwrapper.end_date =  cJobwrapper.Job.ZVP_MailDate__c;
            system.debug('Find Dates end_date:' + cJobwrapper.end_date);
        }
        else
           cJobwrapper.end_Date = date.today();

        // Find the Previous Job before the Curent Job Mail Date
        List<ZVP_Job__c> lstjs = [select id, Name, ZVP_MailDate__c, ZVP_Franchise__c
        from ZVP_Job__c
        where ZVP_Franchise__c = :cJobwrapper.job.ZVP_Franchise__c
          and ZVP_MailDate__c < :cJobwrapper.end_Date
        order by ZVP_MailDate__c desc LIMIT  1];
        if ( lstjs.size() > 0)
            cJobwrapper.st_date =  lstjs[0].ZVP_MailDate__c + 1;
        else
                cJobwrapper.st_date = cJobwrapper.end_Date.addDays(-30);
        // st_date = date.valueOf('2018-01-01');
        system.debug('Find Dates st_date:' + cJobwrapper.st_date);
        return cJobwrapper;
    }
//----------------------------------------------------------------------------//
    @AuraEnabled(cacheable=true)
    public static List<Opportunity> getinPipeline(ID jobId, ID StaffId, String ProductGroup) {
        List<Opportunity> pipsales = new List<Opportunity>();

        Id  franId;
        Date st_date;
        Date end_date;

       // Id StaffUserId = [select Id, ZVP_User__c   from ZVP_UserStaff__c where ID = :StaffId ]?.ZVP_User__c; 
       Id StaffUserId ;
       if ( StaffId <> null){
           StaffUserId =  lwcWithoutSecurityGeneralMethods.readUserStaffrecord(StaffId)?.ZVP_User__c;
       }
       
        jobwrapper cJobwrapper = getDateRange(jobId);
        franId = cJobwrapper.job.ZVP_Franchise__c;
        st_date = cJobwrapper.st_date;
        end_date = cJobwrapper.end_date;
        system.debug('st_date:' + st_date) ;
        system.debug('end_Date:' + end_Date) ;

        //Set<Id> subIds = new Set<Id>();
        String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('Opportunity') +
                ' ,Account.ZVP_Franchise__c,   Account.ZVP_Franchise__r.Name, Account.Name, Account.ZVP_External_ID__c, Account.Type ' +
                ' ,Account.ZVP_Prediction_Score__c ' +
                ' ,Owner.Name ' +
                ' FROM  Opportunity ';

        String soql1 = ' WHERE Account.Name <> null and Account.ZVP_Franchise__c = :franId' +
                        ' and CloseDate >= :st_date and  CloseDate <= :end_date ' +
                        ' and SBQQ__PrimaryQuote__c = null and ( NOT StageName like \'Closed%\' )';
        if ( StaffUserId <> null)
            soql1 += ' and Account.OwnerId = :StaffUserId';
            
        pipsales =  Database.query(soql + soql1);
        return pipsales;
    }
//----------------------------------------------------------------------------//
@AuraEnabled(cacheable=true)
public static List<Contract> getRenewable(ID jobId, ID StaffId, String ProductGroup) {
    List<Contract> renewsales = new List<Contract>();

    Id  franId;
    Date st_date;
    Date end_date;

   // Id StaffUserId = [select Id, ZVP_User__c   from ZVP_UserStaff__c where ID = :StaffId ]?.ZVP_User__c; 
   Id StaffUserId ;
   if ( StaffId <> null){
       StaffUserId =  lwcWithoutSecurityGeneralMethods.readUserStaffrecord(StaffId)?.ZVP_User__c;
   }
    jobwrapper cJobwrapper = getDateRange(jobId);
    franId = cJobwrapper.job.ZVP_Franchise__c;
    st_date = cJobwrapper.st_date;
    end_date = cJobwrapper.end_date;
    system.debug('st_date:' + st_date) ;
    system.debug('end_Date:' + end_Date) ;

    String soql = 'SELECT ' + CPQ_Utils.getAllFieldsForSObjAsStr('Contract') +
            ' ,Account.ZVP_Franchise__c,   Account.ZVP_Franchise__r.Name, Account.Name, Account.ZVP_External_ID__c, Account.Type ' +
            ' ,Account.ZVP_Prediction_Score__c ' +
            ' ,Owner.Name ' +
            ' FROM  Contract ';

    String soql1 = ' WHERE Account.Name <> Null and Account.ZVP_Franchise__c = :franId' +
                    ' and EndDate >= :st_date and  EndDate <= :end_date ' +
                    ' and SBQQ__RenewalQuoted__c = false and ZVP_Renewal_Option__c <> \'No Renewal Required\' ';
    if ( StaffUserId <> null)
        soql1 += ' and Account.OwnerId = :StaffUserId';
        
    renewsales =  Database.query(soql + soql1);
    return renewsales;
}


//----------------------------------------------------------------------------//
//@AuraEnabled(cacheable=true)
@AuraEnabled 
public static List<Order__c> getvpoOrders(ID AccountId, Date st_date, Date end_date, String ProductCode) {
    List<Order__c> vpoOrds = new List<Order__c>();
    system.debug('AccountId:' + AccountId);
    system.debug('st_date:' + st_date);
    system.debug('end_date:' + end_date);
    system.debug('ProductCode:' + ProductCode);
    for (Order__c vo: [select Id, Name,  ZVP_Graphic_Status__c, ZVP_Order_Status__c, 
                ZVP_Version_Description__c,
                ZVP_Earliest_Delivery_Date__c, ZVP_Product__c, ZVP_Order_Qty__c, ZVP_Bill_Date__c, 
                ZVP_Proof_URL__c, ZVP_Print_And_Hold_Flag__c, ZVP_Multi_Client_Order__c, 
                ZVP_Order_Class__c , 
                ZVP_Account__r.Name, ZVP_Account__r.ZVP_Franchise__r.Name 
                from Order__c
                where ZVP_Account__c = :AccountId
                and ZVP_Earliest_Delivery_Date__c >= :st_date 
                and ZVP_Earliest_Delivery_Date__c <= :end_date 
                and ZVP_Order_Class__c <> 'VH'      // Exclude Version Header 
                and ZVP_Print_Account__c <> null    // only Print Orders
            ] ){
        vpoOrds.add(vo);
    }
    return vpoOrds;
}
//----------------------------------------------------------------------------//
    public class jobsList {
        @AuraEnabled public ZVP_Job__c job { get; set; }
        //@AuraEnabled public List<ZVP_Job__c> allJobs { get; set; }
        @AuraEnabled public  Boolean futureJobFlag { get; set; }
        @AuraEnabled public  Boolean currentJobFlag { get; set; }
        @AuraEnabled public  String tabTitle { get; set; }
        @AuraEnabled public Date st_date { get; set; }
        @AuraEnabled public Date end_date { get; set; }

        jobsList(){
           // this.allJobs = new List<ZVP_Job__c>();
        }
    }
//----------------------------------------------------------------------------//
    public class jobwrapper {
        @AuraEnabled public ZVP_Job__c job { get; set; }
        @AuraEnabled public Date st_date { get; set; }
        @AuraEnabled public Date end_date { get; set; }

    }
//----------------------------------------------------------------------------//
    public class cpqSale {
        @AuraEnabled public Integer index { get; set; }
       // @AuraEnabled public Contract contract { get; set; }
        @AuraEnabled public SBQQ__QuoteLine__c quoteline { get; set; }
        @AuraEnabled public String QuoteType { get; set; }
        @AuraEnabled public String QuoteName { get; set; }
        @AuraEnabled public String QuoteStatus { get; set; }
        @AuraEnabled public Id QuoteId { get; set; }
        @AuraEnabled public Decimal PrintProdTotal { get; set; }
        @AuraEnabled public Decimal PrintProdQty { get; set; }
        @AuraEnabled public Decimal CPM { get; set; }
        @AuraEnabled public List<distver> distversions { get; set; }
        @AuraEnabled public Decimal CommissionTotal { get; set; }
        @AuraEnabled public String subProducts { get; set; }
    //    @AuraEnabled public Boolean Digital { get; set; }
    //    @AuraEnabled public Boolean CallTracking { get; set; }
        @AuraEnabled public Decimal PackageTotal { get; set; }

        cpqSale(SBQQ__QuoteLine__c ql){
            this.quoteline = ql;
            this.PrintProdTotal = 0;
            this.PrintProdQty = 0;
            this.CommissionTotal = 0;
            this.subProducts = '1 2 3 4 5 6 7 '; // Local Outound Bulk Supp Dig CT Postage
    //        this.Digital = false;
    //        this.CallTracking = false;
            this.distversions = New List<distver>();
            this.PackageTotal = ql.SBQQ__PackageTotal__c;
            this.QuoteType = ql.SBQQ__Quote__r.SBQQ__Type__c;
            this.QuoteName = ql.SBQQ__Quote__r.Name;
            this.QuoteStatus = ql.SBQQ__Quote__r.SBQQ__Status__c;
            this.QuoteId = ql.SBQQ__Quote__c;
        }
    }
    public class distver {
        @AuraEnabled public String verName{get;set;}
        @AuraEnabled public List<distdata> dist{get;set;}
        distver (){
          this.dist =  New List<distdata>();
        }
    }
    public class distdata {
        @AuraEnabled public String job{get;set;}
        @AuraEnabled public String franchise{get;set;}
        @AuraEnabled public Date maildate{get;set;}
        @AuraEnabled public String distType{get;set;}
        @AuraEnabled public String NTAs{get;set;}
        @AuraEnabled public Integer ntaCount{get;set;}


    }
//----------------------------------------------------------------------------//
    public class acceptedSale {
        @AuraEnabled public Integer index { get; set; }
        @AuraEnabled public String key { get; set; }
        @AuraEnabled public Id AccountId { get; set; }
        @AuraEnabled public String AccountName { get; set; }
        @AuraEnabled public String ClientExtId { get; set; }
        @AuraEnabled public Decimal churnScore { get; set;}
        @AuraEnabled public List<distver> distversions { get; set; }
        @AuraEnabled public ID ContractId { get; set; }
        @AuraEnabled public String ContractNumber { get; set; }
        @AuraEnabled public String ContractOwnerName { get; set; }
        @AuraEnabled public String ProductName { get; set; }
        @AuraEnabled public String ProductCode { get; set; }
        @AuraEnabled public String DealName { get; set; }
        @AuraEnabled public Decimal Quantity { get; set; }
        @AuraEnabled public Decimal PackageTotal { get; set; }
        @AuraEnabled public Decimal PrintProdTotal { get; set; }
        @AuraEnabled public Decimal CPM { get; set; }
        @AuraEnabled public Decimal CommissionTotal { get; set; }
        @AuraEnabled public String Discount_Promotion { get; set; }
        @AuraEnabled public String subProducts { get; set; }
        @AuraEnabled public Boolean Digital { get; set; }
        @AuraEnabled public Boolean CallTracking { get; set; }
        @AuraEnabled public Date StartDate { get; set; }

        public acceptedSale(){
            this.Quantity = 0;
            this.PackageTotal = 0;
            //this.CPM = 0;
            this.PrintProdTotal = 0;
            this.CommissionTotal = 0;
            this.Digital = false;
            this.CallTracking = false;
            this.subProducts = '1 2 3 4 5 6 7 '; // Local Outound Bulk Supp Dig CT Postage
            this.distversions = New List<distver>();
            }
    }

//----------------------------------------------------------------------------//
public class vpoOrder {
    @AuraEnabled public Integer index { get; set; }
    @AuraEnabled public String key { get; set; }
    @AuraEnabled public Id vpoOrderId { get; set; }
    @AuraEnabled public String vpoOrderNum { get; set; }
    @AuraEnabled public Id AccountId { get; set;} 
    @AuraEnabled public String AccountName { get; set; }
    @AuraEnabled public String AccountOwnerName { get; set; }
    @AuraEnabled public String ClientExtId { get; set; }
    @AuraEnabled public Decimal churnScore { get; set;}
    @AuraEnabled public String ProductCode { get; set; }
    @AuraEnabled public String VersionName { get; set; }
    @AuraEnabled public Decimal Quantity { get; set; }
    @AuraEnabled public Date EarliestDeliveryDate { get; set; }
    @AuraEnabled public String OrderStatus { get; set; }
    @AuraEnabled public String GraphicStatus { get; set; }
    @AuraEnabled public String ProofUrl { get; set; }

    public vpoOrder(){
        this.Quantity = 0;

        }
}    
//----------------------------------------------------------------------------//
}