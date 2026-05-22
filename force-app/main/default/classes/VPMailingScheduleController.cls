public without sharing class VPMailingScheduleController {

    @AuraEnabled
    public static List<jobData> getMailingSchedule(Id objectId,
                                                    String marketFilter ,
                                                    String ZipStFilter,
                                                    String mailFromFilter,
                                                    String mailToFilter,
                                                    String brandFilter  ) {
        String sObjName ;
        Date fromDate = Date.valueOf(mailFromFilter);
        Date toDate = Date.valueOf(mailToFilter);
        List<jobData> lstJobs = New List<jobData>();

        system.debug('From Date:' + fromDate);
        system.debug('To Date:' + toDate);
        system.debug('Market Filter:' + marketFilter);
        system.debug('ZipSt Filter :' + ZipStFilter);
        system.debug('Brand Filter:' + brandFilter);

        if ( marketFilter == null)  
            marketFilter = '%';
        else
            marketFilter = '%' + marketFilter + '%'; 
        marketFilter = marketFilter.replace('*', '%');

        // Find any Franchise NTA w/ ZIP or State   
        Set<String> FranNtas = New Set<String>();                                     
        Set<Id> JobIds = New Set<Id>();   

        if ( ZipStFilter <> null && ZipStFilter <> ''){  // Passed Market Filter Value

        AggregateResult[] results = [select count(Id),  ZVP_FranchiseNTA__c FranNTA  
            from ZVP_Franchise_NTA_Route__c 
            where ZVP_State__c = :ZipStFilter
                or ZVP_ZIP_Code__c = :ZipStFilter 
                            group by ZVP_FranchiseNTA__c];
            List<String> uniqueFranNTAs = new List<String>();
            for (AggregateResult result : results) {
                uniqueFranNTAs.add((String)result.get('FranNTA'));
            }
            system.debug(uniqueFranNTAs);

        List<ZVP_FranchiseNTA__c>  lstFranNta = [select Id, Name, ZVP_NTA__c, ZVP_PrimaryZip__c,ZVP_State__c, 
            ZVP_Franchise_NTA__c,  toLabel(ZVP_Mailing_Type__c), 
            ZVP_Active__c, ZVP_SCF__c, ZVP_Tax_Jurisdiction_Code__c,
                ZVP_Total_Address_Count__c 
                from ZVP_FranchiseNTA__c 
            where ZVP_State__c = :ZipStFilter 
                or ZVP_PrimaryZip__c = :ZipStFilter
                or Id in :uniqueFranNTAs];
        FranNtas   = CPQ_Utils.getStringSetFromList(lstFranNta, 'ZVP_Franchise_NTA__c');
        // Find the Fran NTAs from Carrier Routes
        /*
        for ( ZVP_Franchise_NTA_Route__c cr: [select Id, Name, ZVP_FranchiseNTA__r.ZVP_Franchise_NTA__c,
            ZVP_ZIP_Code__c, ZVP_State__c     
            from ZVP_Franchise_NTA_Route__c 
            where ZVP_State__c = :ZipStFilter 
                or ZVP_ZIP_Code__c = :ZipStFilter]){
            FranNtas.add(cr.ZVP_FranchiseNTA__r.ZVP_Franchise_NTA__c);
            }
            */




        if ( FranNtas.size() == 0) return lstJobs;
        List<ZVP_JobNTA__c> lstJobNTAs = [select Id, Name, ZVP_NTA__c, ZVP_Job__c, ZVP_Franchise_NTA__c 
            from ZVP_JobNTA__c
            where ZVP_Franchise_NTA__c in :FranNtas];
        JobIds = CPQ_Utils.getIdSetFromList(lstJobNTAs, 'ZVP_Job__c');
        if ( JobIds.size() == 0) return lstJobs;
        }       // Zip ST Filter

        
        if ( objectId != null)
            sObjName = objectId.getSObjectType().getDescribe().getName();
        system.debug('Input Object Id' + objectId);
        system.debug('Object Name:' + sObjName);
// Find Franchise,if possible based on record Id        
    id fran_id;
            

            if ( sObjName == 'Account' ) {
                Account account = [Select  a.Type, a.Name, a.Id, a.AccountNumber,
                                a.ZVP_Franchise__r.AccountNumber, a.ZVP_Franchise__c
                                From Account a where id = :objectId];
                if ( account.type == 'Franchise')
                    fran_id = account.id;
                else if ( !Util.IsBlank(account.ZVP_Franchise__r.AccountNumber) )
                    fran_id = account.ZVP_Franchise__c;
            }
            else if ( sObjName ==  'Lead') {
                Lead lead = [Select l.ZVP_Franchise__r.AccountNumber, l.ZVP_Franchise__c, l.Name, l.Id 
                                From Lead l where id = :objectId];
                if ( !Util.IsBlank(lead.ZVP_Franchise__r.AccountNumber) )
                    fran_id = lead.ZVP_Franchise__c;           
            }   
        system.debug('Fran Id:' + fran_id);

        String soql =
        'SELECT Id, Name, ZVP_MailDate__c, ZVP_InhomeDt1__c, ZVP_is_Clipper_Magazine__c,' +
        ' ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber, ZVP_Job_Franchise_Display_Name__c,' +
        ' ZVP_NumberofNTAs__c, ZVP_InsDeadline_DT__c, ZVP_Job_Franchise_Region_Desc__c,' +
        ' ZVP_MP_YEAR__c, ZVP_MP_MONTH__c, ZVP_MP_CYCLE__c, ZVP_MP_Year_Month__c,' +
        ' ZVP_Sig_LOFDT__c, ZVP_PlusOne_LOF__c, ' +
        ' ZVP_SIG_APPR_PRFDT__c, ZVP_PLUSONE_APPR_PRFDT__c,' +
        ' ZVP_Franchise_State__c,' +
        ' (SELECT ZVP_NTA_Qty__c FROM Job_NTAs__r WHERE ZVP_is_Sub_NTA__c = false AND ZVP_Delete_Flag__c = false)' +
        ' FROM ZVP_Job__c' +
        ' WHERE ZVP_MailDate__c >= :fromDate' +
        ' AND ZVP_MailDate__c <= :toDate' +
        ' AND (ZVP_Job_Franchise_Display_Name__c LIKE :marketFilter' +
        '      OR ZVP_Job_Franchise_Region_Desc__c LIKE :marketFilter' +
        '      OR Name LIKE :marketFilter' +
        '      OR ZVP_Franchise__c = :fran_id)' +
        ' AND ZVP_Delete_Flag__c = false';

            // ✅ Conditional Boolean filter
            if (brandFilter == 'Clipp') {
                soql += ' AND ZVP_is_Clipper_Magazine__c = true';
            } else if (brandFilter == 'Valpak') {
                soql += ' AND ZVP_is_Clipper_Magazine__c = false';
            }
            // All → no condition

            soql += ' ORDER BY ZVP_MailDate__c, ZVP_Job_Franchise_Display_Name__c';

           

            for( ZVP_Job__c j: Database.query(soql)){
                        if ( JobIds.size() > 0 && !JobIds.contains(j.id))
                            continue;   
                        j.ZVP_JobQuantity__c = 0;
                        for ( ZVP_JobNTA__c jn: j.Job_NTAs__r){
                            j.ZVP_JobQuantity__c += Integer.valueOf(jn.ZVP_NTA_Qty__c);
                        } 
                        jobData jd = new jobData();
                        jd.job = j; 
                        jd.Id = j.Id;
                        jd.Name = j.Name;
                        jd.mailDate = j.ZVP_MailDate__c;
                        jd.inhomeDt1 = j.ZVP_InhomeDt1__c;
                        jd.jobQuantity = j.ZVP_JobQuantity__c;
                        jd.FranchiseName = j.ZVP_Job_Franchise_Display_Name__c;
                        jd.opBlueOrdDueDatetime = j.ZVP_Sig_LOFDT__c;
                        jd.OffPlusOneOrdDueDatetime = j.ZVP_PlusOne_LOF__c;
                        jd.opBlueArtFinalDatetime = j.ZVP_SIG_APPR_PRFDT__c;
                        jd.OffPlusOneFinalDatetime = j.ZVP_PLUSONE_APPR_PRFDT__c;  
                        jd.isClipper = j.ZVP_is_Clipper_Magazine__c;
                        lstJobs.add(jd);
                    }

    return lstJobs;        
    }       // End of getMailingSchedule
    
//------------------------------------------------------------------------------//
    @AuraEnabled
    public static List<ZVP_JobNTA__c> getMailingScheduleNTAs(Id objectId,
                                                    String marketFilter ,
                                                    String ZipStFilter,
                                                    String mailFromFilter,
                                                    String mailToFilter , 
                                                    String brandFilter  ) {
        String sObjName ;
        Date fromDate = Date.valueOf(mailFromFilter);
        Date toDate = Date.valueOf(mailToFilter);
        List<ZVP_JobNTA__c> lstJobNTAs = New List<ZVP_JobNTA__c>();

        system.debug('From Date:' + fromDate);
        system.debug('To Date:' + toDate);
        system.debug('Market Filter:' + marketFilter);
        system.debug('ZipSt Filter :' + ZipStFilter);
        system.debug('Brand Filter:' + brandFilter);

        if ( marketFilter == null)  
            marketFilter = '%';
        else
            marketFilter = '%' + marketFilter + '%'; 
        marketFilter = marketFilter.replace('*', '%');

        // Find any Franchise NTA w/ ZIP or State   
        Set<String> FranNtas = New Set<String>();                                     
        Set<Id> JobIds = New Set<Id>();   

        if ( ZipStFilter <> null && ZipStFilter <> ''){  // Passed Market Filter Value

        AggregateResult[] results = [select count(Id),  ZVP_FranchiseNTA__c FranNTA  
            from ZVP_Franchise_NTA_Route__c 
            where ZVP_State__c = :ZipStFilter
                or ZVP_ZIP_Code__c = :ZipStFilter 
                            group by ZVP_FranchiseNTA__c];
            List<String> uniqueFranNTAs = new List<String>();
            for (AggregateResult result : results) {
                uniqueFranNTAs.add((String)result.get('FranNTA'));
            }
            system.debug(uniqueFranNTAs);

        List<ZVP_FranchiseNTA__c>  lstFranNta = [select Id, Name, ZVP_NTA__c, ZVP_PrimaryZip__c,ZVP_State__c, 
            ZVP_Franchise_NTA__c,  toLabel(ZVP_Mailing_Type__c), 
            ZVP_Active__c, ZVP_SCF__c, ZVP_Tax_Jurisdiction_Code__c,
                ZVP_Total_Address_Count__c 
                from ZVP_FranchiseNTA__c 
            where ZVP_State__c = :ZipStFilter 
                or ZVP_PrimaryZip__c = :ZipStFilter
                or Id in :uniqueFranNTAs];
        FranNtas   = CPQ_Utils.getStringSetFromList(lstFranNta, 'ZVP_Franchise_NTA__c');

        if ( FranNtas.size() == 0) return lstJobNTAs;
        JobIds = CPQ_Utils.getIdSetFromList([select Id, Name, ZVP_NTA__c, ZVP_Job__c, ZVP_Franchise_NTA__c 
                                from ZVP_JobNTA__c
                                where ZVP_Franchise_NTA__c in :FranNtas], 'ZVP_Job__c');
        if ( JobIds.size() == 0) return lstJobNTAs;
        }       // Zip ST Filter

        
        if ( objectId != null)
            sObjName = objectId.getSObjectType().getDescribe().getName();
        system.debug('Input Object Id' + objectId);
        system.debug('Object Name:' + sObjName);
// Find Franchise,if possible based on record Id        
    id fran_id;
            

            if ( sObjName == 'Account' ) {
                Account account = [Select  a.Type, a.Name, a.Id, a.AccountNumber,
                                a.ZVP_Franchise__r.AccountNumber, a.ZVP_Franchise__c
                                From Account a where id = :objectId];
                if ( account.type == 'Franchise')
                    fran_id = account.id;
                else if ( !Util.IsBlank(account.ZVP_Franchise__r.AccountNumber) )
                    fran_id = account.ZVP_Franchise__c;
            }
            else if ( sObjName ==  'Lead') {
                Lead lead = [Select l.ZVP_Franchise__r.AccountNumber, l.ZVP_Franchise__c, l.Name, l.Id 
                                From Lead l where id = :objectId];
                if ( !Util.IsBlank(lead.ZVP_Franchise__r.AccountNumber) )
                    fran_id = lead.ZVP_Franchise__c;           
            }   
        system.debug('Fran Id:' + fran_id);

            String soql =
        'SELECT Id, Name, ZVP_Job__c,' +
        ' ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_InhomeDt1__c, ZVP_Job__r.ZVP_is_Clipper_Magazine__c,' +
        ' ZVP_Job__r.ZVP_Franchise__c, ZVP_Job__r.ZVP_Franchise__r.AccountNumber,' +
        ' ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c,' +
        ' ZVP_Job__r.ZVP_Job_Franchise_Region_Desc__c,' +
        ' ZVP_Job__r.ZVP_Franchise_State__c, ZVP_is_Sub_NTA__c,' +
        ' ZVP_NTA_Desc__c, ZVP_NTA__c, ZVP_NTA_Qty__c, ZVP_Job_NTA_Info_Display__c' +
        ' FROM ZVP_JobNTA__c' +
        ' WHERE ZVP_Job__r.ZVP_MailDate__c >= :fromDate' +
        ' AND ZVP_Job__r.ZVP_MailDate__c <= :toDate' +
        ' AND (ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c LIKE :marketFilter' +
        '      OR ZVP_Job__r.ZVP_Job_Franchise_Region_Desc__c LIKE :marketFilter' +
        '      OR Name LIKE :marketFilter' +
        '      OR ZVP_NTA_Desc__c LIKE :marketFilter' +
        '      OR ZVP_Job_NTA_Info_Display__c LIKE :marketFilter' +
        '      OR ZVP_Job__r.ZVP_Franchise__c = :fran_id)' +
        ' AND ZVP_Delete_Flag__c = false';


        // ✅ Apply Brand filter
        if (brandFilter == 'Clipp') {
            soql += ' AND ZVP_Job__r.ZVP_is_Clipper_Magazine__c = true';
        } else if (brandFilter == 'Valpak') {
            soql += ' AND ZVP_Job__r.ZVP_is_Clipper_Magazine__c = false';
        }
        // All → no filter

        soql += ' ORDER BY ZVP_Job__r.ZVP_MailDate__c, ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c' +
                ' LIMIT 30000';

            for (ZVP_JobNTA__c jn : Database.query(soql)) {
                        if ( JobIds.size() > 0 && !JobIds.contains(jn.ZVP_Job__c))
                            continue;   
                        lstJobNTAs.add(jn);
                    }

        return lstJobNTAs;        
    }       // End of getMailingScheduleNTAs
    

@AuraEnabled 
    public static user fetchUser(){
       User u = [select id,Name, Alias, VPO_All_Staff_Ids__c // ZVP_VPO_STAFF_IDS__c
            from User where id =: userInfo.getUserId()];
            system.debug('User Info:' + u);
            return u;
    }
 
//---------------------------------------------------------------------------------------------------------------------//
    public class jobData {
        @AuraEnabled public  ZVP_Job__c job;
        @AuraEnabled public Id Id;
        @AuraEnabled public String Name;
        @AuraEnabled public Date mailDate;
        @AuraEnabled public Date inhomeDt1;
        @AuraEnabled public Decimal jobQuantity;
        @AuraEnabled public String FranchiseName;
        @AuraEnabled public Datetime opBlueOrdDueDatetime;
        @AuraEnabled public Datetime opBlueArtFinalDatetime;
        @AuraEnabled public Datetime OffPlusOneOrdDueDatetime;
        @AuraEnabled public Datetime OffPlusOneFinalDatetime;
        @AuraEnabled public Boolean isClipper;
         
        
       // @AuraEnabled
       // public Datetime startDateTime;
        

        jobData(){

             job = new ZVP_Job__c();
        }
    }
}